import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_l10n.dart';
import '../screens/system_settings/shared/settings_card.dart';
import '../services/receipt_logo_api_service.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// The logo printed at the top of a guest's bill.
///
/// Shows what the printer will actually put on paper, not the file that was
/// picked: a thermal head has one bit per dot, and a logo with soft edges or a
/// pale colour comes out as something its owner did not expect. Better to find
/// that out on a screen than on a roll of paper in front of a guest.
class ReceiptLogoCard extends StatefulWidget {
  const ReceiptLogoCard({super.key, required this.canManage, this.api});

  final bool canManage;

  /// Injected by tests; the screen lets it build its own.
  final ReceiptLogoApiService? api;

  @override
  State<ReceiptLogoCard> createState() => _ReceiptLogoCardState();
}

class _ReceiptLogoCardState extends State<ReceiptLogoCard> {
  late final _api = widget.api ?? ReceiptLogoApiService();

  ReceiptLogo? _logo;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final logo = await _api.fetch();
      if (!mounted) return;
      setState(() {
        _logo = logo;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _loading = false;
      });
    }
  }

  Future<void> _pick() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _api.save(await picked.readAsBytes());
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = apiErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clear() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _api.clear();
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = apiErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    // Содержимое — набором настроек, без белой панели.
    return SettingsPanel(
      title: l10n.receiptLogoTitle,
      subtitle: l10n.receiptLogoSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(AppSpace.s6),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s3),
                child: Text(
                  _error!,
                  style: AppStyle.paraSm.copyWith(color: AppColors.textError),
                ),
              ),

            if (_logo == null)
              DsEmptyState(
                icon: Icons.image_outlined,
                title: l10n.receiptLogoNone,
                message: l10n.receiptLogoHint,
              )
            else
              Column(
                children: [
                  // On the white of paper, framed, so the edges of the logo
                  // are visible rather than blending into the card.
                  Container(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppRadius.r12),
                      border: Border.all(color: AppColors.borderDefault),
                    ),
                    child: Image.memory(
                      _logo!.preview,
                      fit: BoxFit.contain,
                      height: 120,
                      // Thermal dots are square and hard-edged; smoothing the
                      // preview would show something kinder than the paper.
                      filterQuality: FilterQuality.none,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    l10n.receiptLogoSize(_logo!.width, _logo!.height),
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),

            if (widget.canManage) ...[
              const SizedBox(height: AppSpace.s4),
              Wrap(
                spacing: AppSpace.s2,
                runSpacing: AppSpace.s2,
                children: [
                  // Чёрная, не красная: красное на экране — одно.
                  SettingsButton(
                    label: _logo == null
                        ? l10n.receiptLogoChoose
                        : l10n.receiptLogoReplace,
                    icon: Icons.upload_outlined,
                    primary: true,
                    onPressed: _busy ? null : _pick,
                  ),
                  if (_logo != null)
                    SettingsButton(
                      label: l10n.receiptLogoRemove,
                      danger: true,
                      onPressed: _busy ? null : _clear,
                    ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

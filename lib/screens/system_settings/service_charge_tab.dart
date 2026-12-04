import 'package:flutter/material.dart';
import '../../utils/money.dart';

import '../../l10n/app_l10n.dart';
import '../../services/settings_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../widgets/buttons.dart';
import 'service_charges_block.dart';
import 'shared/system_settings_section.dart';
import 'shared/system_settings_section_switcher.dart';

/// Where the service charge is set. The number here is added to every bill on
/// top of what was ordered, after any discount — a 200-manat order at 10% is
/// charged 220 — so the screen says that out loud with a worked example rather
/// than leaving a bare percent field.
class ServiceChargeTab extends StatefulWidget {
  const ServiceChargeTab({
    super.key,
    required this.onSectionSelected,
    required this.visibleSections,
  });

  final ValueChanged<SystemSettingsSection> onSectionSelected;
  final List<SystemSettingsSection> visibleSections;

  @override
  State<ServiceChargeTab> createState() => _ServiceChargeTabState();
}

class _ServiceChargeTabState extends State<ServiceChargeTab> {
  final SettingsApiService _api = SettingsApiService();
  final TextEditingController _bookingFee = TextEditingController();

  BranchSettings? _settings;
  bool _loading = true;
  bool _savingFee = false;
  String? _feeError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _bookingFee.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
    });
    try {
      final settings = await _api.fetch();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _bookingFee.text = _format(settings.bookingFee);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
    }
  }

  static String _format(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';

  double? get _enteredFee {
    final text = _bookingFee.text.trim().replaceAll(',', '.');
    if (text.isEmpty) return 0;
    final value = double.tryParse(text);
    if (value == null || value < 0) return null;
    return value;
  }

  Future<void> _saveFee() async {
    final value = _enteredFee;
    if (value == null) {
      setState(() => _feeError = l10nOfRead(context).bookingFeeInvalid);
      return;
    }
    setState(() {
      _savingFee = true;
      _feeError = null;
    });
    try {
      final saved = await _api.update(bookingFee: value);
      if (!mounted) return;
      setState(() {
        _settings = saved;
        _savingFee = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).bookingFeeSaved)),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _savingFee = false;
        _feeError = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          // In a Row like every other tab: on its own the switcher stretched
          // to the full width and the chips drifted to the middle.
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SystemSettingsSectionSwitcher(
                selected: SystemSettingsSection.serviceCharge,
                onSelected: widget.onSectionSelected,
                visibleSections: widget.visibleSections,
              ),
            ],
          ),
        ),
        if (_loading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderDefault),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Процент за обслуживание отсюда ушёл.
                      //
                      // Он и был услугой — «за то, что вас обслужили», —
                      // просто заведённой мимо справочника, где уже живут
                      // VIP-комната и пробковый сбор. Теперь он заводится
                      // там же, внизу этой страницы, с пометкой «ставится
                      // сама»: одно понятие вместо двух, и кафе может
                      // завести обслуживание отдельно по залам.
                      // What a booked table costs, beside the charge it is
                      // most like: both are added to the bill on top of the
                      // food, and a manager setting one is thinking about the
                      // other.
                      const SizedBox(height: 24),
                      Container(height: 1, color: AppColors.borderDefault),
                      const SizedBox(height: 24),
                      Text(l10n.bookingFee, style: AppStyle.h4Semibold),
                      const SizedBox(height: 6),
                      Text(
                        l10n.bookingFeeHint,
                        style: AppStyle.b2Regular.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: 160,
                        child: TextField(
                          controller: _bookingFee,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() => _feeError = null),
                          decoration: InputDecoration(
                            labelText: l10n.bookingFeeField,
                            suffixText: Money.currency,
                            filled: true,
                            fillColor: AppColors.backgroundSecondary,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      if ((_enteredFee ?? 0) == 0) ...[
                        const SizedBox(height: 12),
                        Text(
                          l10n.bookingFeeOff,
                          style: AppStyle.b2Regular.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                      if (_feeError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _feeError!,
                          style: AppStyle.b2Regular.copyWith(
                            color: AppColors.textError,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      AppButton.primary(
                        onPressed: _savingFee ? () {} : _saveFee,
                        text: _savingFee ? '…' : l10n.save,
                        style: AppStyle.b1Semibold,
                        boxShadow: const [],
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      if (_settings != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          l10n.bookingFeeCurrent(
                            _settings!.bookingFee.toStringAsFixed(2),
                          ),
                          style: AppStyle.b3Regular.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                      // Третий блок к двум числам филиала: этих может быть
                      // сколько угодно, и они живут своей таблицей.
                      const SizedBox(height: 24),
                      Container(height: 1, color: AppColors.borderDefault),
                      const SizedBox(height: 24),
                      const ServiceChargesBlock(),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

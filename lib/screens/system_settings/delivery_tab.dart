import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../services/settings_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../widgets/buttons.dart';
import 'shared/system_settings_section.dart';
import 'shared/system_settings_section_switcher.dart';
import 'shared/settings_card.dart';

/// What delivery costs, and how far it goes.
///
/// Until now the fee was typed into each delivery order and nothing checked
/// it, so the same trip cost whatever the person taking the call remembered.
class DeliveryTab extends StatefulWidget {
  const DeliveryTab({
    super.key,
    required this.onSectionSelected,
    required this.visibleSections,
    this.api,
  });

  final ValueChanged<SystemSettingsSection> onSectionSelected;
  final List<SystemSettingsSection> visibleSections;

  /// Injectable so the screen can be tested without a server.
  final SettingsApiService? api;

  @override
  State<DeliveryTab> createState() => _DeliveryTabState();
}

class _DeliveryTabState extends State<DeliveryTab> {
  late final SettingsApiService _api = widget.api ?? SettingsApiService();

  final _fee = TextEditingController();
  final _minOrder = TextEditingController();
  final _freeFrom = TextEditingController();
  final _etaMin = TextEditingController();
  final _etaMax = TextEditingController();
  final _radius = TextEditingController();
  final _courierFee = TextEditingController();

  /// Null — бокс не знает настройку, и переключатель не показывается.
  bool? _toCafe;

  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _fee,
      _minOrder,
      _freeFrom,
      _etaMin,
      _etaMax,
      _radius,
      _courierFee,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _money(double? value) =>
      value == null ? '' : value.toStringAsFixed(2);

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await _api.fetch();
      if (!mounted) return;
      setState(() {
        _fee.text = _money(s.deliveryFee);
        _minOrder.text = _money(s.minOrder);
        _freeFrom.text = _money(s.freeDeliveryFrom);
        _etaMin.text = s.deliveryEtaMin?.toString() ?? '';
        _etaMax.text = s.deliveryEtaMax?.toString() ?? '';
        _radius.text = _money(s.deliveryRadiusKm);
        _courierFee.text = _money(s.courierFee);
        _toCafe = s.deliveryFeeToCafe;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  /// Empty is a real answer here: no free-delivery line, no radius, no
  /// promised time. Only a figure that cannot be read at all is a mistake.
  double? _number(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final freeFrom = _number(_freeFrom);
      await _api.update(
        deliveryFee: _number(_fee) ?? 0,
        minOrder: _number(_minOrder) ?? 0,
        // Sent whether or not it has a value: clearing the box is how the
        // line is taken off, and a plain null would read as "leave it".
        setFreeDeliveryFrom: true,
        freeDeliveryFrom: freeFrom,
        deliveryEtaMin: int.tryParse(_etaMin.text.trim()),
        deliveryEtaMax: int.tryParse(_etaMax.text.trim()),
        deliveryRadiusKm: _number(_radius),
        courierFee: _number(_courierFee),
        deliveryFeeToCafe: _toCafe,
      );
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).settingsSavedToast)),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$error';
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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SystemSettingsSectionSwitcher(
                selected: SystemSettingsSection.delivery,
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
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SettingsCard(
                      title: l10n.deliveryTab,
                      hint: l10n.deliveryHint,
                      children: [
                        Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            SettingsNumberField(
                              controller: _fee,
                              label: l10n.deliveryFeeField,
                              suffix: 'TMT',
                            ),
                            SettingsNumberField(
                              controller: _minOrder,
                              label: l10n.minOrderField,
                              suffix: 'TMT',
                            ),
                            SettingsNumberField(
                              controller: _freeFrom,
                              label: l10n.freeDeliveryFromField,
                              suffix: 'TMT',
                            ),
                            SettingsNumberField(
                              controller: _radius,
                              label: l10n.deliveryRadiusField,
                              suffix: 'km',
                            ),
                            SettingsNumberField(
                              controller: _etaMin,
                              label:
                                  '${l10n.deliveryEtaField} · ${l10n.deliveryEtaFrom}',
                              width: 170,
                            ),
                            SettingsNumberField(
                              controller: _etaMax,
                              label:
                                  '${l10n.deliveryEtaField} · ${l10n.deliveryEtaTo}',
                              width: 170,
                            ),
                            SettingsNumberField(
                              controller: _courierFee,
                              label: l10n.courierFeeField,
                              suffix: 'TMT',
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.freeDeliveryHint,
                          style: AppStyle.b3Regular.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    if (_toCafe != null)
                      SettingsCard(
                        title: l10n.deliveryFeeGoesTo,
                        hint: l10n.deliveryFeeGoesToHint,
                        children: [
                          SettingsSwitch(
                            label: l10n.deliveryFeeToCafe,
                            hint: _toCafe!
                                ? l10n.deliveryFeeToCafeOn
                                : l10n.deliveryFeeToCafeOff,
                            value: _toCafe!,
                            onChanged: (v) => setState(() => _toCafe = v),
                          ),
                        ],
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _error!,
                          style: AppStyle.b2Regular.copyWith(
                            color: AppColors.textError,
                          ),
                        ),
                      ),
                    AppButton.primary(
                      onPressed: _saving ? () {} : _save,
                      text: _saving ? '…' : l10n.save,
                      style: AppStyle.b1Semibold,
                      boxShadow: const [],
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

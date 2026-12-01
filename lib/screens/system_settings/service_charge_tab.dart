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
  final TextEditingController _percent = TextEditingController();
  final TextEditingController _bookingFee = TextEditingController();

  BranchSettings? _settings;
  bool _loading = true;
  bool _saving = false;
  bool _savingFee = false;
  String? _error;
  String? _feeError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _percent.dispose();
    _bookingFee.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final settings = await _api.fetch();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _percent.text = _format(settings.serviceTaxPercent);
        _bookingFee.text = _format(settings.bookingFee);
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

  static String _format(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';

  double? get _entered {
    final text = _percent.text.trim().replaceAll(',', '.');
    if (text.isEmpty) return 0;
    final value = double.tryParse(text);
    if (value == null || value < 0 || value > 100) return null;
    return value;
  }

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

  Future<void> _save() async {
    final value = _entered;
    if (value == null) {
      setState(() => _error = l10nOfRead(context).serviceChargeInvalid);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await _api.update(serviceTaxPercent: value);
      if (!mounted) return;
      setState(() {
        _settings = saved;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).serviceChargeSaved)),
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
    final value = _entered ?? 0;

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
                      Text(l10n.serviceCharge, style: AppStyle.h4Semibold),
                      const SizedBox(height: 6),
                      Text(
                        l10n.serviceChargeHint,
                        style: AppStyle.b2Regular.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: 160,
                        child: TextField(
                          controller: _percent,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() => _error = null),
                          decoration: InputDecoration(
                            labelText: l10n.serviceChargePercentField,
                            suffixText: '%',
                            filled: true,
                            fillColor: AppColors.backgroundSecondary,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // A worked example, because a percent on its own does not
                      // tell a manager what a guest will actually be charged.
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundBrandSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          l10n.serviceChargeExample(
                            '200',
                            (200 * value / 100).toStringAsFixed(2),
                            (200 + 200 * value / 100).toStringAsFixed(2),
                          ),
                          style: AppStyle.b1Medium,
                        ),
                      ),
                      if (value == 0) ...[
                        const SizedBox(height: 12),
                        Text(
                          l10n.serviceChargeOff,
                          style: AppStyle.b2Regular.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: AppStyle.b2Regular.copyWith(
                            color: AppColors.textError,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      AppButton.primary(
                        onPressed: _saving ? () {} : _save,
                        text: _saving ? '…' : l10n.save,
                        style: AppStyle.b1Semibold,
                        boxShadow: const [],
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      if (_settings != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          l10n.serviceChargeCurrent(
                            _format(_settings!.serviceTaxPercent),
                          ),
                          style: AppStyle.b3Regular.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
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

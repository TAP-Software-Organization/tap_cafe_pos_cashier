import 'package:flutter/material.dart';
import '../../utils/money.dart';

import '../../l10n/app_l10n.dart';
import '../../services/settings_api_service.dart';
import '../../services/tables_api_service.dart';
import '../../utils/colors.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_section_scaffold.dart';
import 'service_charges_block.dart';
import 'shared/settings_card.dart';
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
    this.api,
    this.tablesApi,
  });

  /// Подставные сервисы — для тестов раскладки. Null (так везде в кассе) —
  /// настоящие, как было.
  final SettingsApiService? api;
  final TablesApiService? tablesApi;

  final ValueChanged<SystemSettingsSection> onSectionSelected;
  final List<SystemSettingsSection> visibleSections;

  @override
  State<ServiceChargeTab> createState() => _ServiceChargeTabState();
}

class _ServiceChargeTabState extends State<ServiceChargeTab> {
  late final SettingsApiService _api = widget.api ?? SettingsApiService();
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
    _canAddCharge.dispose();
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

  final _charges = GlobalKey<ServiceChargesBlockState>();

  /// Блок услуг говорит, можно ли открыть форму новой услуги.
  final _canAddCharge = ValueNotifier<bool>(false);

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SystemSettingsTabHead(
          selected: SystemSettingsSection.serviceCharge,
          onSelected: widget.onSectionSelected,
          visibleSections: widget.visibleSections,
        ),
        Expanded(
          child: SettingsTabBody(
            loading: _loading,
            actions: [
              if (!_loading) ...[
                // Единственное красное на экране. Пока у блока открыта
                // форма или он сохраняет/грузит, плитка выключена.
                ValueListenableBuilder<bool>(
                  valueListenable: _canAddCharge,
                  builder: (context, canAdd, _) => GlassSectionAction(
                    label: l10n.addServiceCharge,
                    icon: Icons.add,
                    tone: GlassTileTone.primary,
                    onPressed: canAdd
                        ? () => _charges.currentState?.openNewForm()
                        : null,
                  ),
                ),
              ],
            ],
            children: [
              // Процент за обслуживание отсюда ушёл.
              //
              // Он и был услугой — «за то, что вас обслужили», — просто
              // заведённой мимо справочника, где уже живут VIP-комната и
              // пробковый сбор. Теперь он заводится там же, внизу этой
              // страницы, с пометкой «ставится сама»: одно понятие вместо
              // двух, и кафе может завести обслуживание отдельно по залам.
              // What a booked table costs, beside the charge it is most
              // like: both are added to the bill on top of the food, and a
              // manager setting one is thinking about the other.
              SettingsCard(
                title: l10n.bookingFee,
                children: [
                  SettingsNote(l10n.bookingFeeHint),
                  const SizedBox(height: 12),
                  SettingsNumberField(
                    controller: _bookingFee,
                    label: l10n.bookingFeeField,
                    suffix: Money.currency,
                    onChanged: (_) => setState(() => _feeError = null),
                  ),
                  const SizedBox(height: 12),
                  // «Сохранить» брони — в её части, чёрная: она сохраняет
                  // только плату за бронь, а не всю вкладку.
                  SettingsButton(
                    key: const ValueKey('booking_fee_save'),
                    label: _savingFee ? '…' : l10n.save,
                    primary: true,
                    onPressed: _savingFee ? null : _saveFee,
                  ),
                  if ((_enteredFee ?? 0) == 0) ...[
                    const SizedBox(height: 8),
                    SettingsNote(l10n.bookingFeeOff),
                  ],
                  if (_feeError != null) ...[
                    const SizedBox(height: 8),
                    SettingsNote(_feeError!, color: AppColors.tintInk),
                  ],
                  if (_settings != null) ...[
                    const SizedBox(height: 8),
                    SettingsNote(
                      l10n.bookingFeeCurrent(
                        Money.amount(_settings!.bookingFee),
                      ),
                    ),
                  ],
                ],
              ),
              // Третий блок к двум числам филиала: этих может быть сколько
              // угодно, и они живут своей таблицей.
              ServiceChargesBlock(
                key: _charges,
                api: widget.api,
                tablesApi: widget.tablesApi,
                addByTile: true,
                canAddNew: _canAddCharge,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

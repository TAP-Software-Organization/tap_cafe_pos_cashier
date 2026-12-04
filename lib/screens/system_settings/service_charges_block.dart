import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_l10n.dart';
import '../../models/restaurant_hall.dart';
import '../../models/restaurant_table.dart';
import '../../services/settings_api_service.dart';
import '../../services/tables_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/ds/ds.dart';

/// Что филиал берёт деньги за, кроме еды.
///
/// Рядом с процентом за обслуживание и платой за бронь — оба тоже кладутся
/// в счёт поверх еды, и управляющий, который настраивает одно, думает и о
/// другом. Разница в том, что тех ровно два и они живут колонками филиала,
/// а этих сколько угодно: VIP-комната, пробковый сбор, сервировка.
///
/// Услуга с залом попадает в каждый заказ за столом этого зала; услуга без
/// зала добавляется кассиром руками. Форма одна и та же и для новой услуги,
/// и для правки существующей — полей мало, а два почти одинаковых экрана
/// расходятся на первой же правке.
class ServiceChargesBlock extends StatefulWidget {
  const ServiceChargesBlock({super.key});

  @override
  State<ServiceChargesBlock> createState() => _ServiceChargesBlockState();
}

/// Нет зала — значит «только вручную». Пикер не умеет пустое значение, а
/// `null` у него означает «ещё не выбрано», что здесь другой ответ.
const String _noHall = '';

class _ServiceChargesBlockState extends State<ServiceChargesBlock> {
  final SettingsApiService _api = SettingsApiService();
  final TablesApiService _tables = TablesApiService();

  final TextEditingController _name = TextEditingController();
  final TextEditingController _amount = TextEditingController();

  List<ServiceChargeRow> _charges = const [];
  List<RestaurantHall> _halls = const [];
  List<RestaurantTable> _tablesList = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  /// Какая услуга сейчас в форме: null — формы нет, '' — новая, иначе id.
  String? _editing;
  String _type = 'FIXED';
  String _direction = 'CHARGE';
  String _hallId = _noHall;
  String _tableId = _noHall;

  /// Услуга встаёт на заказ сама, без кассира. Так в справочник переехало
  /// обслуживание: раньше это был процент на филиале, отдельным понятием.
  bool _auto = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final charges = await _api.fetchServiceCharges();
      // Залы нужны и для пикера, и чтобы в списке было написано, к какому
      // залу услуга привязана, а не голый id.
      final halls = await _tables.fetchHalls();
      // И столы: услугу можно повесить на один стол, а не на весь зал —
      // «вот эта кабинка стоит денег».
      final tables = await _tables.fetchTables();
      if (!mounted) return;
      setState(() {
        _charges = charges;
        _halls = halls;
        _tablesList = tables;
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

  String? _tableName(String? id) {
    if (id == null) return null;
    for (final table in _tablesList) {
      if (table.id == id) return table.name;
    }
    return null;
  }

  String? _hallName(String? id) {
    if (id == null) return null;
    for (final hall in _halls) {
      if (hall.id == id) return hall.name;
    }
    return null;
  }

  void _openForm([ServiceChargeRow? row]) {
    setState(() {
      _editing = row?.id ?? '';
      _error = null;
      _name.text = row?.name ?? '';
      _amount.text = row == null ? '' : _formatAmount(row);
      _type = row?.chargeType ?? 'FIXED';
      _direction = row?.direction ?? 'CHARGE';
      _hallId = row?.hallId ?? _noHall;
      _tableId = row?.tableId ?? _noHall;
      _auto = row?.isAuto ?? false;
    });
  }

  void _closeForm() => setState(() {
    _editing = null;
    _error = null;
  });

  static String _formatAmount(ServiceChargeRow row) =>
      row.amount == row.amount.roundToDouble()
      ? row.amount.toStringAsFixed(0)
      : row.amount.toString();

  Future<void> _save() async {
    final l10n = l10nOfRead(context);
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = l10n.serviceChargeNameRequired);
      return;
    }
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    if (amount == null || amount < 0 || (_type == 'PERCENT' && amount > 100)) {
      setState(() => _error = l10n.serviceChargeAmountInvalid);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final hallId = _hallId == _noHall ? null : _hallId;
      // Стол перебивает зал: кабинка — это уже не «вся веранда».
      final tableId = _tableId == _noHall ? null : _tableId;
      if (_editing == null || _editing!.isEmpty) {
        await _api.createServiceCharge(
          name: name,
          direction: _direction,
          chargeType: _type,
          isAuto: _auto,
          tableId: tableId,
          amount: amount,
          hallId: hallId,
        );
      } else {
        await _api.updateServiceCharge(
          _editing!,
          name: name,
          direction: _direction,
          chargeType: _type,
          isAuto: _auto,
          tableId: tableId,
          amount: amount,
          hallId: hallId,
          clearHall: hallId == null,
          clearTable: tableId == null,
        );
      }
      if (!mounted) return;
      setState(() {
        _saving = false;
        _editing = null;
      });
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$error';
      });
    }
  }

  Future<void> _delete(ServiceChargeRow row) async {
    try {
      await _api.deleteServiceCharge(row.id);
      if (!mounted) return;
      if (_editing == row.id) _closeForm();
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.serviceCharges, style: AppStyle.h4Semibold),
        const SizedBox(height: 6),
        Text(
          l10n.serviceChargesHint,
          style: AppStyle.b2Regular.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          )
        else ...[
          if (_charges.isEmpty && _editing == null)
            Text(
              l10n.noServiceCharges,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textTertiary),
            ),
          for (final row in _charges) _row(context, row),
          if (_editing != null) ...[
            const SizedBox(height: 12),
            _form(context),
          ] else ...[
            const SizedBox(height: 12),
            DsButton(
              label: l10n.addServiceCharge,
              icon: Icons.add,
              onPressed: () => _openForm(),
            ),
          ],
          if (_error != null && _editing == null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
            ),
          ],
        ],
      ],
    );
  }

  Widget _row(BuildContext context, ServiceChargeRow row) {
    final l10n = l10nOf(context);
    // Стол перебивает зал: услуга, повешенная на кабинку, достаётся ей, а
    // не всей веранде.
    final hall = _tableName(row.tableId) ?? _hallName(row.hallId);
    // Со знаком: «200.00 m» и «−200.00 m» в списке рядом должны различаться
    // раньше, чем кассир дочитает название.
    final sign = row.isDiscount ? '−' : '';
    final price = row.isPercent
        ? '$sign${_formatAmount(row)} %'
        : '$sign${Money.format(row.amount)}';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: InkWell(
        onTap: () => _openForm(row),
        borderRadius: BorderRadius.circular(AppRadius.r12),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.s3),
          decoration: BoxDecoration(
            color: AppColors.backgroundSecondary,
            borderRadius: BorderRadius.circular(AppRadius.r12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(row.name, style: AppStyle.b1Medium),
                    const SizedBox(height: 2),
                    Text(
                      // Сама услуга встаёт или её добавляет кассир, и если
                      // сама — то куда: во все заказы за столом или только в
                      // заказы одного зала. Без этой строки список не
                      // отличает обслуживание от пробкового сбора.
                      row.isAuto
                          ? (hall == null
                                ? l10n.serviceChargeAutoEverywhere
                                : l10n.serviceChargeAutoInHall(hall))
                          : (hall ?? l10n.serviceChargeByHand),
                      style: AppStyle.b3Regular.copyWith(
                        color: row.isAuto
                            ? AppColors.textBrand
                            : AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s3),
              Text(
                price,
                style: AppStyle.b1Semibold.copyWith(
                  color: row.isDiscount
                      ? AppColors.textSuccess
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpace.s3),
              IconButton(
                tooltip: l10n.delete,
                icon: const Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: AppColors.textTertiary,
                ),
                onPressed: () => showConfirmDialog(
                  context: context,
                  title: l10n.deleteServiceCharge,
                  message: l10n.deleteServiceChargeConfirm(row.name),
                  cancelLabel: l10n.cancel,
                  confirmLabel: l10n.delete,
                  confirmIsDestructive: true,
                  onConfirm: () => _delete(row),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _form(BuildContext context) {
    final l10n = l10nOf(context);

    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.backgroundDefault,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            style: AppStyle.b2Medium,
            decoration: InputDecoration(
              labelText: l10n.serviceChargeNameField,
              hintText: l10n.serviceChargeNameHint,
              filled: true,
              fillColor: AppColors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s3),
          // Сначала знак, потом вид цены: «минус двадцать процентов» и
          // читается в этом порядке.
          DsSegment<String>(
            value: _direction,
            onChanged: (value) => setState(() => _direction = value),
            items: [
              DsSegmentItem(
                value: 'CHARGE',
                label: l10n.serviceDirectionCharge,
              ),
              DsSegmentItem(
                value: 'DISCOUNT',
                label: l10n.serviceDirectionDiscount,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s3),
          DsSegment<String>(
            value: _type,
            onChanged: (value) => setState(() => _type = value),
            items: [
              DsSegmentItem(value: 'FIXED', label: l10n.serviceChargeFixed),
              DsSegmentItem(
                value: 'PERCENT',
                label: l10n.serviceChargePercentType,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s3),
          SizedBox(
            width: 180,
            child: TextField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              style: AppStyle.b2Medium,
              decoration: InputDecoration(
                labelText: l10n.serviceChargeAmountField,
                suffixText: _type == 'PERCENT' ? '%' : Money.currency,
                filled: true,
                fillColor: AppColors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s3),
          DsPickerField<String>(
            label: l10n.serviceChargeHall,
            hint: l10n.serviceChargeByHand,
            selected: _hallId,
            options: [
              DsPickerOption(value: _noHall, label: l10n.serviceChargeByHand),
              for (final hall in _halls)
                DsPickerOption(value: hall.id, label: hall.name),
            ],
            onSelected: (value) => setState(() => _hallId = value),
          ),
          const SizedBox(height: AppSpace.s3),
          // Стол вместо зала: кабинка, терраса у окна, вип-угол. Выбранный
          // стол перебивает зал — услуга достаётся ему одному.
          DsPickerField<String>(
            label: l10n.serviceChargeTable,
            hint: l10n.serviceChargeAnyTable,
            selected: _tableId,
            options: [
              DsPickerOption(value: _noHall, label: l10n.serviceChargeAnyTable),
              for (final table in _tablesList)
                DsPickerOption(
                  value: table.id,
                  label: _hallName(table.hallId) == null
                      ? table.name
                      : '${_hallName(table.hallId)} · ${table.name}',
                ),
            ],
            onSelected: (value) => setState(() => _tableId = value),
          ),
          const SizedBox(height: AppSpace.s3),
          // Та самая галочка, ради которой обслуживание и переехало сюда:
          // услуга с ней встаёт на каждый заказ за столом сама. С залом —
          // только на заказы этого зала, без зала — на все. Навынос и на
          // доставку автоуслуги не попадают: за ними никто не ухаживал.
          SwitchListTile.adaptive(
            value: _auto,
            onChanged: (value) => setState(() => _auto = value),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.serviceChargeAuto, style: AppStyle.b2Medium),
            subtitle: Text(
              l10n.serviceChargeAutoHint,
              style: AppStyle.b3Regular.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.s3),
            Text(
              _error!,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
            ),
          ],
          const SizedBox(height: AppSpace.s4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              DsButton(label: l10n.cancel, onPressed: _closeForm),
              const SizedBox(width: AppSpace.s3),
              DsButton.primary(
                label: l10n.save,
                busy: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

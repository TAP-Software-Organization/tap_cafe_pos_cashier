import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_l10n.dart';
import '../../models/restaurant_hall.dart';
import '../../models/restaurant_table.dart';
import '../../services/settings_api_service.dart';
import '../../services/tables_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/service_groups.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_form_screen.dart';
import 'shared/settings_card.dart';

/// Что филиал берёт деньги за, кроме еды.
///
/// Рядом с процентом за обслуживание и платой за бронь — оба тоже кладутся
/// в счёт поверх еды, и управляющий, который настраивает одно, думает и о
/// другом. Разница в том, что тех ровно два и они живут колонками филиала,
/// а этих сколько угодно: VIP-комната, пробковый сбор, сервировка.
///
/// Услуга с залом попадает в каждый заказ за столом этого зала; услуга без
/// зала добавляется кассиром руками. Одна услуга может стоять на нескольких
/// залах и столах сразу — в таблице это несколько строк, а здесь, как и в
/// кабинете, одна услуга (`groupServiceCharges`). Форма одна и та же и для новой услуги,
/// и для правки существующей — полей мало, а два почти одинаковых экрана
/// расходятся на первой же правке.
class ServiceChargesBlock extends StatefulWidget {
  const ServiceChargesBlock({
    super.key,
    this.api,
    this.tablesApi,
    this.addByTile = false,
    this.canAddNew,
  });

  /// Можно ли сейчас открыть форму новой услуги: блок загружен, формы нет,
  /// сохранение не идёт. Экран слушает это и выключает свою плитку
  /// «Добавить услугу» — иначе она сбрасывала набранное, а посреди
  /// сохранения услуги на несколько залов меняла значения оставшихся строк.
  final ValueNotifier<bool>? canAddNew;

  /// «Добавить услугу» — плиткой справа от карточки раздела; своей кнопки
  /// под списком тогда нет.
  final bool addByTile;

  /// Подставные сервисы — для тестов раскладки. Null — настоящие, как было.
  final SettingsApiService? api;
  final TablesApiService? tablesApi;

  @override
  State<ServiceChargesBlock> createState() => ServiceChargesBlockState();
}

class ServiceChargesBlockState extends State<ServiceChargesBlock> {
  late final SettingsApiService _api = widget.api ?? SettingsApiService();
  late final TablesApiService _tables = widget.tablesApi ?? TablesApiService();

  final TextEditingController _name = TextEditingController();
  final TextEditingController _amount = TextEditingController();

  List<ServiceChargeRow> _charges = const [];
  List<RestaurantHall> _halls = const [];
  List<RestaurantTable> _tablesList = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  /// Какая услуга сейчас в форме: null — формы нет, '' — новая, иначе id
  /// первой строки группы.
  String? _editing;

  /// Строки услуги в форме — все места, где она стоит сейчас.
  List<ServiceChargeRow> _editingRows = const [];
  String _type = 'FIXED';
  String _direction = 'CHARGE';

  /// Где услуга стоит: залы целиком и отдельные столы. Пусто — везде.
  ServiceWhere _where = const ServiceWhere(everywhere: true);

  /// Услуга встаёт на заказ сама, без кассира. Так в справочник переехало
  /// обслуживание: раньше это был процент на филиале, отдельным понятием.
  bool _auto = false;
  bool _onBooking = false;
  final TextEditingController _staffShare = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _staffShare.dispose();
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

  /// Залы со своими столами — для выбора места и для подписи в списке.
  List<ServiceFloorHall> get _floor => [
    for (final hall in _halls)
      ServiceFloorHall(
        id: hall.id,
        name: hall.name,
        tables: [
          for (final table in _tablesList)
            if (table.hallId == hall.id)
              ServiceFloorTable(id: table.id, name: table.name),
        ],
      ),
  ];

  /// «Зал 2 · 4 стола (Stol 2, Stol 4, Stol 5, Stol 6)»; null — на всех столах.
  String? _placeLabel(BuildContext context, ServiceWhere where) {
    final parts = whereParts(where, _floor);
    if (parts == null) return null;
    final l10n = l10nOf(context);
    final out = <String>[
      ...parts.halls,
      if (parts.tables.isNotEmpty)
        '${l10n.serviceChargeTablesCount(parts.tables.length)} '
            '(${parts.tables.join(', ')})',
    ];
    return out.isEmpty ? null : out.join(' · ');
  }

  bool get _canAddNew => !_loading && !_saving && _editing == null;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    widget.canAddNew?.value = _canAddNew;
  }

  void _openForm([ServiceGroup? group]) {
    // Посреди сохранения форму не трогаем: её значения уже пишутся.
    if (_saving) return;
    final row = group?.first;
    setState(() {
      _editing = row?.id ?? '';
      _editingRows = group?.rows ?? const [];
      _error = null;
      _name.text = row?.name ?? '';
      _amount.text = row == null ? '' : _formatAmount(row);
      _type = row?.chargeType ?? 'FIXED';
      _direction = row?.direction ?? 'CHARGE';
      _where = group?.where ?? const ServiceWhere(everywhere: true);
      _auto = row?.isAuto ?? false;
      _onBooking = row?.onBooking ?? false;
      _staffShare.text = row == null || row.staffSharePercent == 0
          ? ''
          : _formatPercent(row.staffSharePercent);
    });
  }

  void _closeForm() => setState(() {
    _editing = null;
    _error = null;
  });

  /// Доля печатается без лишнего нуля: «50», а не «50.0».
  static String _formatPercent(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();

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

    // Доля персонала: пусто — ноль, то есть услуга не про деньги зала.
    final shareText = _staffShare.text.trim().replaceAll(',', '.');
    final share = shareText.isEmpty ? 0.0 : double.tryParse(shareText);
    if (share == null || share < 0 || share > 100) {
      setState(() => _error = l10n.serviceChargeStaffShareInvalid);
      return;
    }

    // Всё, что уйдёт на бокс, снято с формы до первого запроса: сохранение
    // услуги на несколько залов — цикл запросов, и каждая строка должна
    // получить одни и те же значения, что бы ни случилось с формой по пути.
    final direction = _direction;
    final type = _type;
    final auto = _auto;
    final onBooking = _onBooking;
    final editingRows = _editingRows;
    final chosen = _where;
    final floor = _floor;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      // Стол зала, выбранного целиком, отдельно не пишется — иначе заказ за
      // ним получил бы услугу дважды. Ничего не отмечено — значит везде.
      var where = normalizeWhere(chosen, floor);
      if (where.isEmpty) where = const ServiceWhere(everywhere: true);
      final plan = planServiceSave(editingRows, where);
      Future<void> write(ServiceChargeRow row, [ServicePlace? place]) =>
          _api.updateServiceCharge(
            row.id,
            name: name,
            direction: direction,
            chargeType: type,
            isAuto: auto,
            staffSharePercent: share,
            onBooking: onBooking,
            amount: amount,
            hallId: place?.hallId,
            tableId: place?.tableId,
            clearHall: place != null && place.hallId == null,
            clearTable: place != null && place.tableId == null,
          );
      for (final row in plan.keep) {
        await write(row);
      }
      for (final (row, place) in plan.move) {
        await write(row, place);
      }
      for (final place in plan.create) {
        await _api.createServiceCharge(
          name: name,
          direction: direction,
          chargeType: type,
          isAuto: auto,
          staffSharePercent: share,
          onBooking: onBooking,
          amount: amount,
          hallId: place.hallId,
          tableId: place.tableId,
        );
      }
      for (final row in plan.delete) {
        await _api.deleteServiceCharge(row.id);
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

  Future<void> _delete(ServiceGroup group) async {
    try {
      for (final row in group.rows) {
        await _api.deleteServiceCharge(row.id);
      }
      if (!mounted) return;
      if (_editing == group.id) _closeForm();
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '$error');
    }
  }

  /// Форма новой услуги — по плитке «Добавить услугу» справа.
  void openNewForm() {
    if (_canAddNew) _openForm();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final groups = groupServiceCharges(_charges);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroupHead(title: l10n.serviceCharges),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
          child: SettingsNote(l10n.serviceChargesHint),
        ),
        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          )
        else ...[
          if (_charges.isEmpty && _editing == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: SettingsNote(l10n.noServiceCharges),
            ),
          for (final (i, group) in groups.indexed)
            _row(context, group, last: i == groups.length - 1),
          if (_editing != null) ...[
            const SizedBox(height: 12),
            _form(context),
          ] else if (!widget.addByTile) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: SettingsButton(
                label: l10n.addServiceCharge,
                icon: Icons.add,
                onPressed: () => _openForm(),
              ),
            ),
          ],
          if (_error != null && _editing == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
              child: SettingsNote(_error!, color: AppColors.tintInk),
            ),
        ],
      ],
    );
  }

  Widget _row(BuildContext context, ServiceGroup group, {bool last = false}) {
    final l10n = l10nOf(context);
    final row = group.first;
    // Все места услуги одной строкой: залы целиком, потом отдельные столы.
    final hall = _placeLabel(context, group.where);
    // Со знаком: «200.00 m» и «−200.00 m» в списке рядом должны различаться
    // раньше, чем кассир дочитает название.
    final sign = row.isDiscount ? '−' : '';
    final price = row.isPercent
        ? '$sign${_formatAmount(row)} %'
        : '$sign${Money.format(row.amount)}';

    return InkWell(
      onTap: () => _openForm(group),
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: AppColors.hair)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    row.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: row.isAuto ? AppColors.ink2 : AppColors.ink3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Text(
              price,
              maxLines: 1,
              softWrap: false,
              style: AppStyle.body.copyWith(
                fontWeight: FontWeight.w800,
                color: row.isDiscount ? AppColors.ok : AppColors.ink,
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            GlassIconButton(
              icon: Icons.delete_outline,
              tooltip: l10n.delete,
              size: AppLayout.touchMin,
              level: GlassLevel.strong,
              color: AppColors.tintInk,
              blur: false,
              onPressed: () => showConfirmDialog(
                context: context,
                title: l10n.deleteServiceCharge,
                message: l10n.deleteServiceChargeConfirm(row.name),
                cancelLabel: l10n.cancel,
                confirmLabel: l10n.delete,
                confirmIsDestructive: true,
                onConfirm: () => _delete(group),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form(BuildContext context) {
    final l10n = l10nOf(context);
    const gap = SizedBox(height: AppSpace.g6);
    final digits = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];

    return Container(
      padding: const EdgeInsets.all(AppSpace.g6),
      decoration: BoxDecoration(
        color: AppColors.solid,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsTextField(
            controller: _name,
            label: l10n.serviceChargeNameField,
            hintText: l10n.serviceChargeNameHint,
          ),
          gap,
          // Сначала знак, потом вид цены: «минус двадцать процентов» и
          // читается в этом порядке.
          SettingsChoice<String>(
            value: _direction,
            onChanged: (value) => setState(() => _direction = value),
            items: [
              ('CHARGE', l10n.serviceDirectionCharge),
              ('DISCOUNT', l10n.serviceDirectionDiscount),
            ],
          ),
          const SizedBox(height: AppSpace.g3),
          SettingsChoice<String>(
            value: _type,
            onChanged: (value) => setState(() => _type = value),
            items: [
              ('FIXED', l10n.serviceChargeFixed),
              ('PERCENT', l10n.serviceChargePercentType),
            ],
          ),
          gap,
          SizedBox(
            width: 200,
            child: SettingsTextField(
              controller: _amount,
              label: l10n.serviceChargeAmountField,
              suffix: _type == 'PERCENT' ? '%' : Money.currency,
              numeric: true,
              inputFormatters: digits,
            ),
          ),
          gap,
          _wherePicker(context),
          gap,
          // Та самая галочка, ради которой обслуживание и переехало сюда:
          // услуга с ней встаёт на каждый заказ за столом сама. С залом —
          // только на заказы этого зала, без зала — на все. Навынос и на
          // доставку автоуслуги не попадают: за ними никто не ухаживал.
          SettingsSwitch(
            label: l10n.serviceChargeAuto,
            hint: l10n.serviceChargeAutoHint,
            value: _auto,
            onChanged: (value) => setState(() => _auto = value),
          ),
          // Плата за придержанный стол: встаёт на заказ у брони, один раз на
          // бронь, а не на каждый заказ за столом.
          SettingsSwitch(
            label: l10n.serviceChargeOnBooking,
            hint: l10n.serviceChargeOnBookingHint,
            value: _onBooking,
            onChanged: (value) => setState(() => _onBooking = value),
          ),
          gap,
          // Доля персонала (Расул, 17 дек 2026): сколько из этой услуги идёт
          // официантам. По ней официант видит свой заработок, и по ней же
          // считается, сколько залу отдавать. Пусто — услуга к деньгам зала
          // отношения не имеет: время столов, кабинка, бронь.
          SizedBox(
            width: 200,
            child: SettingsTextField(
              controller: _staffShare,
              label: l10n.serviceChargeStaffShare,
              suffix: '%',
              numeric: true,
              inputFormatters: digits,
            ),
          ),
          const SizedBox(height: 6),
          SettingsNote(l10n.serviceChargeStaffShareHint),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.s3),
            SettingsNote(_error!, color: AppColors.tintInk),
          ],
          const SizedBox(height: AppSpace.g7),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SettingsButton(label: l10n.cancel, onPressed: _closeForm),
              const SizedBox(width: AppSpace.g3),
              SettingsButton(
                label: _saving ? '…' : l10n.save,
                primary: true,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Залы и столы галочками. «Все столы» — пустой выбор; зал целиком
  /// закрашивает свои столы; стол, снятый с целого зала, превращает зал в
  /// «все столы, кроме этого».
  Widget _wherePicker(BuildContext context) {
    final l10n = l10nOf(context);
    final floor = _floor;
    final all =
        _where.everywhere ||
        (_where.hallIds.isEmpty && _where.tableIds.isEmpty);

    void toggleTableIn(ServiceFloorHall hall, String tableId) {
      setState(() {
        if (_where.hallIds.contains(hall.id)) {
          final off = toggleHall(_where, hall);
          _where = off.copyWith(
            tableIds: [
              ...off.tableIds,
              for (final t in hall.tables)
                if (t.id != tableId) t.id,
            ],
          );
        } else {
          _where = toggleTable(_where, tableId);
        }
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.serviceChargeWhere,
          style: AppStyle.label.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.ink2,
          ),
        ),
        const SizedBox(height: 2),
        SettingsNote(l10n.serviceChargeWhereHint),
        const SizedBox(height: AppSpace.s2),
        GlassChoicePill(
          label: l10n.serviceChargeAllTables,
          selected: all,
          onPressed: () =>
              setState(() => _where = const ServiceWhere(everywhere: true)),
        ),
        for (final hall in floor) ...[
          const SizedBox(height: AppSpace.s3),
          Row(
            children: [
              Expanded(
                child: Text(
                  hall.name,
                  style: AppStyle.label.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              GlassChoicePill(
                label: l10n.serviceChargeWholeHall,
                selected: _where.hallIds.contains(hall.id),
                onPressed: () =>
                    setState(() => _where = toggleHall(_where, hall)),
              ),
            ],
          ),
          if (hall.tables.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s2),
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                for (final table in hall.tables)
                  GlassChoicePill(
                    label: table.name,
                    selected:
                        _where.hallIds.contains(hall.id) ||
                        _where.tableIds.contains(table.id),
                    onPressed: () => toggleTableIn(hall, table.id),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

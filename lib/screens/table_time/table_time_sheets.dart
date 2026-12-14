import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/app_permissions.dart';
import '../../models/table_time.dart';
import '../../providers/auth_provider.dart';
import '../../services/table_time_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../utils/table_time_format.dart' show formatClock, liveTime;

/// Панель стола: открыть игру или управлять идущей.
///
/// Всё одной панелью, без всплывающих меню: кассир работает пальцем по
/// планшету, и выпадающее меню на три точки он ищет дольше, чем нажимает.
class TableTimeSheet extends StatefulWidget {
  const TableTimeSheet({
    super.key,
    required this.tile,
    required this.tiles,
    required this.api,
    this.onOpenOrders,
    this.loadedAt,
  });

  final TableTimeTile tile;

  /// Остальные столы — для переноса игры.
  final List<TableTimeTile> tiles;
  final TableTimeApiService api;

  /// Уйти к счёту этого стола.
  ///
  /// В бильярдной игра и еда — один визит: гость взял стол и заказал чай.
  /// Панель открывается с плана зала, и отсюда же ведёт к заказам, чтобы
  /// между временем и счётом не возвращаться на план. Null там, где панель
  /// открыта не с плана, — тогда кнопки нет.
  final VoidCallback? onOpenOrders;

  /// Когда бокс отдал эту доску. Секунды идут от неё, а не от открытия
  /// панели: между ответом и первым кадром проходит время, и на карточке
  /// плана зала счётчик к этому моменту уже ушёл вперёд.
  final DateTime? loadedAt;

  @override
  State<TableTimeSheet> createState() => _TableTimeSheetState();
}

class _TableTimeSheetState extends State<TableTimeSheet> {
  final TextEditingController _guests = TextEditingController();
  final TextEditingController _note = TextEditingController();

  /// Сколько времени гость оплатил вперёд. Пусто — без предела.
  int? _prepaid;
  bool _busy = false;
  String? _error;
  bool _changed = false;

  /// Засечка, от которой идут секунды, и часы, которые их двигают.
  late final DateTime _since = widget.loadedAt ?? DateTime.now();
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Панель открыта — игра идёт дальше. Пока часы стояли, кассир видел
    // время ответа бокса и сам пересчитывал, сколько прошло.
    if (widget.tile.session?.running ?? false) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _guests.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      _changed = true;
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _busy = false;
      });
    }
  }

  Future<void> _start({bool override = false, bool joinBill = false}) =>
      _run(() async {
        await widget.api.start(
          tableId: widget.tile.tableId,
          prepaidMinutes: _prepaid,
          guestsCount: int.tryParse(_guests.text.trim()),
          overrideBookingHold: override,
          joinOpenBill: joinBill,
          note: _note.text,
        );
      });

  Future<void> _stop(String id) async {
    final l10n = l10nOf(context);
    final ok = await confirmTableAction(
      context,
      title: l10n.ttStopTitle(widget.tile.tableName),
      message: l10n.ttStopQuestion,
      confirmLabel: l10n.ttStop,
    );
    if (!(ok ?? false)) return;
    await _run(() => widget.api.stop(id).then((_) {}));
  }

  Future<void> _extend(String id, int minutes) =>
      _run(() => widget.api.extend(id, minutes).then((_) {}));

  Future<void> _move(String id) async {
    final free = widget.tiles
        .where(
          (t) => t.tableId != widget.tile.tableId && !t.playing && t.sellsTime,
        )
        .toList();
    if (free.isEmpty) {
      setState(() => _error = l10nOf(context).ttNoFreeTable);
      return;
    }
    final target = await showDsDrawer<TableTimeTile>(
      context: context,
      builder: (_) => _MoveSheet(tables: free),
    );
    if (target == null) return;
    await _run(() => widget.api.move(id, target.tableId).then((_) {}));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final user = context.watch<AuthProvider>().user;
    final tile = widget.tile;
    final session = tile.session;
    final mayStart = user?.canSellTableTime ?? false;
    final mayFix = user?.canFixTableTime ?? false;

    return DsDrawerSheet(
      title: tile.tableName,
      subtitle: [
        tile.hallName,
        if (tile.pricePerHour != null)
          l10n.ttPerHour(Money.format(tile.pricePerHour!)),
        if (tile.tariffName != null) tile.tariffName!,
      ].join(' · '),
      onClose: () => Navigator.of(context).pop(_changed),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            Text(
              _error!,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
            ),
            const SizedBox(height: AppSpace.s4),
          ],
          if (session != null && !session.closed)
            ..._running(l10n, tile, session, mayStart: mayStart, mayFix: mayFix)
          else if (!tile.sellsTime)
            Text(
              l10n.ttNoTariffHere,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textTertiary),
            )
          else
            ..._idle(l10n, mayStart: mayStart),
          if (widget.onOpenOrders != null) ...[
            const SizedBox(height: AppSpace.s5),
            Divider(color: AppColors.borderDefault, height: 1),
            const SizedBox(height: AppSpace.s4),
            DsButton(
              label: tile.orderNumber != null
                  ? l10n.ttOpenBill(tile.orderNumber!)
                  : l10n.ttOpenOrders,
              icon: Icons.receipt_long_outlined,
              expand: true,
              onPressed: () {
                Navigator.of(context).pop(_changed);
                widget.onOpenOrders!();
              },
            ),
          ],
        ],
      ),
    );
  }

  /// Стол играет: цифры и кнопки.
  List<Widget> _running(
    dynamic l10n,
    TableTimeTile tile,
    TableSessionView session, {
    required bool mayStart,
    required bool mayFix,
  }) {
    final live = liveTime(tile, _since);
    return [
      Row(
        children: [
          Expanded(
            child: _Figure(
              label: session.paused ? l10n.ttPaused : l10n.ttOnTheClock,
              value: formatClock(live.seconds),
            ),
          ),
          Expanded(
            child: _Figure(label: l10n.ttDue, value: Money.format(live.amount)),
          ),
        ],
      ),
      const SizedBox(height: AppSpace.s3),
      if (session.prepaidEndsAt != null)
        Text(
          session.prepaidOver
              ? l10n.ttPrepaidOver
              : l10n.ttPrepaidUntil(
                  TimeOfDay.fromDateTime(
                    session.prepaidEndsAt!,
                  ).format(context),
                ),
          style: AppStyle.b2Regular.copyWith(
            color: session.prepaidOver
                ? AppColors.textError
                : AppColors.tableBookedText,
          ),
        ),
      if (session.pausedMinutes > 0)
        Text(
          l10n.ttPausedFor(session.pausedMinutes),
          style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
        ),
      if (tile.orderNumber != null)
        Text(
          [
            l10n.ttBill(tile.orderNumber!),
            if (tile.billTotal != null) Money.format(tile.billTotal!),
          ].join(' · '),
          style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
        ),
      const SizedBox(height: AppSpace.s5),
      if (mayStart) ...[
        DsButton(
          label: l10n.ttStop,
          variant: DsButtonVariant.danger,
          expand: true,
          icon: Icons.stop_circle_outlined,
          onPressed: _busy ? null : () => _stop(session.id),
        ),
        const SizedBox(height: AppSpace.s3),
        Text(l10n.ttAddTime, style: AppStyle.labelSm),
        const SizedBox(height: AppSpace.s2),
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s2,
          children: [
            for (final minutes in const [30, 60, 120])
              DsButton(
                label: l10n.ttMinutesShort(minutes),
                onPressed: _busy ? null : () => _extend(session.id, minutes),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s3),
        DsButton(
          label: l10n.ttMove,
          icon: Icons.swap_horiz_outlined,
          onPressed: _busy ? null : () => _move(session.id),
        ),
      ],
      if (mayFix) ...[
        const SizedBox(height: AppSpace.s3),
        session.paused
            ? DsButton(
                label: l10n.ttResume,
                icon: Icons.play_arrow_outlined,
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => widget.api.resume(session.id).then((_) {}),
                      ),
              )
            : DsButton(
                label: l10n.ttPause,
                icon: Icons.pause_outlined,
                onPressed: _busy
                    ? null
                    : () =>
                          _run(() => widget.api.pause(session.id).then((_) {})),
              ),
        const SizedBox(height: AppSpace.s2),
        Text(
          l10n.ttPauseHint,
          style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
        ),
      ],
    ];
  }

  /// Стол свободен: сколько гостей, сколько оплатили вперёд — и «Старт».
  List<Widget> _idle(dynamic l10n, {required bool mayStart}) {
    return [
      DsField(
        label: l10n.ttGuests,
        controller: _guests,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        hintText: '4',
      ),
      const SizedBox(height: AppSpace.s4),
      Text(l10n.ttPrepaid, style: AppStyle.labelSm),
      const SizedBox(height: AppSpace.s2),
      Wrap(
        spacing: AppSpace.s2,
        runSpacing: AppSpace.s2,
        children: [
          for (final minutes in const [30, 60, 120])
            ChoiceChip(
              label: Text(l10n.ttMinutesShort(minutes)),
              selected: _prepaid == minutes,
              onSelected: (_) => setState(
                () => _prepaid = _prepaid == minutes ? null : minutes,
              ),
            ),
          ChoiceChip(
            label: Text(l10n.ttNoPrepaid),
            selected: _prepaid == null,
            onSelected: (_) => setState(() => _prepaid = null),
          ),
        ],
      ),
      const SizedBox(height: AppSpace.s4),
      DsField(label: l10n.ttNote, controller: _note, hintText: l10n.ttNoteHint),
      const SizedBox(height: AppSpace.s5),
      if (mayStart)
        DsButton.primary(
          label: l10n.ttStart,
          icon: Icons.play_circle_outline,
          onPressed: _busy ? null : () => _start(),
        )
      else
        Text(
          l10n.ttNoRight,
          style: AppStyle.b2Regular.copyWith(color: AppColors.textTertiary),
        ),
      if (_error != null && _error!.contains('брон')) ...[
        const SizedBox(height: AppSpace.s3),
        DsButton(
          label: l10n.ttSeatAnyway,
          onPressed: _busy ? null : () => _start(override: true),
        ),
      ],
      // Счёт прошлой игры не закрыт. Обычно это значит, что за столом та же
      // компания и стоп нажали рано; реже — что кассир забыл взять деньги.
      // Поэтому две дороги, и обе названы словами: к счёту — или на него.
      if (_error != null && _error!.contains('не оплачен')) ...[
        const SizedBox(height: AppSpace.s3),
        if (widget.onOpenOrders != null)
          DsButton.primary(
            label: l10n.ttGoToBill,
            icon: Icons.receipt_long_outlined,
            onPressed: _busy
                ? null
                : () {
                    Navigator.of(context).pop(_changed);
                    widget.onOpenOrders!();
                  },
          ),
        const SizedBox(height: AppSpace.s2),
        DsButton(
          label: l10n.ttJoinOpenBill,
          onPressed: _busy ? null : () => _start(joinBill: true),
        ),
      ],
    ];
  }
}

/// Короткое «точно?» перед тем, что меняет деньги.
///
/// Своего DsConfirm в системе нет, а диалог тут нужен ровно дважды: закрыть
/// сеанс и убрать правило цены.
Future<bool?> confirmTableAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) {
  final l10n = l10nOf(context);
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.white,
      title: Text(title, style: AppStyle.h4Semibold),
      content: SizedBox(
        width: 360,
        child: Text(
          message,
          style: AppStyle.b2Regular.copyWith(color: AppColors.textSecondary),
        ),
      ),
      actions: [
        DsButton(
          label: l10n.cancel,
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        DsButton.primary(
          label: confirmLabel,
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
      ],
    ),
  );
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
      ),
      Text(
        value,
        style: AppStyle.h3Semibold.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

/// Куда переносим игру.
class _MoveSheet extends StatelessWidget {
  const _MoveSheet({required this.tables});

  final List<TableTimeTile> tables;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return DsDrawerSheet(
      title: l10n.ttMoveTo,
      subtitle: l10n.ttMoveHint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final table in tables)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s2),
              child: DsButton(
                label: '${table.hallName} · ${table.tableName}',
                onPressed: () => Navigator.of(context).pop(table),
              ),
            ),
        ],
      ),
    );
  }
}

/// Тарифы: цена часа по залам, столам, дням и времени суток.
class TableTariffsSheet extends StatefulWidget {
  const TableTariffsSheet({super.key, required this.api, this.inDrawer = true});

  final TableTimeApiService api;

  /// Правила цены живут в настройках кафе — страницей, а не панелью: это не
  /// действие над столом, а то, почём кафе продаёт час. Панелью они
  /// открывались со своей вкладки, и панель осталась — ею же правила
  /// заводят из тех мест, где выясняется, что их нет.
  final bool inDrawer;

  @override
  State<TableTariffsSheet> createState() => _TableTariffsSheetState();
}

class _TableTariffsSheetState extends State<TableTariffsSheet> {
  List<TableTariff> _tariffs = const [];

  /// Залы и столы филиала — чтобы правило можно было завести не на весь
  /// филиал, а на VIP или на один стол. Берём из доски: она и так знает
  /// каждый стол с его залом, а отдельной ручки ради списка не нужно.
  List<TableTimeTile> _places = const [];
  bool _loading = true;
  String? _error;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final rows = await widget.api.tariffs();
      final places = await widget.api.board();
      if (!mounted) return;
      setState(() {
        _tariffs = rows;
        _places = places;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _loading = false;
      });
    }
  }

  Future<void> _edit(TableTariff? tariff) async {
    final saved = await showDsDrawer<bool>(
      context: context,
      builder: (_) =>
          _TariffSheet(api: widget.api, tariff: tariff, places: _places),
    );
    if (saved ?? false) {
      _changed = true;
      await _load();
    }
  }

  String _when(TableTariff t) {
    final l10n = l10nOf(context);
    final window = t.allDay
        ? l10n.ttAllDay
        : '${_hhmm(t.fromMinute)}–${_hhmm(t.toMinute)}';
    final days = t.everyDay ? l10n.ttEveryDay : _days(t.daysMask);
    return '$days · $window';
  }

  static String _hhmm(int minutes) {
    final m = minutes % 1440;
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }

  String _days(int mask) {
    final l10n = l10nOf(context);
    final names = [
      l10n.ttMon,
      l10n.ttTue,
      l10n.ttWed,
      l10n.ttThu,
      l10n.ttFri,
      l10n.ttSat,
      l10n.ttSun,
    ];
    return [
      for (var i = 0; i < 7; i++)
        if (mask & (1 << i) != 0) names[i],
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final body = _body(l10n);
    if (!widget.inDrawer) return body;
    return DsDrawerSheet(
      title: l10n.ttTariffs,
      subtitle: l10n.ttTariffsHint,
      onClose: () => Navigator.of(context).pop(_changed),
      child: body,
    );
  }

  Widget _body(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null)
          Text(
            _error!,
            style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
          ),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else ...[
          for (final tariff in _tariffs)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s2),
              child: Material(
                color: AppColors.backgroundSecondary,
                borderRadius: BorderRadius.circular(AppRadius.r12),
                child: InkWell(
                  onTap: () => _edit(tariff),
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(tariff.name, style: AppStyle.b1Medium),
                              Text(
                                _when(tariff),
                                style: AppStyle.paraXs.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (tariff.minMinutes > 0 ||
                                  tariff.roundingMinutes > 1)
                                Text(
                                  [
                                    if (tariff.minMinutes > 0)
                                      l10n.ttMinLabel(tariff.minMinutes),
                                    if (tariff.roundingMinutes > 1)
                                      l10n.ttRoundingLabel(
                                        tariff.roundingMinutes,
                                      ),
                                  ].join(' · '),
                                  style: AppStyle.paraXs.copyWith(
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          l10n.ttPerHour(Money.format(tariff.pricePerHour)),
                          style: AppStyle.labelLg,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpace.s3),
          DsButton.primary(
            label: l10n.ttTariffAdd,
            icon: Icons.add,
            onPressed: () => _edit(null),
          ),
        ],
      ],
    );
  }
}

/// Одно правило цены.
class _TariffSheet extends StatefulWidget {
  const _TariffSheet({required this.api, this.tariff, this.places = const []});

  final TableTimeApiService api;
  final TableTariff? tariff;

  /// Столы филиала с их залами — из них собирается выбор «кому».
  final List<TableTimeTile> places;

  @override
  State<_TariffSheet> createState() => _TariffSheetState();
}

class _TariffSheetState extends State<_TariffSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.tariff?.name ?? '',
  );
  late final TextEditingController _price = TextEditingController(
    text: widget.tariff == null
        ? ''
        : widget.tariff!.pricePerHour.toStringAsFixed(0),
  );
  late final TextEditingController _from = TextEditingController(
    text: _hhmm(widget.tariff?.fromMinute ?? 0),
  );
  late final TextEditingController _to = TextEditingController(
    text: _hhmm(widget.tariff?.toMinute ?? 1440),
  );
  late final TextEditingController _min = TextEditingController(
    text: '${widget.tariff?.minMinutes ?? 0}',
  );
  late final TextEditingController _rounding = TextEditingController(
    text: '${widget.tariff?.roundingMinutes ?? 1}',
  );
  late int _days = widget.tariff?.daysMask ?? 127;
  late String? _hallId = widget.tariff?.hallId;
  late String? _tableId = widget.tariff?.tableId;
  bool _busy = false;
  String? _error;

  static String _hhmm(int minutes) {
    final m = minutes % 1440;
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }

  static int? _minutesOf(String text) {
    final match = RegExp(r'^(\d{1,2}):?(\d{2})$').firstMatch(text.trim());
    if (match == null) return null;
    final h = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    if (h > 24 || m > 59) return null;
    return (h * 60 + m).clamp(0, 1440);
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _from.dispose();
    _to.dispose();
    _min.dispose();
    _rounding.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = l10nOf(context);
    final from = _minutesOf(_from.text);
    final to = _minutesOf(_to.text);
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    if (_name.text.trim().isEmpty ||
        price == null ||
        from == null ||
        to == null) {
      setState(() => _error = l10n.ttTariffBad);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.saveTariff(
        id: widget.tariff?.id,
        name: _name.text.trim(),
        hallId: _hallId,
        tableId: _tableId,
        daysMask: _days,
        fromMinute: from,
        toMinute: to,
        pricePerHour: price,
        minMinutes: int.tryParse(_min.text.trim()) ?? 0,
        roundingMinutes: int.tryParse(_rounding.text.trim()) ?? 1,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _busy = false;
      });
    }
  }

  Future<void> _delete() async {
    final l10n = l10nOf(context);
    final ok = await confirmTableAction(
      context,
      title: l10n.ttTariffDelete,
      message: l10n.ttTariffDeleteHint,
      confirmLabel: l10n.ttDelete,
    );
    if (!(ok ?? false)) return;
    setState(() => _busy = true);
    try {
      await widget.api.deleteTariff(widget.tariff!.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _busy = false;
      });
    }
  }

  /// «Кому»: весь филиал, зал или один стол. Правило стола важнее правила
  /// зала, зала — важнее филиала, и выбор здесь ровно об этом.
  List<Widget> _scope(AppLocalizations l10n) {
    final halls = <String, String>{};
    for (final place in widget.places) {
      if (place.hallId != null) halls[place.hallId!] = place.hallName;
    }
    if (halls.isEmpty) return const [];

    return [
      Text(l10n.ttScope, style: AppStyle.labelSm),
      const SizedBox(height: AppSpace.s2),
      Wrap(
        spacing: AppSpace.s2,
        runSpacing: AppSpace.s2,
        children: [
          ChoiceChip(
            label: Text(l10n.ttScopeBranch),
            selected: _hallId == null && _tableId == null,
            onSelected: (_) => setState(() {
              _hallId = null;
              _tableId = null;
            }),
          ),
          for (final hall in halls.entries)
            ChoiceChip(
              label: Text(hall.value),
              selected: _hallId == hall.key && _tableId == null,
              onSelected: (_) => setState(() {
                _hallId = hall.key;
                _tableId = null;
              }),
            ),
          for (final place in widget.places)
            ChoiceChip(
              label: Text('${l10n.ttScopeTable} ${place.tableName}'),
              selected: _tableId == place.tableId,
              onSelected: (_) => setState(() {
                _tableId = place.tableId;
                _hallId = place.hallId;
              }),
            ),
        ],
      ),
      const SizedBox(height: AppSpace.s4),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final names = [
      l10n.ttMon,
      l10n.ttTue,
      l10n.ttWed,
      l10n.ttThu,
      l10n.ttFri,
      l10n.ttSat,
      l10n.ttSun,
    ];
    return DsDrawerSheet(
      title: widget.tariff == null ? l10n.ttTariffAdd : widget.tariff!.name,
      subtitle: l10n.ttTariffHint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            Text(
              _error!,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
            ),
            const SizedBox(height: AppSpace.s3),
          ],
          DsField(
            label: l10n.ttTariffName,
            controller: _name,
            hintText: l10n.ttTariffNameHint,
          ),
          const SizedBox(height: AppSpace.s4),
          // Кому это правило. В бильярдной час в VIP и час в общем зале
          // стоят разного, а правило на весь филиал накрывает оба: без
          // этого выбора цену по залам из кассы было не завести вовсе.
          ..._scope(l10n),
          DsField(
            label: l10n.ttPrice,
            controller: _price,
            keyboardType: TextInputType.number,
            hintText: '60',
          ),
          const SizedBox(height: AppSpace.s4),
          Row(
            children: [
              Expanded(
                child: DsField(
                  label: l10n.ttFrom,
                  controller: _from,
                  hintText: '18:00',
                ),
              ),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: DsField(
                  label: l10n.ttTo,
                  controller: _to,
                  hintText: '24:00',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          Text(l10n.ttDays, style: AppStyle.labelSm),
          const SizedBox(height: AppSpace.s2),
          Wrap(
            spacing: AppSpace.s2,
            runSpacing: AppSpace.s2,
            children: [
              for (var i = 0; i < 7; i++)
                FilterChip(
                  label: Text(names[i]),
                  selected: _days & (1 << i) != 0,
                  onSelected: (on) => setState(() {
                    final bit = 1 << i;
                    final next = on ? _days | bit : _days & ~bit;
                    // Правило без дней не действует никогда: последний день
                    // снять нельзя.
                    if (next != 0) _days = next;
                  }),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          Row(
            children: [
              Expanded(
                child: DsField(
                  label: l10n.ttMin,
                  controller: _min,
                  keyboardType: TextInputType.number,
                  hintText: '30',
                ),
              ),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: DsField(
                  label: l10n.ttRounding,
                  controller: _rounding,
                  keyboardType: TextInputType.number,
                  hintText: '15',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s5),
          DsButton.primary(label: l10n.ttSave, onPressed: _busy ? null : _save),
          if (widget.tariff != null) ...[
            const SizedBox(height: AppSpace.s2),
            DsButton(label: l10n.ttDelete, onPressed: _busy ? null : _delete),
          ],
        ],
      ),
    );
  }
}

/// Открыть панель игры для стола плана зала.
///
/// План зала знает про стол то, что нужно карточке: идёт ли игра и почём
/// час. Панели нужно больше — сколько натикало с паузами, какой счёт, какие
/// столы свободны для переноса, — и всё это уже умеет считать `board()`. Поэтому
/// панель открывается по свежему ответу бокса, а не по пересказу карточки:
/// пересказ разошёлся бы с правдой ровно в тот момент, когда кассир нажимает
/// «Стоп».
///
/// Возвращает true, если что-то изменилось и зал надо перечитать.
Future<bool?> showTableGameDrawer(
  BuildContext context, {
  required String tableId,
  TableTimeApiService? api,
  VoidCallback? onOpenOrders,
}) async {
  final service = api ?? TableTimeApiService.instance;
  final l10n = l10nOf(context);
  List<TableTimeTile> tiles;
  final DateTime loadedAt;
  try {
    tiles = await service.board();
    loadedAt = DateTime.now();
  } catch (error) {
    if (!context.mounted) return null;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(apiErrorMessage(error))));
    return null;
  }
  if (!context.mounted) return null;
  final tile = tiles.where((t) => t.tableId == tableId).firstOrNull;
  if (tile == null) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.ttNoTariffHere)));
    return null;
  }
  return showDsDrawer<bool>(
    context: context,
    builder: (_) => TableTimeSheet(
      loadedAt: loadedAt,
      tile: tile,
      tiles: tiles,
      api: service,
      onOpenOrders: onOpenOrders,
    ),
  );
}

/// Выбрать, куда перенести игру. Список столов даёт тот, кто зовёт: он знает,
/// какие из них свободны прямо сейчас.
Future<TableTimeTile?> showMoveTargetDrawer(
  BuildContext context,
  List<TableTimeTile> free,
) => showDsDrawer<TableTimeTile>(
  context: context,
  builder: (_) => _MoveSheet(tables: free),
);

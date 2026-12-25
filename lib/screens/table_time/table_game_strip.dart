import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/pos_order.dart';
import '../../models/table_time.dart';
import '../../providers/providers.dart';
import '../../models/app_permissions.dart';
import '../../services/orders_api_service.dart';
import '../../services/table_time_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/order_number.dart';
import '../../utils/style.dart';
import '../../utils/table_time_format.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/orders_glass_dialog.dart';
import 'table_time_billing.dart';
import 'table_time_sheets.dart' show confirmTableAction, showMoveTargetDrawer;

/// Игра — в счёте стола, а не рядом с ним.
///
/// Старт открывает счёт стола, стоп кладёт в него строку «Время»: игра и
/// счёт с первой секунды одно и то же. Пока кнопки жили в своей панели, у
/// одного визита было два окна, и кассир закрывал игру в одном, а деньги
/// считал в другом. Полоса стоит в шапке счёта: часы, кнопки и дорога в
/// историю стола — там же, где кассир закрывает вечер.
class TableGameStrip extends StatefulWidget {
  const TableGameStrip({
    super.key,
    required this.tableId,
    this.api,
    this.orders,
    this.refreshKey,
    this.onChanged,
  });

  final String tableId;
  final TableTimeApiService? api;
  final OrdersApiService? orders;

  /// Сменился — перечитать: игру тронули из карточки счёта.
  final Object? refreshKey;

  /// Что-то изменилось: счёт и план зала надо перечитать.
  final VoidCallback? onChanged;

  @override
  State<TableGameStrip> createState() => _TableGameStripState();
}

class _TableGameStripState extends State<TableGameStrip> {
  TableTimeApiService get _api => widget.api ?? TableTimeApiService.instance;

  final TextEditingController _guests = TextEditingController();
  final TextEditingController _note = TextEditingController();

  /// Сколько игра идёт до того, как нажали «Старт»: кассир дошёл до кассы
  /// не сразу, а платит компания за всё время.
  final TextEditingController _elapsed = TextEditingController();

  /// Сколько гость оплатил вперёд. Пусто — без предела.
  int? _prepaid;

  List<TableTimeTile> _tiles = const [];
  TableTimeTile? _tile;
  DateTime _since = DateTime.now();
  bool _loading = true;
  bool _busy = false;
  String? _error;

  /// Бокс не начал игру: за прошлую на этом столе ещё не заплатили.
  bool _unpaid = false;

  /// Открытые счета этого стола.
  List<PosOrder> _bills = const [];

  /// Куда кассир уже решил записать время: отказ из-за брони не повод
  /// спрашивать второй раз.
  ({String? orderId, bool newBill, bool override}) _target = _plain;
  static const _plain = (orderId: null, newBill: false, override: false);
  Timer? _tick;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(TableGameStrip old) {
    super.didUpdateWidget(old);
    if (old.tableId != widget.tableId || old.refreshKey != widget.refreshKey) {
      _load();
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _guests.dispose();
    _note.dispose();
    _elapsed.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final tableId = widget.tableId;
    setState(() => _loading = true);
    try {
      final tiles = await _api.board();
      if (!mounted || tableId != widget.tableId) return;
      setState(() {
        _tiles = tiles;
        _tile = tiles.where((t) => t.tableId == widget.tableId).firstOrNull;
        _since = DateTime.now();
        _loading = false;
        _error = null;
        _unpaid = false;
      });
      _retick();
      if (_tile?.playing ?? false) await _loadBills(tableId);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = tableTimeError(l10nOfRead(context), error);
      });
    }
  }

  /// Есть ли куда перенести время: без второго счёта и кнопки нет.
  Future<void> _loadBills(String tableId) async {
    try {
      final bills = await openTableBills(tableId, orders: widget.orders);
      if (!mounted || tableId != widget.tableId) return;
      setState(() => _bills = bills);
    } catch (_) {
      // Часы и «Стоп» важнее: не узнали счетов — кнопки просто нет.
    }
  }

  List<PosOrder> _otherBills(TableTimeTile tile) => [
    for (final bill in _bills)
      if (bill.id != tile.orderId) bill,
  ];

  /// Секунды идут, только когда идёт игра: на паузе и на пустом столе часам
  /// двигать нечего, а перерисовка раз в секунду всю смену — не бесплатно.
  void _retick() {
    _tick?.cancel();
    if (_tile?.session?.running ?? false) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        // Раз в минуту — снова у бокса: минималку и смену тарифа знает он.
        if (++_seconds % 60 == 0) {
          _load();
        } else {
          setState(() {});
        }
      });
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _unpaid = false;
    });
    try {
      await action();
      widget.onChanged?.call();
      if (!mounted) return;
      setState(() => _busy = false);
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tableTimeError(l10nOfRead(context), error);
        _unpaid = _error!.contains('оплачен') && !(_tile?.playing ?? false);
      });
    }
  }

  Future<void> _stop(String id) async {
    final l10n = l10nOfRead(context);
    final ok = await confirmTableAction(
      context,
      title: l10n.ttStopTitle(_tile?.tableName ?? ''),
      message: l10n.ttStopQuestion,
      confirmLabel: l10n.ttStop,
    );
    if (!(ok ?? false)) return;
    final number = _tile?.orderNumber;
    await _run(() => _api.stop(id).then((_) {}));
    if (!mounted || _error != null || number == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10nOfRead(context).ttGameClosed(publicOrderNumber(number)),
        ),
      ),
    );
  }

  Future<void> _move(String id) async {
    final free = _tiles
        .where((t) => t.tableId != widget.tableId && !t.playing && t.sellsTime)
        .toList();
    if (free.isEmpty) {
      setState(() => _error = l10nOfRead(context).ttNoFreeTable);
      return;
    }
    final target = await showMoveTargetDrawer(context, free);
    if (target == null) return;
    await _run(() => _api.move(id, target.tableId).then((_) {}));
  }

  /// Один счёт или ни одного — спрашивать не о чем: бокс сам кладёт время в
  /// счёт стола или открывает новый. Счетов два, или единственный уже
  /// «Попросили счёт» — играть могут и другие гости, и кассир говорит кто.
  Future<void> _start() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _unpaid = false;
    });
    final List<PosOrder> bills;
    try {
      bills = await openTableBills(widget.tableId, orders: widget.orders);
    } catch (error) {
      // Счетов не знаем — не начинаем: время ушло бы не тому.
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tableTimeError(l10nOfRead(context), error);
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _bills = bills;
    });
    if (bills.length < 2 && !bills.any((b) => b.billRequested)) {
      return _startOn(_plain);
    }
    final picked = await showWhoPlays(context, bills: bills);
    if (picked == null || !mounted) return;
    await _startOn((
      orderId: picked.orderId,
      newBill: picked.orderId == null,
      override: false,
    ));
  }

  /// Двенадцать часов — потолок бокса: лишний ноль подарил бы столу сутки
  /// игры, и кассир увидел бы это уже на оплате.
  static const int _elapsedLimit = 12 * 60;

  /// Пустое поле и ноль значат одно: игра начинается с этой минуты.
  int? get _elapsedMinutes {
    final typed = int.tryParse(_elapsed.text.trim());
    return typed != null && typed > 0 ? typed : null;
  }

  /// Гости, оплаченное вперёд и заметка — здесь же, в плашке: это то, что
  /// кассир заполняет, пока компания расставляет шары, и ради трёх полей
  /// открывать окно поверх счёта незачем.
  Future<void> _startOn(
    ({String? orderId, bool newBill, bool override}) target,
  ) async {
    // Тот же потолок, что у бокса. Проверяем здесь, чтобы кассир прочитал
    // «не больше 12 часов», а не ответ валидации на английском.
    final typed = int.tryParse(_elapsed.text.trim());
    if (typed != null && typed > _elapsedLimit) {
      setState(() => _error = l10nOfRead(context).ttElapsedTooMuch);
      return;
    }
    _target = target;
    return _run(
      () => _api
          .start(
            tableId: widget.tableId,
            orderId: target.orderId,
            newBill: target.newBill,
            prepaidMinutes: _prepaid,
            startedMinutesAgo: _elapsedMinutes,
            guestsCount: int.tryParse(_guests.text.trim()),
            overrideBookingHold: target.override,
            note: _note.text,
          )
          .then((_) {
            if (mounted) {
              _guests.clear();
              _note.clear();
              _elapsed.clear();
              setState(() => _prepaid = null);
            }
          }),
    );
  }

  Future<void> _toOtherBill(TableTimeTile tile) async {
    final bill = await showMoveBill(
      context,
      bills: _otherBills(tile),
      // Своему счёту отделяться не от чего: отдельный нужен только игре,
      // которую ещё 1.6.38 записала на чужой стол.
      offerSeparate: tile.billElsewhere,
    );
    if (bill == null || !mounted) return;
    await _run(() => _api.moveToBill(tile.session!.id, bill.orderId));
  }

  void _changed() {
    widget.onChanged?.call();
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final tile = _tile;
    if (_loading && tile == null) return const SizedBox.shrink();
    // Стол без тарифа часами не продаётся — полосе здесь нечего делать.
    if (tile == null || (!tile.sellsTime && tile.session == null)) {
      return const SizedBox.shrink();
    }

    final user = context.watch<AuthProvider>().user;
    final mayStart = user?.canSellTableTime ?? false;
    final mayFix = user?.canFixTableTime ?? false;
    final session = tile.session;
    final playing = session != null && !session.closed;

    // Поля вокруг даёт экран стола: полоса стоит в его колонке вровень со
    // списком счетов. Как панель игры на макете GlassTableTime: часы —
    // бирюзовым блоком, под ними действия таблетками, «Стоп» красной
    // подписью.
    return GlassSurface(
      level: GlassLevel.strong,
      radius: AppRadius.tile,
      padding: const EdgeInsets.all(AppSpace.g5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (playing) ...[
            _clock(l10n, tile, session),
            const SizedBox(height: AppSpace.g4),
            Wrap(
              spacing: AppSpace.g3,
              runSpacing: AppSpace.g3,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: _playingButtons(l10n, session, mayStart, mayFix),
            ),
          ] else
            ..._idle(l10n, tile, mayStart),
          // Деньги — своей строкой под часами: кто уходит, кто платит и на
          // чей счёт. Часы при этом никто не трогает.
          if (playing && mayStart && tile.orderId != null) ...[
            const SizedBox(height: AppSpace.g3),
            Wrap(
              spacing: AppSpace.g3,
              runSpacing: AppSpace.g3,
              children: [
                _pill(
                  key: const ValueKey('strip-settle-guest'),
                  label: l10n.ttSettleGuest,
                  icon: Icons.person_outline,
                  onPressed: _busy
                      ? null
                      : () => showSettleGuest(
                          context,
                          orderId: tile.orderId!,
                          onDone: _changed,
                        ),
                ),
                _pill(
                  key: const ValueKey('strip-round'),
                  label: l10n.ttRoundOver,
                  icon: Icons.check,
                  onPressed: _busy
                      ? null
                      : () => showRoundDrawer(
                          context,
                          orderId: tile.orderId!,
                          sessionId: session.id,
                          onDone: _changed,
                        ),
                ),
                if (tile.billElsewhere || _otherBills(tile).isNotEmpty)
                  _pill(
                    key: const ValueKey('strip-other-bill'),
                    label: l10n.ttToOtherBill,
                    icon: Icons.receipt_long_outlined,
                    onPressed: _busy ? null : () => _toOtherBill(tile),
                  ),
              ],
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: AppSpace.s2),
            Text(
              _error!,
              style: AppStyle.caption.copyWith(color: AppColors.tintInk),
            ),
          ],
          // Прошлые не заплатили, а новые уже у стола. Отказ — не ответ:
          // игре заводят свой счёт, а старый ждёт своих гостей.
          if (_unpaid && mayStart) ...[
            const SizedBox(height: AppSpace.s2),
            Wrap(
              spacing: AppSpace.g3,
              runSpacing: AppSpace.g3,
              children: [
                _pill(
                  key: const ValueKey('strip-new-company'),
                  label: l10n.ttNewCompany,
                  icon: Icons.add,
                  next: true,
                  onPressed: _busy
                      ? null
                      : () => _startOn((
                          orderId: null,
                          newBill: true,
                          override: _target.override,
                        )),
                ),
                // Доиграли, остановили — и захотели ещё: счёт у них тот же.
                if (_bills.length == 1)
                  _pill(
                    key: const ValueKey('strip-same-guests'),
                    label: l10n.ttSameGuests(_bills.single.publicNumber),
                    icon: Icons.refresh,
                    onPressed: _busy
                        ? null
                        : () => _startOn((
                            orderId: _bills.single.id,
                            newBill: false,
                            override: _target.override,
                          )),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s1),
            Text(
              l10n.ttNewCompanyHint,
              style: AppStyle.caption.copyWith(color: AppColors.ink2),
            ),
          ],
        ],
      ),
    );
  }

  /// Кнопка панели игры: таблетка 48 px. [next] — чёрная подсказка шага,
  /// [danger] — красная подпись.
  Widget _pill({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    bool next = false,
    bool danger = false,
  }) => GlassPill(
    key: key,
    label: label,
    icon: icon,
    tone: danger
        ? GlassPillTone.danger
        : next
        ? GlassPillTone.selected
        : GlassPillTone.glass,
    horizontalPadding: AppSpace.g6,
    blur: false,
    onPressed: onPressed,
  );

  /// В какой счёт стола идёт время. Счёт другого стола открывается отсюда же.
  Widget _bill(AppLocalizations l10n, TableTimeTile tile) {
    if (!tile.billElsewhere) {
      return Text(
        l10n.ttBill(publicOrderNumber(tile.orderNumber!)),
        style: AppStyle.caption.copyWith(color: AppColors.ink2),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    final label = billLabel(l10n, tile.orderNumber!, tile.orderTableName);
    return InkWell(
      key: const ValueKey('strip-open-bill'),
      borderRadius: BorderRadius.circular(AppRadius.chip),
      onTap: () => context.read<OrderProvider>().focusOrder(
        orderId: tile.orderId,
        tableId: tile.orderTableId,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppLayout.touchMin),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                style: AppStyle.label.copyWith(color: AppColors.ink),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            const GlassGlyph(GlassIcons.chevR, size: 16, color: AppColors.ink2),
          ],
        ),
      ),
    );
  }

  /// Стол ждёт гостей: цена часа, гости, оплаченное вперёд, заметка — и
  /// «Старт». Всё то же, что спрашивала панель, только не поверх счёта.
  List<Widget> _idle(
    AppLocalizations l10n,
    TableTimeTile tile,
    bool mayStart,
  ) => [
    Text(
      [
        l10n.ttSellsTime,
        if (tile.pricePerHour != null)
          l10n.ttPerHour(Money.format(tile.pricePerHour!)),
        if (tile.tariffName != null) tile.tariffName!,
      ].join(' · '),
      style: AppStyle.label.copyWith(
        color: AppColors.ink2,
        fontWeight: FontWeight.w600,
      ),
    ),
    const SizedBox(height: AppSpace.g4),
    Wrap(
      spacing: AppSpace.g4,
      runSpacing: AppSpace.g4,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        if (mayStart) ...[
          SizedBox(
            width: 120,
            child: TextField(
              controller: _guests,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: ordersGlassInputText,
              decoration: ordersGlassInput(label: l10n.ttGuests, hint: '4'),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.ttPrepaid,
                style: AppStyle.caption.copyWith(color: AppColors.ink2),
              ),
              const SizedBox(height: AppSpace.g2),
              Wrap(
                spacing: AppSpace.g2,
                runSpacing: AppSpace.g2,
                children: [
                  for (final minutes in const [30, 60, 120])
                    GlassPill(
                      label: l10n.ttMinutesShort(minutes),
                      selected: _prepaid == minutes,
                      horizontalPadding: 14,
                      blur: false,
                      onPressed: () => setState(
                        () => _prepaid = _prepaid == minutes ? null : minutes,
                      ),
                    ),
                  GlassPill(
                    label: l10n.ttNoPrepaid,
                    selected: _prepaid == null,
                    horizontalPadding: 14,
                    blur: false,
                    onPressed: () => setState(() => _prepaid = null),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(
            width: 150,
            child: TextField(
              controller: _elapsed,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: ordersGlassInputText,
              decoration: ordersGlassInput(
                label: l10n.ttElapsed,
                hint: l10n.ttElapsedHint,
              ),
            ),
          ),
          SizedBox(
            width: 260,
            child: TextField(
              controller: _note,
              style: ordersGlassInputText,
              decoration: ordersGlassInput(
                label: l10n.ttNote,
                hint: l10n.ttNoteHint,
              ),
            ),
          ),
          GlassPrimaryButton.compact(
            label: l10n.ttStart,
            icon: Icons.play_arrow,
            radius: AppRadius.pill,
            onPressed: _busy ? null : _start,
          ),
          // Стол держит бронь: кассир видит, чья она, и решает сам.
          if (_error != null && _error!.contains('брон'))
            _pill(
              label: l10n.ttSeatAnyway,
              onPressed: _busy
                  ? null
                  : () => _startOn((
                      orderId: _target.orderId,
                      newBill: _target.newBill,
                      override: true,
                    )),
            ),
        ],
      ],
    ),
  ];

  /// Часы и деньги: обе цифры идут от ответа бокса, а не от открытия экрана.
  /// Бирюзовый блок с макета: часы крупно, рядом сумма за время, справа —
  /// до какого часа оплачено и на какой счёт идёт игра.
  Widget _clock(
    AppLocalizations l10n,
    TableTimeTile tile,
    TableSessionView session,
  ) {
    final live = liveTime(tile, _since);
    final note = [
      if (session.paused) l10n.ttPaused,
      if (session.prepaidEndsAt != null)
        session.prepaidOver
            ? l10n.ttPrepaidOver
            : l10n.ttPrepaidUntil(
                TimeOfDay.fromDateTime(session.prepaidEndsAt!).format(context),
              ),
    ].join(' · ');
    final hasBill = tile.orderId != null && tile.orderNumber != null;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.g6,
        vertical: AppSpace.g4,
      ),
      decoration: BoxDecoration(
        color: AppColors.timeSoft,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Wrap(
        spacing: AppSpace.g6,
        runSpacing: AppSpace.g2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GlassGlyph(
                GlassIcons.clock,
                size: 22,
                color: AppColors.time,
              ),
              const SizedBox(width: AppSpace.g4),
              // Ширина под «1:02:03»: без неё каждая секунда двигала бы
              // соседей, потому что «1» уже остальных цифр.
              SizedBox(
                width: 132,
                child: Text(
                  formatClock(live.seconds),
                  maxLines: 1,
                  softWrap: false,
                  style: AppStyle.total.copyWith(
                    color: AppColors.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          Text(
            Money.format(live.amount),
            maxLines: 1,
            softWrap: false,
            style: AppStyle.sum.copyWith(color: AppColors.ink),
          ),
          if (note.isNotEmpty || hasBill)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (note.isNotEmpty)
                  Text(
                    note,
                    style: AppStyle.label.copyWith(
                      color: session.prepaidOver
                          ? AppColors.tintInk
                          : AppColors.ink,
                    ),
                  ),
                if (hasBill) _bill(l10n, tile),
              ],
            ),
        ],
      ),
    );
  }

  List<Widget> _playingButtons(
    AppLocalizations l10n,
    TableSessionView session,
    bool mayStart,
    bool mayFix,
  ) => [
    if (mayStart) ...[
      // Только у игры, оплаченной вперёд: там «+30» двигает границу, за
      // которой касса предупредит. На безлимитной игре эта кнопка делала
      // обратное обещанному — ставила предел там, где его не было, и
      // «оплаченное время» тут же числилось кончившимся (Расул, 15 дек
      // 2026). Безлимитная игра идёт, пока не нажали стоп.
      if (session.prepaidEndsAt != null)
        for (final minutes in const [30, 60])
          _pill(
            label: '+${l10n.ttMinutesShort(minutes)}',
            onPressed: _busy
                ? null
                : () =>
                      _run(() => _api.extend(session.id, minutes).then((_) {})),
          ),
      _pill(
        label: l10n.ttMove,
        icon: Icons.swap_horiz,
        onPressed: _busy ? null : () => _move(session.id),
      ),
    ],
    if (mayFix)
      session.paused
          ? _pill(
              label: l10n.ttResume,
              icon: Icons.play_arrow,
              onPressed: _busy
                  ? null
                  : () => _run(() => _api.resume(session.id).then((_) {})),
            )
          : _pill(
              label: l10n.ttPause,
              onPressed: _busy
                  ? null
                  : () => _run(() => _api.pause(session.id).then((_) {})),
            ),
    if (mayStart)
      _pill(
        label: l10n.ttStop,
        danger: true,
        icon: Icons.stop,
        onPressed: _busy ? null : () => _stop(session.id),
      ),
  ];
}

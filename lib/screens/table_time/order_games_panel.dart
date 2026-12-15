import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/app_permissions.dart';
import '../../models/table_time.dart';
import '../../providers/providers.dart';
import '../../services/table_time_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/order_number.dart';
import '../../utils/style.dart';
import '../../utils/table_time_format.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'order_game_band.dart';
import 'table_time_billing.dart';
import 'table_time_sheets.dart' show confirmTableAction;

/// Игры счёта — в самом счёте, на каких бы столах их ни играли.
///
/// Спрашивает по счёту, а не по столу: гости едят за третьим столом, а шары
/// катают на первом, и кассиру у третьего видно, сколько натикало, кто уже
/// рассчитался и сколько осталось. Бокс, который счёт об играх ещё не
/// спрашивает, отвечает 404 — тогда стоит прежняя плашка ([sessions]).
class OrderGamesPanel extends StatefulWidget {
  const OrderGamesPanel({
    super.key,
    required this.orderId,
    this.live = true,
    this.sessions = const [],
    this.stripTableId,
    this.refreshKey,
    this.priceOf,
    this.api,
    this.onChanged,
  });

  final String orderId;

  /// Счёт ещё открыт: у закрытого нет кнопок, только что было.
  final bool live;

  /// Прошлые игры стола из его истории: в них отрезки по тарифам.
  final List<TablePastSession> sessions;

  /// Стол, чья полоса игры уже стоит над счетами. Свои кнопки у его игры
  /// там же, и второй раз их показывать незачем.
  final String? stripTableId;

  /// Сменился — перечитать: игру тронули в другом месте экрана.
  final Object? refreshKey;

  /// Цена часа стола: между ответами бокса сумма тикает по ней.
  final double? Function(String tableId)? priceOf;

  final TableTimeApiService? api;
  final VoidCallback? onChanged;

  @override
  State<OrderGamesPanel> createState() => _OrderGamesPanelState();
}

class _OrderGamesPanelState extends State<OrderGamesPanel> {
  TableTimeApiService get _api => widget.api ?? TableTimeApiService.instance;

  OrderGames? _games;
  bool _failed = false;
  bool _busy = false;
  String? _error;
  DateTime _since = DateTime.now();
  Timer? _tick;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(OrderGamesPanel old) {
    super.didUpdateWidget(old);
    if (old.orderId != widget.orderId) {
      _games = null;
      _failed = false;
    }
    if (old.orderId != widget.orderId || old.refreshKey != widget.refreshKey) {
      _load();
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final orderId = widget.orderId;
    try {
      final games = await _api.orderGames(orderId);
      if (!mounted || orderId != widget.orderId) return;
      setState(() {
        _games = games;
        _since = DateTime.now();
        _failed = false;
      });
    } catch (_) {
      // Счёт важнее: не показали игру — не повод прятать деньги.
      if (!mounted || orderId != widget.orderId || _games != null) return;
      setState(() => _failed = true);
    }
    _retick();
  }

  void _retick() {
    _tick?.cancel();
    if (!(_games?.games.any((g) => g.running) ?? false)) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      // Раз в минуту — снова у бокса: он знает про минималку, округление и
      // смену тарифа, а касса лишь дотикивает.
      if (++_seconds % 60 == 0) {
        _load();
      } else {
        setState(() {});
      }
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      setState(() => _busy = false);
      _changed();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tableTimeError(l10nOfRead(context), error);
      });
    }
  }

  void _changed() {
    widget.onChanged?.call();
    if (mounted) _load();
  }

  Future<void> _addGame() async {
    final tile = await showFreeGameTables(context, api: widget.api);
    if (tile == null || !mounted) return;
    await _run(
      () => _api.start(tableId: tile.tableId, orderId: widget.orderId),
    );
  }

  Future<void> _stop(OrderGame game) async {
    final l10n = l10nOfRead(context);
    final ok = await confirmTableAction(
      context,
      title: l10n.ttStopTitle(game.tableName),
      message: l10n.ttStopQuestion,
      confirmLabel: l10n.ttStop,
    );
    if (!(ok ?? false) || !mounted) return;
    await _run(() => _api.stop(game.id));
  }

  Future<void> _toOtherBill(OrderGame game) async {
    final bill = await showBillTargetDrawer(
      context,
      exceptOrderId: widget.orderId,
      offerSeparate: true,
    );
    if (bill == null || !mounted) return;
    await _run(() => _api.moveToBill(game.id, bill.orderId));
  }

  /// Секунды и деньги с учётом того, что натикало после ответа.
  ({int seconds, double amount}) _live(OrderGame game) {
    if (!game.running) return (seconds: game.seconds, amount: game.amount);
    final extra = DateTime.now()
        .difference(_since)
        .inSeconds
        .clamp(0, 24 * 3600);
    final price = widget.priceOf?.call(game.tableId) ?? 0;
    return (
      seconds: game.seconds + extra,
      amount: game.amount + price * extra / 3600,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final games = _games;
    if (games == null) {
      return _failed
          ? OrderGameBand(sessions: widget.sessions)
          : const SizedBox.shrink();
    }

    final maySell =
        widget.live &&
        (context.watch<AuthProvider>().user?.canSellTableTime ?? false);
    if (games.games.isEmpty && games.settled.isEmpty && !maySell) {
      return const SizedBox.shrink();
    }

    // Полоса стола над счетами уже несёт кнопки своей игры.
    final onStrip = games.games.any(
      (g) => !g.closed && g.tableId == widget.stripTableId,
    );
    final ticked = games.games.fold<double>(
      0,
      (sum, g) => sum + _live(g).amount - g.amount,
    );
    final due = games.timeDue + ticked;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s5,
        vertical: AppSpace.s3,
      ),
      color: AppColors.backgroundSecondary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final game in games.games) ...[
            game.closed ? _past(game) : _playing(l10n, game, maySell),
            for (final (i, round) in [
              for (final r in game.rounds)
                if (r.payers.isNotEmpty) r,
            ].indexed)
              Padding(
                padding: const EdgeInsets.only(left: 24, top: AppSpace.s1),
                child: Text(
                  '${l10n.ttRoundN(i + 1)} · ${round.payers.join(', ')} · '
                  '${humanMinutes(l10n, round.minutes)} · '
                  '${Money.format(round.amount)}',
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            const SizedBox(height: AppSpace.s3),
          ],
          if (games.playerNames.isNotEmpty) ...[
            WhoOwes(payers: games.payers),
            const SizedBox(height: AppSpace.s2),
          ],
          for (final guest in games.settled)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s1),
              child: Row(
                children: [
                  Icon(
                    guest.paid ? Icons.check_circle_outline : Icons.schedule,
                    size: 16,
                    color: guest.paid
                        ? AppColors.textSuccess
                        : AppColors.textWarning,
                  ),
                  const SizedBox(width: AppSpace.s2),
                  Expanded(
                    child: Text(
                      [
                        l10n.ttGuestSettled(
                          guest.name,
                          publicOrderNumber(guest.orderNumber),
                          Money.amount(guest.amount),
                        ),
                        if (!guest.paid) l10n.ttGuestNotPaid,
                      ].join(' · '),
                      style: AppStyle.b2Medium,
                    ),
                  ),
                ],
              ),
            ),
          if (games.settled.isNotEmpty) ...[
            GameMoneyRow(label: l10n.ttTimeDue, amount: due, strong: true),
            const SizedBox(height: AppSpace.s2),
          ],
          if (_error != null) ...[
            Text(
              _error!,
              style: AppStyle.paraXs.copyWith(color: AppColors.textError),
            ),
            const SizedBox(height: AppSpace.s2),
          ],
          if (maySell)
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                if (games.games.isNotEmpty && !onStrip && due > 0.004)
                  DsButton(
                    key: const ValueKey('order-settle-guest'),
                    label: l10n.ttSettleGuest,
                    icon: Icons.person_remove_outlined,
                    size: DsButtonSize.sm,
                    onPressed: _busy
                        ? null
                        : () => showSettleGuest(
                            context,
                            orderId: widget.orderId,
                            onDone: _changed,
                          ),
                  ),
                DsButton(
                  key: const ValueKey('order-add-game'),
                  label: l10n.ttAddGame,
                  icon: Icons.add,
                  size: DsButtonSize.sm,
                  onPressed: _busy ? null : _addGame,
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _past(OrderGame game) {
    final known = widget.sessions.where((s) => s.id == game.id).firstOrNull;
    return PastGameRow(
      tableName: game.tableName,
      row:
          known ??
          TablePastSession(
            id: game.id,
            startedAt: game.startedAt,
            endedAt: game.endedAt ?? game.startedAt,
            minutesBilled: game.minutesBilled,
            minutesPlayed: game.minutes,
            amount: game.amount,
          ),
    );
  }

  Widget _playing(AppLocalizations l10n, OrderGame game, bool maySell) {
    final live = _live(game);
    const digits = [FontFeature.tabularFigures()];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              game.running ? Icons.timer_outlined : Icons.pause_circle_outline,
              size: 16,
              color: AppColors.tableBusy,
            ),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: Text(
                [
                  game.tableName,
                  TimeOfDay.fromDateTime(game.startedAt).format(context),
                  game.running ? l10n.ttSessionNow : l10n.ttPaused,
                ].join(' · '),
                style: AppStyle.b2Medium,
              ),
            ),
            Text(
              formatClock(live.seconds),
              style: AppStyle.b1Semibold.copyWith(fontFeatures: digits),
            ),
            const SizedBox(width: AppSpace.s4),
            Text(
              Money.format(live.amount),
              style: AppStyle.b1Semibold.copyWith(fontFeatures: digits),
            ),
          ],
        ),
        if (maySell && game.tableId != widget.stripTableId) ...[
          const SizedBox(height: AppSpace.s2),
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                DsButton(
                  label: l10n.ttStopGame,
                  variant: DsButtonVariant.danger,
                  icon: Icons.stop_circle_outlined,
                  size: DsButtonSize.sm,
                  onPressed: _busy ? null : () => _stop(game),
                ),
                DsButton(
                  label: l10n.ttRoundOver,
                  icon: Icons.flag_outlined,
                  size: DsButtonSize.sm,
                  onPressed: _busy
                      ? null
                      : () => showRoundDrawer(
                          context,
                          orderId: widget.orderId,
                          sessionId: game.id,
                          onDone: _changed,
                        ),
                ),
                DsButton(
                  label: l10n.ttToOtherBill,
                  icon: Icons.receipt_long_outlined,
                  size: DsButtonSize.sm,
                  onPressed: _busy ? null : () => _toOtherBill(game),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

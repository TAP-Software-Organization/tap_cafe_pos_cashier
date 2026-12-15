import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/app_permissions.dart';
import '../../models/pos_order.dart';
import '../../models/table_time.dart';
import '../../providers/providers.dart';
import '../../services/orders_api_service.dart';
import '../../services/table_time_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/order_number.dart';
import '../../utils/style.dart';
import '../../utils/table_time_format.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';

/// Игра и деньги за неё: на чей счёт она идёт, кто за неё платит и кто
/// уходит раньше. Листы одни и те же у бильярдного стола и у карточки счёта.

/// Отказ бокса его же словами; бокс, который ручки или поля ещё не знает, —
/// словами «обновите бокс», а не «Cannot POST …».
String tableTimeError(AppLocalizations l10n, Object error) {
  final message = apiErrorMessage(error);
  final tooOld =
      message.startsWith('Cannot ') ||
      message.contains('should not exist') ||
      (error is DioException &&
          error.response?.statusCode == 404 &&
          error.response?.data is! Map);
  return tooOld ? l10n.ttBoxTooOld : message;
}

/// Бокс не берёт денег по счёту, на котором ещё тикает игра.
bool isStillPlaying(String message) =>
    message.toLowerCase().contains('ещё играет');

/// «Счёт №12 · Стол 3».
String billLabel(AppLocalizations l10n, int number, String? tableName) => [
  l10n.ttBill(publicOrderNumber(number)),
  if (tableName != null && tableName.isNotEmpty) tableName,
].join(' · ');

/// Выбранный счёт. [orderId] null — отдельный счёт самого бильярдного стола.
typedef PickedBill = ({String? orderId});

/// На чей счёт записать игру. Null — передумали.
Future<PickedBill?> showBillTargetDrawer(
  BuildContext context, {
  String? exceptOrderId,
  bool offerSeparate = false,
  OrdersApiService? orders,
}) => showDsDrawer<PickedBill>(
  context: context,
  builder: (_) => BillTargetSheet(
    exceptOrderId: exceptOrderId,
    offerSeparate: offerSeparate,
    orders: orders,
  ),
);

/// Открытые счета зала: номер, стол, сумма.
class BillTargetSheet extends StatefulWidget {
  const BillTargetSheet({
    super.key,
    this.exceptOrderId,
    this.offerSeparate = false,
    this.orders,
  });

  final String? exceptOrderId;
  final bool offerSeparate;
  final OrdersApiService? orders;

  @override
  State<BillTargetSheet> createState() => _BillTargetSheetState();
}

class _BillTargetSheetState extends State<BillTargetSheet> {
  List<PosOrder>? _orders;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final page = await (widget.orders ?? OrdersApiService()).fetchOrders(
        limit: 100,
        status: kOrdersLive,
        orderType: 'DINE_IN',
      );
      if (!mounted) return;
      setState(
        () => _orders = [
          for (final order in page.items)
            if (order.id != widget.exceptOrderId && order.tableId != null)
              order,
        ],
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = tableTimeError(l10nOfRead(context), error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final orders = _orders;
    return DsDrawerSheet(
      title: l10n.ttPickBill,
      subtitle: l10n.ttPickBillHint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.offerSeparate) ...[
            _PickRow(
              key: const ValueKey('bill-target-separate'),
              title: l10n.ttSeparateBill,
              caption: l10n.ttSeparateBillHint,
              onTap: () => Navigator.of(context).pop((orderId: null)),
            ),
            const SizedBox(height: AppSpace.s4),
          ],
          if (_error != null)
            _ErrorBox(_error!)
          else if (orders == null)
            const Center(child: CircularProgressIndicator())
          else if (orders.isEmpty)
            Text(
              l10n.ttNoOpenBills,
              style: AppStyle.b2Regular.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else
            for (final order in orders) ...[
              _PickRow(
                key: ValueKey('bill-target-${order.id}'),
                title: billLabel(l10n, order.orderNumber, order.tableName),
                caption: order.billRequested ? l10n.billAsked : null,
                value: Money.format(order.amountDue),
                onTap: () => Navigator.of(context).pop((orderId: order.id)),
              ),
              const SizedBox(height: AppSpace.s2),
            ],
        ],
      ),
    );
  }
}

/// Свободный бильярдный стол для гостей, которые уже сидят за едой.
Future<TableTimeTile?> showFreeGameTables(
  BuildContext context, {
  TableTimeApiService? api,
}) => showDsDrawer<TableTimeTile>(
  context: context,
  builder: (_) => FreeGameTablesSheet(api: api),
);

class FreeGameTablesSheet extends StatefulWidget {
  const FreeGameTablesSheet({super.key, this.api});

  final TableTimeApiService? api;

  @override
  State<FreeGameTablesSheet> createState() => _FreeGameTablesSheetState();
}

class _FreeGameTablesSheetState extends State<FreeGameTablesSheet> {
  List<TableTimeTile>? _free;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final tiles = await (widget.api ?? TableTimeApiService.instance).board();
      if (!mounted) return;
      setState(
        () => _free = [
          for (final tile in tiles)
            if (tile.sellsTime && !tile.playing) tile,
        ],
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = tableTimeError(l10nOfRead(context), error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final free = _free;
    return DsDrawerSheet(
      title: l10n.ttAddGame,
      subtitle: l10n.ttAddGameHint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null)
            _ErrorBox(_error!)
          else if (free == null)
            const Center(child: CircularProgressIndicator())
          else if (free.isEmpty)
            Text(
              l10n.ttNoFreeTable,
              style: AppStyle.b2Regular.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else
            for (final tile in free) ...[
              _PickRow(
                key: ValueKey('free-game-${tile.tableId}'),
                title: tile.tableName,
                caption: tile.hallName,
                value: tile.pricePerHour == null
                    ? null
                    : l10n.ttPerHour(Money.format(tile.pricePerHour!)),
                onTap: () => Navigator.of(context).pop(tile),
              ),
              const SizedBox(height: AppSpace.s2),
            ],
        ],
      ),
    );
  }
}

/// «Рассчитать гостя»: один уходит, остальные играют. Сразу открывает его
/// счёт — печатать и принимать деньги.
Future<void> showSettleGuest(
  BuildContext context, {
  required String orderId,
  VoidCallback? onDone,
}) async {
  final provider = context.read<OrderProvider>();
  final guest = await showDsDrawer<({String? id, String? tableId})>(
    context: context,
    builder: (_) => SettleGuestSheet(orderId: orderId),
  );
  if (guest == null) return;
  onDone?.call();
  provider.focusOrder(orderId: guest.id, tableId: guest.tableId);
}

class SettleGuestSheet extends StatefulWidget {
  const SettleGuestSheet({
    super.key,
    required this.orderId,
    this.api,
    this.orders,
  });

  final String orderId;
  final TableTimeApiService? api;
  final OrdersApiService? orders;

  @override
  State<SettleGuestSheet> createState() => _SettleGuestSheetState();
}

class _SettleGuestSheetState extends State<SettleGuestSheet> {
  TableTimeApiService get _api => widget.api ?? TableTimeApiService.instance;

  OrderGames? _games;
  List<PosOrderItem> _items = const [];
  SettlePreview? _preview;

  bool _byRounds = false;
  int _parts = 2;
  String? _payer;

  /// Сколько штук каждой строки берёт уходящий. Нет ключа — ноль.
  final Map<String, int> _picked = {};

  bool _busy = false;
  String? _error;
  Timer? _tick;

  /// Ответ на прошлый выбор, пришедший после нового, — чужая сумма.
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _load();
    // Часы идут, пока кассир считает блюда: сумма не должна отстать.
    _tick = Timer.periodic(const Duration(seconds: 20), (_) => _ask());
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// Должники с именем: рассчитать можно только их.
  List<GamePayer> get _owing => [
    for (final payer in _games?.payers ?? const <GamePayer>[])
      if (payer.name != null && payer.due > 0.004) payer,
  ];

  Future<void> _load() async {
    try {
      final games = await _api.orderGames(widget.orderId);
      final order = await (widget.orders ?? OrdersApiService()).fetchOrder(
        widget.orderId,
      );
      if (!mounted) return;
      setState(() {
        _games = games;
        _items = [
          for (final item in order.items)
            if (!item.isCancelled && item.quantity > 0) item,
        ];
        // Партии записывали — значит, и платить договорились по ним.
        _byRounds = _owing.isNotEmpty;
        _payer = _owing.length == 1 ? _owing.first.name : null;
      });
      await _ask();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = tableTimeError(l10nOfRead(context), error));
    }
  }

  Future<void> _ask() async {
    if (_busy || _games == null) return;
    final asked = ++_asked;
    if (_byRounds && _payer == null) {
      setState(() => _preview = null);
      return;
    }
    try {
      final preview = await _api.settlePreview(
        widget.orderId,
        parts: _byRounds ? null : _parts,
        payer: _byRounds ? _payer : null,
      );
      if (!mounted || asked != _asked) return;
      setState(() {
        _preview = preview;
        _error = null;
      });
    } catch (error) {
      if (!mounted || asked != _asked) return;
      setState(() {
        _preview = null;
        _error = tableTimeError(l10nOfRead(context), error);
      });
    }
  }

  void _choose(VoidCallback change) {
    setState(() {
      change();
      _preview = null;
      _error = null;
    });
    _ask();
  }

  List<({String itemId, int quantity})> get _lines => [
    for (final entry in _picked.entries)
      if (entry.value > 0) (itemId: entry.key, quantity: entry.value),
  ];

  double get _food => _items.fold(
    0,
    (sum, item) => sum + item.unitPrice * (_picked[item.id] ?? 0),
  );

  void _step(PosOrderItem item, int delta) {
    final next = ((_picked[item.id] ?? 0) + delta).clamp(0, item.quantity);
    setState(
      () => next == 0 ? _picked.remove(item.id) : _picked[item.id] = next,
    );
  }

  Future<void> _make() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final guest = await _api.settle(
        widget.orderId,
        parts: _byRounds ? null : _parts,
        payer: _byRounds ? _payer : null,
        lines: _lines,
      );
      if (mounted) Navigator.of(context).pop(guest);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tableTimeError(l10nOfRead(context), error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final preview = _preview;
    final ready = preview != null && !_busy;

    return DsDrawerSheet(
      title: l10n.ttSettleGuest,
      subtitle: l10n.ttSettleHint,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            _ErrorBox(_error!),
            const SizedBox(height: AppSpace.s3),
          ],
          if (preview != null) ..._sum(l10n, preview),
          DsButton.primary(
            key: const ValueKey('settle-guest-confirm'),
            label: l10n.ttSettleMake,
            icon: Icons.receipt_long_outlined,
            expand: true,
            busy: _busy,
            onPressed: ready ? _make : null,
          ),
        ],
      ),
      child: _games == null
          ? (_error != null
                ? const SizedBox.shrink()
                : const Center(child: CircularProgressIndicator()))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_owing.isNotEmpty) ...[
                  DsSegment<bool>(
                    items: [
                      DsSegmentItem(value: true, label: l10n.ttSettleByRounds),
                      DsSegmentItem(value: false, label: l10n.ttSettleEqual),
                    ],
                    value: _byRounds,
                    onChanged: (value) => _choose(() => _byRounds = value),
                  ),
                  const SizedBox(height: AppSpace.s4),
                ],
                if (_byRounds) ..._who(l10n) else ..._howMany(l10n),
                if (_items.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s5),
                  Text(l10n.ttSettleDishes, style: AppStyle.labelSm),
                  const SizedBox(height: AppSpace.s2),
                  for (final item in _items) _dish(item),
                ],
              ],
            ),
    );
  }

  /// Итог крупно и с расчётом: гость спрашивает «почему столько», и ответ
  /// должен стоять на экране.
  List<Widget> _sum(AppLocalizations l10n, SettlePreview preview) => [
    if (preview.settledTotal > 0.004)
      Text(
        l10n.ttSettleAlready(
          Money.amount(preview.timeTotal),
          Money.amount(preview.settledTotal),
        ),
        style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
      ),
    Text(
      _byRounds
          ? l10n.ttSettlePayerTime(_payer ?? '', Money.amount(preview.share))
          : l10n.ttSettleTime(
              Money.amount(preview.remaining),
              _parts,
              Money.amount(preview.share),
            ),
      key: const ValueKey('settle-time-formula'),
      style: AppStyle.b1Semibold.copyWith(color: AppColors.textPrimary),
    ),
    if (_food > 0)
      Text(
        l10n.ttSettleFood(Money.amount(_food)),
        style: AppStyle.b1Medium.copyWith(color: AppColors.textSecondary),
      ),
    const SizedBox(height: AppSpace.s1),
    Text(
      Money.format(preview.share + _food),
      key: const ValueKey('settle-total'),
      style: AppStyle.h3Semibold.copyWith(
        color: AppColors.textPrimary,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
    const SizedBox(height: AppSpace.s3),
  ];

  List<Widget> _howMany(AppLocalizations l10n) => [
    Text(l10n.ttSettleParts, style: AppStyle.labelSm),
    const SizedBox(height: AppSpace.s2),
    Wrap(
      spacing: AppSpace.s2,
      runSpacing: AppSpace.s2,
      children: [
        for (var n = 2; n <= 10; n++)
          IntrinsicWidth(
            child: DsChoiceChip(
              key: ValueKey('settle-parts-$n'),
              label: '$n',
              selected: _parts == n,
              onTap: () => _choose(() => _parts = n),
            ),
          ),
      ],
    ),
  ];

  List<Widget> _who(AppLocalizations l10n) => [
    Text(l10n.ttSettleWho, style: AppStyle.labelSm),
    const SizedBox(height: AppSpace.s2),
    Wrap(
      spacing: AppSpace.s2,
      runSpacing: AppSpace.s2,
      children: [
        for (final payer in _owing)
          IntrinsicWidth(
            child: DsChoiceChip(
              key: ValueKey('settle-payer-${payer.name}'),
              label: '${payer.name} · ${Money.amount(payer.due)}',
              selected: _payer == payer.name,
              onTap: () => _choose(() => _payer = payer.name),
            ),
          ),
      ],
    ),
  ];

  Widget _dish(PosOrderItem item) {
    final picked = _picked[item.id] ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s1),
      child: Row(
        children: [
          Expanded(
            child: Text(
              item.nameForLang(LanguageProvider.instance.lang),
              style: AppStyle.b2Medium.copyWith(
                color: picked > 0
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            Money.amount(item.unitPrice),
            style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(width: AppSpace.s2),
          DsIconButton(
            icon: Icons.remove,
            size: 36,
            onPressed: _busy || picked == 0 ? null : () => _step(item, -1),
          ),
          SizedBox(
            width: 48,
            child: Text(
              '$picked/${item.quantity}',
              textAlign: TextAlign.center,
              style: AppStyle.labelSm.copyWith(
                color: picked > 0
                    ? AppColors.textPrimary
                    : AppColors.textTertiary,
              ),
            ),
          ),
          DsIconButton(
            key: ValueKey('settle-plus-${item.id}'),
            icon: Icons.add,
            size: 36,
            onPressed: _busy || picked >= item.quantity
                ? null
                : () => _step(item, 1),
          ),
        ],
      ),
    );
  }
}

/// «Партия закончена — кто платит?» Часы при этом идут дальше.
Future<void> showRoundDrawer(
  BuildContext context, {
  required String orderId,
  required String sessionId,
  VoidCallback? onDone,
}) async {
  await showDsDrawer<void>(
    context: context,
    builder: (_) =>
        RoundSheet(orderId: orderId, sessionId: sessionId, onChanged: onDone),
  );
}

class RoundSheet extends StatefulWidget {
  const RoundSheet({
    super.key,
    required this.orderId,
    required this.sessionId,
    this.api,
    this.onChanged,
  });

  final String orderId;
  final String sessionId;
  final TableTimeApiService? api;
  final VoidCallback? onChanged;

  @override
  State<RoundSheet> createState() => _RoundSheetState();
}

class _RoundSheetState extends State<RoundSheet> {
  /// Больше бокс не берёт.
  static const int _maxPayers = 6;

  TableTimeApiService get _api => widget.api ?? TableTimeApiService.instance;

  final TextEditingController _name = TextEditingController();
  OrderGames? _games;

  /// Введённые здесь имена, которых бокс ещё не видел.
  final List<String> _added = [];
  final Set<String> _chosen = {};
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final games = await _api.orderGames(widget.orderId);
      if (mounted) setState(() => _games = games);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = tableTimeError(l10nOfRead(context), error));
    }
  }

  String get _typed => _name.text.replaceAll(',', ' ').trim();

  /// Недописанное имя тоже считается: набрал и сразу нажал «Записать».
  List<String> get _payers =>
      {..._chosen, if (_typed.isNotEmpty) _typed}.toList();

  void _addTyped() {
    final name = _typed;
    if (name.isEmpty) return;
    setState(() {
      if (!_names.contains(name)) _added.add(name);
      _chosen.add(name);
      _name.clear();
    });
  }

  List<String> get _names => {...?_games?.playerNames, ..._added}.toList();

  Future<void> _run(Future<OrderGames> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final games = await action();
      if (!mounted) return;
      setState(() {
        _games = games;
        _busy = false;
        _chosen.clear();
        _name.clear();
      });
      widget.onChanged?.call();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tableTimeError(l10nOfRead(context), error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final games = _games;
    final payers = _payers;
    final game = games?.games
        .where((g) => g.id == widget.sessionId)
        .firstOrNull;
    final marked = [
      for (final round in game?.rounds ?? const <GameRound>[])
        if (round.payers.isNotEmpty) round,
    ];

    return DsDrawerSheet(
      title: l10n.ttRoundOver,
      subtitle: l10n.ttRoundHint,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            _ErrorBox(_error!),
            const SizedBox(height: AppSpace.s3),
          ],
          DsButton.primary(
            key: const ValueKey('round-save'),
            label: payers.isEmpty
                ? l10n.ttRoundSave
                : l10n.ttRoundSaveFor(payers.join(', ')),
            icon: Icons.check,
            expand: true,
            busy: _busy,
            onPressed: payers.isEmpty || payers.length > _maxPayers || _busy
                ? null
                : () => _run(() => _api.round(widget.sessionId, payers)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_names.isNotEmpty) ...[
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                for (final name in _names)
                  IntrinsicWidth(
                    child: DsChoiceChip(
                      key: ValueKey('round-name-$name'),
                      label: name,
                      selected: _chosen.contains(name),
                      onTap: () => setState(
                        () => _chosen.contains(name)
                            ? _chosen.remove(name)
                            : _chosen.add(name),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: DsField(
                  label: l10n.ttRoundNewName,
                  controller: _name,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(','),
                    LengthLimitingTextInputFormatter(30),
                  ],
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              DsButton(
                label: l10n.ttRoundAddName,
                icon: Icons.add,
                onPressed: _typed.isEmpty ? null : _addTyped,
              ),
            ],
          ),
          if (marked.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s5),
            Text(l10n.ttRounds, style: AppStyle.labelSm),
            const SizedBox(height: AppSpace.s2),
            for (final (i, round) in marked.indexed)
              GameMoneyRow(
                label:
                    '${l10n.ttRoundN(i + 1)} · ${round.payers.join(', ')} · '
                    '${humanMinutes(l10n, round.minutes)}',
                amount: round.amount,
              ),
            const SizedBox(height: AppSpace.s2),
            Align(
              alignment: Alignment.centerLeft,
              child: DsButton(
                key: const ValueKey('round-undo'),
                label: l10n.ttRoundUndo,
                icon: Icons.undo,
                size: DsButtonSize.sm,
                onPressed: _busy
                    ? null
                    : () => _run(() => _api.undoRound(widget.sessionId)),
              ),
            ),
            const SizedBox(height: AppSpace.s5),
            WhoOwes(payers: games!.payers),
          ],
        ],
      ),
    );
  }
}

/// «Кто сколько должен» — по всем играм счёта, за вычетом рассчитанного.
class WhoOwes extends StatelessWidget {
  const WhoOwes({super.key, required this.payers});

  final List<GamePayer> payers;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.ttWhoOwes, style: AppStyle.labelSm),
        const SizedBox(height: AppSpace.s2),
        for (final payer in payers)
          GameMoneyRow(
            label:
                '${payer.name ?? l10n.ttShared} · '
                '${humanMinutes(l10n, payer.minutes)}',
            amount: payer.due,
            strong: true,
          ),
      ],
    );
  }
}

/// Подпись и сумма справа — строка любого списка про время.
class GameMoneyRow extends StatelessWidget {
  const GameMoneyRow({
    super.key,
    required this.label,
    required this.amount,
    this.strong = false,
  });

  final String label;
  final double amount;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.s1),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: strong ? AppStyle.b2Medium : AppStyle.b2Regular,
          ),
        ),
        const SizedBox(width: AppSpace.s2),
        Text(
          Money.format(amount),
          style: strong ? AppStyle.b2Semibold : AppStyle.b2Medium,
        ),
      ],
    ),
  );
}

/// Касса попросила денег по счёту, на котором ещё тикает игра.
///
/// Отказ бокса называет причину, а два выхода из неё стоят тут же: игра
/// кончилась — остановить; уходит один — рассчитать его.
Future<void> showStillPlaying(
  BuildContext context, {
  required String orderId,
  required String message,
  TableTimeApiService? api,
}) => showDialog<void>(
  context: context,
  builder: (_) => _StillPlayingDialog(
    // Лист расчёта открывается уже без этого окна — из экрана под ним.
    host: context,
    orderId: orderId,
    message: message,
    api: api ?? TableTimeApiService.instance,
  ),
);

class _StillPlayingDialog extends StatefulWidget {
  const _StillPlayingDialog({
    required this.host,
    required this.orderId,
    required this.message,
    required this.api,
  });

  final BuildContext host;
  final String orderId;
  final String message;
  final TableTimeApiService api;

  @override
  State<_StillPlayingDialog> createState() => _StillPlayingDialogState();
}

class _StillPlayingDialogState extends State<_StillPlayingDialog> {
  bool _busy = false;
  String? _error;

  Future<void> _stop() async {
    final orders = context.read<OrderProvider>();
    final tables = context.read<TablesControlBloc>();
    final messenger = ScaffoldMessenger.maybeOf(widget.host);
    final done = l10nOfRead(context).ttGameStopped;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final games = await widget.api.orderGames(widget.orderId);
      for (final game in games.games) {
        if (!game.closed) await widget.api.stop(game.id);
      }
      unawaited(orders.refreshOrders());
      tables.add(const TablesControlFetchAll());
      if (mounted) Navigator.of(context).pop();
      messenger?.showSnackBar(SnackBar(content: Text(done)));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tableTimeError(l10nOfRead(context), error);
      });
    }
  }

  void _settle() {
    Navigator.of(context).pop();
    if (widget.host.mounted) {
      showSettleGuest(widget.host, orderId: widget.orderId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final maySell =
        context.watch<AuthProvider>().user?.canSellTableTime ?? false;
    return AlertDialog(
      backgroundColor: AppColors.white,
      title: Text(l10n.ttStillPlaying, style: AppStyle.h4Semibold),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.message,
              style: AppStyle.b2Regular.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpace.s3),
              _ErrorBox(_error!),
            ],
            if (maySell) ...[
              const SizedBox(height: AppSpace.s5),
              DsButton(
                key: const ValueKey('still-playing-stop'),
                label: l10n.ttStopGame,
                variant: DsButtonVariant.danger,
                icon: Icons.stop_circle_outlined,
                expand: true,
                busy: _busy,
                onPressed: _busy ? null : _stop,
              ),
              const SizedBox(height: AppSpace.s2),
              DsButton(
                key: const ValueKey('still-playing-settle'),
                label: l10n.ttSettleGuest,
                icon: Icons.person_remove_outlined,
                expand: true,
                onPressed: _busy ? null : _settle,
              ),
            ],
            const SizedBox(height: AppSpace.s2),
            DsButton(
              label: l10n.close,
              variant: DsButtonVariant.ghost,
              expand: true,
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickRow extends StatelessWidget {
  const _PickRow({
    super.key,
    required this.title,
    required this.onTap,
    this.caption,
    this.value,
  });

  final String title;
  final String? caption;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => DsRow(
    onTap: onTap,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: AppStyle.b1Medium),
            if (caption != null && caption!.isNotEmpty)
              Text(
                caption!,
                style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
              ),
          ],
        ),
      ),
      if (value != null) Text(value!, style: AppStyle.labelMd),
      const SizedBox(width: AppSpace.s2),
      const Icon(Icons.chevron_right, size: 20, color: AppColors.textTertiary),
    ],
  );
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpace.s3),
    decoration: BoxDecoration(
      color: AppColors.backgroundErrorSoft,
      borderRadius: BorderRadius.circular(AppRadius.r10),
    ),
    child: Text(
      text,
      style: AppStyle.paraSm.copyWith(color: AppColors.textError),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../providers/order_provider.dart';
import '../services/orders_api_service.dart';
import '../utils/money.dart';
import '../utils/phone_input_formatter.dart';
import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'delivery_region_field.dart';
import 'ds/ds.dart';
import 'glass_order_window_parts.dart';
import 'menu_cart_sidebar.dart' show orderTypeLabel;

/// Где теперь заказ: какой стол, или без стола — «С собой», «Доставка»,
/// «Персонал».
///
/// Столы — свободные и занятые (8 дек 2026). За занятым заказ встаёт
/// отделённым счётом рядом с тем, что там уже есть: дозаказы официанта идут
/// по-прежнему в тот. Забронированный стол не предлагается — его держат для
/// гостей, которые едут.
///
/// Вернёт тип, в который заказ перевели без стола, — экрану, который этот
/// тип показывает; `null`, если заказ сел за стол или его не трогали.
///
/// Заказ без стола можно ещё влить в другой открытый заказ того же вида
/// (8 дек 2026, бокс 1.1.20): «С собой» в «С собой», доставку в доставку.
Future<OrderType?> showMoveOrderDrawer(
  BuildContext context, {
  required PosOrder order,
  MergeTargetsLoader? loadMergeTargets,
  String? backLabel,
}) {
  return showGlassOrderWindow<OrderType?>(
    context: context,
    backLabel: backLabel,
    builder: (_) =>
        MoveOrderDrawer(order: order, loadMergeTargets: loadMergeTargets),
  );
}

/// Открытые заказы вида [orderType], в которые можно влить заказ.
typedef MergeTargetsLoader = Future<List<PosOrder>> Function(String orderType);

/// Виды без стола, которые вливаются друг в друга.
const _mergeableKinds = {'TAKEAWAY', 'DELIVERY', 'STAFF'};

/// Статусы, в которые бокс вливает: живой и принятый (не «ждёт»).
const _mergeableStatuses = {
  'OPEN',
  'SENT_TO_KITCHEN',
  'COOKING',
  'READY',
  'SERVED',
};

/// Куда этот заказ можно влить: живые того же вида, кроме него самого.
@visibleForTesting
List<PosOrder> mergeTargetsFor(PosOrder order, List<PosOrder> candidates) {
  final kind = order.orderType.toUpperCase();
  if (!_mergeableKinds.contains(kind)) return const [];
  return [
    for (final o in candidates)
      if (o.id != order.id &&
          o.orderType.toUpperCase() == kind &&
          _mergeableStatuses.contains(o.orderStatus.toUpperCase()))
        o,
  ];
}

Future<List<PosOrder>> _loadFromBox(String orderType) async {
  final page = await OrdersApiService().fetchOrders(
    limit: 100,
    status: kOrdersLive,
    orderType: orderType,
  );
  return page.items;
}

/// Что выбрали: стол или вид заказа без стола.
@visibleForTesting
sealed class MoveTarget {
  const MoveTarget();
}

class MoveToTable extends MoveTarget {
  const MoveToTable(this.table);
  final RestaurantTable table;
}

class MoveToKind extends MoveTarget {
  const MoveToKind(this.kind);
  final OrderType kind;
}

/// Влить в другой открытый заказ того же вида.
class MoveIntoOrder extends MoveTarget {
  const MoveIntoOrder(this.order);
  final PosOrder order;
}

/// Куда этот заказ можно перевести.
///
/// Столы — не связанные с другим и не забронированные, кроме своего. Виды
/// без стола — кроме того, которым заказ уже является.
@visibleForTesting
({List<RestaurantTable> tables, List<OrderType> kinds}) moveTargetsFor(
  PosOrder order,
  List<RestaurantTable> tables,
) {
  final own = OrderType.fromString(order.orderType);
  return (
    tables: tables
        .where(
          (t) =>
              !t.isJoinedToAnother &&
              t.floorStatus != TableFloorStatus.reserved &&
              !(own == OrderType.dineIn && t.id == order.tableId),
        )
        .toList(),
    kinds: [
      for (final k in const [
        OrderType.takeaway,
        OrderType.delivery,
        OrderType.staff,
      ])
        if (k != own) k,
    ],
  );
}

class MoveOrderDrawer extends StatefulWidget {
  const MoveOrderDrawer({
    super.key,
    required this.order,
    this.loadMergeTargets,
  });

  final PosOrder order;

  /// Откуда брать заказы, в которые можно влить; по умолчанию — с бокса.
  final MergeTargetsLoader? loadMergeTargets;

  @override
  State<MoveOrderDrawer> createState() => _MoveOrderDrawerState();
}

class _MoveOrderDrawerState extends State<MoveOrderDrawer> {
  MoveTarget? _picked;
  bool _busy = false;
  String? _error;

  /// Район курьерской службы для заказа, ставшего доставкой.
  DeliveryRegion? _region;
  late final TextEditingController _address = TextEditingController(
    text: widget.order.deliveryAddress ?? '',
  );

  /// Зал, столы которого сейчас на виду; null — первый (или зал заказа).
  String? _hallId;

  /// Заказы, в которые можно влить этот; null — ещё не пришли.
  List<PosOrder>? _mergeTargets;

  bool get _mergeable =>
      _mergeableKinds.contains(widget.order.orderType.toUpperCase());

  @override
  void initState() {
    super.initState();
    if (_mergeable) _loadMergeTargets();
  }

  Future<void> _loadMergeTargets() async {
    List<PosOrder> found;
    try {
      found = await (widget.loadMergeTargets ?? _loadFromBox)(
        widget.order.orderType.toUpperCase(),
      );
    } catch (_) {
      // Список не пришёл — пересадка за стол и смена вида работают и без
      // него.
      found = const [];
    }
    if (!mounted) return;
    setState(() => _mergeTargets = mergeTargetsFor(widget.order, found));
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  bool get _needsAddress =>
      _picked is MoveToKind &&
      (_picked as MoveToKind).kind == OrderType.delivery &&
      _address.text.trim().isEmpty;

  Future<void> _move() async {
    final picked = _picked;
    if (_busy || picked == null || _needsAddress) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    final tables = context.read<TablesControlBloc>();
    try {
      final String said;
      OrderType? kind;
      switch (picked) {
        case MoveToTable(:final table):
          await orders.moveOrderToTable(widget.order.id, table.id);
          said = l10n.orderMoved(table.name);
        case MoveToKind(kind: final k):
          await orders.changeOrderType(
            orderId: widget.order.id,
            orderType: k.apiValue,
            deliveryAddress: k == OrderType.delivery ? _address.text : null,
            deliveryRegionId: k == OrderType.delivery ? _region?.id : null,
          );
          kind = k;
          said = l10n.orderMovedToKind(orderTypeLabel(l10n, k));
        case MoveIntoOrder(order: final into):
          await orders.mergeOrder(widget.order.id, into.id);
          // Список того же вида — на экране он и открыт.
          said = l10n.orderMergedInto('${into.publicNumber}');
      }
      if (!mounted) return;
      // The floor has changed under both tables — the one they left is free
      // now — so the grid behind this drawer is re-read, not left to guess.
      tables.add(const TablesControlFetchAll());
      navigator.pop(kind);
      messenger.showSnackBar(SnackBar(content: Text(said)));
    } on MergeNotSupported {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l10n.mergeNeedsNewerBox;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  /// Число из названия стола — в цветной блок плитки. «Стол 11» → «11»,
  /// «VIP 2» → «2»; без числа — первые буквы названия.
  static String _tableNo(String name) {
    final digits = RegExp(r'\d+').allMatches(name).lastOrNull?.group(0);
    if (digits != null) return digits;
    final trimmed = name.trim();
    return trimmed.length <= 3 ? trimmed : trimmed.substring(0, 3);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final g = GlassLayout.of(context);

    return BlocBuilder<TablesControlBloc, TablesControlState>(
      builder: (context, state) {
        final targets = moveTargetsFor(widget.order, state.tables);
        final allowed = {for (final t in targets.tables) t.id};
        final hallName = {for (final h in state.halls) h.id: h.name};
        final picked = _picked;

        // Залы, в которых есть столы; у заказа за столом первым открыт его зал.
        final halls = [
          for (final h in state.halls)
            if (state.tables.any((t) => t.hallId == h.id)) h,
        ];
        final ownHall = state.tables
            .where((t) => t.id == widget.order.tableId)
            .firstOrNull
            ?.hallId;
        final hallId = halls.any((h) => h.id == _hallId)
            ? _hallId
            : (halls.any((h) => h.id == ownHall)
                  ? ownHall
                  : halls.firstOrNull?.id);
        // Стол, чей зал касса не знает (зал не пришёл или удалён), не
        // пропадает: он стоит в первой вкладке. Залов нет вовсе — все столы
        // одной сеткой.
        final firstHall = halls.firstOrNull?.id;
        bool inHall(RestaurantTable t, String? id) =>
            halls.isEmpty ||
            t.hallId == id ||
            (id == firstHall && !halls.any((h) => h.id == t.hallId));
        // На плитках — все столы зала: бронь видна, но не нажимается.
        // Связанный с другим стол и свой собственный не показываются.
        final own = OrderType.fromString(widget.order.orderType);
        final shown = [
          for (final t in state.tables)
            if (inHall(t, hallId) &&
                !t.isJoinedToAnother &&
                !(own == OrderType.dineIn && t.id == widget.order.tableId))
              t,
        ];

        final String where;
        switch (picked) {
          case MoveToTable(:final table):
            where = [
              table.name,
              hallName[table.hallId] ?? '',
              table.floorStatus == TableFloorStatus.occupied
                  ? l10n.moveTableBusy
                  : l10n.orderWinGlassSeats(table.seats),
            ].where((s) => s.isNotEmpty).join(' · ');
          case MoveToKind(:final kind):
            where = orderTypeLabel(l10n, kind);
          case MoveIntoOrder(:final order):
            where = '${l10n.moveIntoOrder} · №${order.publicNumber}';
          case null:
            where = l10n.orderWinGlassMovePick;
        }

        final kinds = Row(
          children: [
            for (final (i, kind) in targets.kinds.indexed) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: GlassWindowTile(
                  label: orderTypeLabel(l10n, kind),
                  icon: switch (kind) {
                    OrderType.takeaway => Icons.shopping_bag_outlined,
                    OrderType.delivery => Icons.local_shipping_outlined,
                    _ => Icons.person_outline,
                  },
                  selected: picked is MoveToKind && picked.kind == kind,
                  onPressed: _busy
                      ? null
                      : () => setState(() => _picked = MoveToKind(kind)),
                ),
              ),
            ],
          ],
        );

        Widget tables(double rowHeight) {
          const columns = 4;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (halls.length > 1) ...[
                GlassTabs<String>(
                  tabs: [
                    for (final h in halls)
                      GlassTab(
                        value: h.id,
                        label: h.name,
                        count:
                            '${state.tables.where((t) => inHall(t, h.id) && t.floorStatus == TableFloorStatus.occupied).length}'
                            ' / ${state.tables.where((t) => inHall(t, h.id)).length}',
                      ),
                  ],
                  value: hallId ?? '',
                  moreLabel: l10n.glassMore,
                  blur: false,
                  onChanged: (id) => setState(() => _hallId = id),
                ),
                const SizedBox(height: 8),
              ],
              // Пусто — по залу, который открыт: в соседнем столы есть, и
              // вкладки остаются на месте.
              if (!shown.any((t) => allowed.contains(t.id)))
                Padding(
                  key: const ValueKey('move-no-tables'),
                  padding: EdgeInsets.only(
                    top: shown.isEmpty ? AppSpace.s3 : 0,
                    bottom: AppSpace.s3,
                  ),
                  child: Text(
                    l10n.noFreeTablesToMove,
                    style: AppStyle.body.copyWith(
                      color: AppColors.ink3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              for (var row = 0; row * columns < shown.length; row++) ...[
                if (row > 0) const SizedBox(height: 8),
                SizedBox(
                  height: rowHeight,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var col = 0; col < columns; col++) ...[
                        if (col > 0) const SizedBox(width: 8),
                        Expanded(
                          child: row * columns + col < shown.length
                              ? _tableTile(
                                  context,
                                  shown[row * columns + col],
                                  enabled: allowed.contains(
                                    shown[row * columns + col].id,
                                  ),
                                  narrow: g.narrow,
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
        }

        return GlassOrderWindow(
          title: glassOrderWindowTitle(l10n, widget.order),
          subtitle: glassOrderWindowSubtitle(l10n, widget.order),
          check: GlassWindowCheck(order: widget.order),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassWindowHead(
                title: l10n.moveOrder,
                subtitle: l10n.moveOrderAnywhereHint,
              ),
              const SizedBox(height: 14),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    // Без адреса и «в другой заказ» пять рядов столов встают
                    // ровно в высоту карточки, как на макете; с ними середина
                    // листается.
                    const fixed = 18 + 8 + 64 + 14 + 18 + 8;
                    final tabs = halls.length > 1 ? 48 + 8 : 0;
                    final free = box.maxHeight - fixed - tabs - 4 * 8;
                    final rowHeight = (free / 5).clamp(52.0, 72.0).toDouble();
                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (targets.kinds.isNotEmpty) ...[
                            GlassWindowLabel(l10n.moveWithoutTable),
                            const SizedBox(height: 8),
                            kinds,
                            const SizedBox(height: 14),
                          ],
                          // Доставке нужен адрес — тот же, что спрашивают
                          // при новой доставке. Телефон правят потом, в
                          // деталях заказа.
                          if (picked is MoveToKind &&
                              picked.kind == OrderType.delivery) ...[
                            GlassWindowField(
                              controller: _address,
                              enabled: !_busy,
                              label: l10n.deliveryAddressLabel,
                              icon: Icons.place_outlined,
                              helperText: _needsAddress
                                  ? l10n.moveNeedsAddress
                                  : null,
                              onChanged: (_) => setState(() {}),
                            ),
                            const SizedBox(height: 12),
                          ],
                          // Район — только когда номер гостя у заказа уже
                          // есть: без него служба заказ не берёт. Без номера
                          // район ставят потом, вместе с телефоном.
                          if (picked is MoveToKind &&
                              picked.kind == OrderType.delivery &&
                              isFullTurkmenPhone(widget.order.customerPhone))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: DeliveryRegionField(
                                selected: _region,
                                enabled: !_busy,
                                onChanged: (r) => setState(() => _region = r),
                              ),
                            ),
                          if (_mergeable) ...[
                            GlassWindowLabel(l10n.moveIntoOrder),
                            const SizedBox(height: 2),
                            Text(
                              l10n.moveIntoOrderHint,
                              style: AppStyle.caption.copyWith(
                                color: AppColors.ink3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (_mergeTargets == null)
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: AppSpace.s3,
                                ),
                                child: Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              )
                            else if (_mergeTargets!.isEmpty)
                              Text(
                                l10n.moveIntoOrderNone,
                                style: AppStyle.body.copyWith(
                                  color: AppColors.ink3,
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            else
                              for (
                                var i = 0;
                                i < _mergeTargets!.length;
                                i += 2
                              ) ...[
                                if (i > 0) const SizedBox(height: 8),
                                Row(
                                  children: [
                                    for (var j = i; j < i + 2; j++) ...[
                                      if (j > i) const SizedBox(width: 8),
                                      Expanded(
                                        child: j < _mergeTargets!.length
                                            ? _mergeTile(
                                                _mergeTargets![j],
                                                picked,
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            const SizedBox(height: 14),
                          ],
                          GlassWindowLabel(l10n.orderWinGlassMoveToTable),
                          const SizedBox(height: 8),
                          tables(rowHeight),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                GlassWindowNote(
                  text: _error!,
                  maxLines: 6,
                  onDismissed: () => setState(() => _error = null),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GlassWindowLabel(l10n.orderWinGlassMoveWhere),
                          const SizedBox(height: 2),
                          Text(
                            where,
                            // На узком окне «Стол 11 · Основной · 4 места»
                            // в одну строку не входит.
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppStyle.sum.copyWith(
                              color: picked == null
                                  ? AppColors.ink3
                                  : AppColors.ink,
                              height: 24 / 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: GlassPrimaryButton(
                      label: l10n.moveAction,
                      icon: Icons.swap_horiz,
                      busy: _busy,
                      onPressed: picked == null || _needsAddress ? null : _move,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _mergeTile(PosOrder into, MoveTarget? picked) {
    final on = picked is MoveIntoOrder && picked.order.id == into.id;
    final sub = [
      if ((into.customerName ?? '').trim().isNotEmpty)
        into.customerName!.trim(),
      if (into.orderType.toUpperCase() == 'DELIVERY' &&
          (into.deliveryAddress ?? '').trim().isNotEmpty)
        into.deliveryAddress!.trim(),
      Money.format(into.total),
    ].join(' · ');
    return GlassSurface(
      key: ValueKey('merge-into-${into.id}'),
      level: on ? GlassLevel.selected : GlassLevel.strong,
      radius: AppRadius.r14,
      height: 60,
      blur: false,
      onTap: _busy ? null : () => setState(() => _picked = MoveIntoOrder(into)),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '№${into.publicNumber}',
            maxLines: 1,
            style: AppStyle.body.copyWith(
              color: on ? AppColors.onSelected : AppColors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppStyle.caption.copyWith(
              color: on ? AppColors.onSelectedMuted : AppColors.ink3,
              height: 16 / 13,
            ),
          ),
        ],
      ),
    );
  }

  /// Плитка стола: слева цветной блок с номером, справа — что за столом.
  Widget _tableTile(
    BuildContext context,
    RestaurantTable table, {
    required bool enabled,
    required bool narrow,
  }) {
    final l10n = l10nOf(context);
    final picked = _picked;
    final on = picked is MoveToTable && picked.table.id == table.id;
    final status = table.floorStatus;
    final game = table.timer?.running ?? false;
    final (Color bg, Color fg) = switch (status) {
      TableFloorStatus.reserved => (
        AppColors.stateBooked,
        AppColors.stateBookedInk,
      ),
      TableFloorStatus.occupied =>
        game
            ? (AppColors.stateGame, AppColors.stateGameInk)
            : (AppColors.stateBusy, AppColors.stateBusyInk),
      TableFloorStatus.free => (AppColors.stateFree, AppColors.stateFreeInk),
    };
    final note = switch (status) {
      TableFloorStatus.reserved => l10n.orderWinGlassBooked,
      TableFloorStatus.occupied => l10n.moveTableBusy,
      TableFloorStatus.free => l10n.orderWinGlassSeats(table.seats),
    };

    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Semantics(
        button: true,
        enabled: enabled,
        selected: on ? true : null,
        child: GlassSurface(
          key: ValueKey('move-table-${table.id}'),
          level: on ? GlassLevel.selected : GlassLevel.strong,
          radius: AppRadius.inner,
          blur: false,
          clip: true,
          onTap: !enabled || _busy
              ? null
              : () => setState(() => _picked = MoveToTable(table)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: narrow ? 40 : 52,
                color: on ? const Color(0x29FFFFFF) : bg,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _tableNo(table.name),
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: AppStyle.fontFamily,
                      fontSize: 24,
                      height: 26 / 24,
                      fontWeight: FontWeight.w900,
                      color: on ? AppColors.onSelected : fg,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: narrow ? 6 : 10,
                    right: narrow ? 2 : 10,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      note,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.caption.copyWith(
                        height: 15 / 13,
                        fontWeight: on ? FontWeight.w800 : FontWeight.w700,
                        color: on
                            ? AppColors.onSelected
                            : (status == TableFloorStatus.free
                                  ? AppColors.ink
                                  : AppColors.ink2),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'delivery_region_field.dart';
import 'ds/ds.dart';
import 'glass_order_parts.dart';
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
}) {
  return showDsDrawer<OrderType?>(
    context: context,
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

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return BlocBuilder<TablesControlBloc, TablesControlState>(
      builder: (context, state) {
        final targets = moveTargetsFor(widget.order, state.tables);
        final hallName = {for (final h in state.halls) h.id: h.name};
        final picked = _picked;

        Widget option({
          Key? key,
          required bool selected,
          required String title,
          String? subtitle,
          required MoveTarget target,
        }) => GlassChoiceRow(
          key: key,
          selected: selected,
          title: title,
          subtitle: subtitle,
          onTap: _busy ? null : () => setState(() => _picked = target),
        );

        return DsDrawerSheet(
          title: l10n.moveOrder,
          subtitle: '#${widget.order.publicNumber}',
          onClose: () => Navigator.of(context).pop(),
          footer: Row(
            children: [
              GlassPill(
                label: l10n.cancel,
                height: AppLayout.buttonPrimary,
                tone: GlassPillTone.strong,
                blur: false,
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: AppSpace.g4),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.moveOrderAnywhereHint,
                style: AppStyle.caption.copyWith(color: AppColors.ink2),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpace.s3),
                DsAlertBanner(
                  tone: DsTone.error,
                  title: _error!,
                  onDismissed: () => setState(() => _error = null),
                ),
              ],
              const SizedBox(height: AppSpace.s3),
              Text(
                l10n.moveWithoutTable,
                style: AppStyle.labelSm.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpace.g3),
              // «С собой», «Доставка», «Персонал» — в ряд, как на макете.
              if (targets.kinds.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.g3),
                  child: Row(
                    children: [
                      for (final (i, kind) in targets.kinds.indexed) ...[
                        if (i > 0) const SizedBox(width: AppSpace.g3),
                        Expanded(
                          child: GlassPill(
                            label: orderTypeLabel(l10n, kind),
                            height: AppLayout.buttonPrimary,
                            horizontalPadding: 6,
                            expand: true,
                            blur: false,
                            tone: GlassPillTone.strong,
                            selected:
                                picked is MoveToKind && picked.kind == kind,
                            onPressed: _busy
                                ? null
                                : () => setState(
                                    () => _picked = MoveToKind(kind),
                                  ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              // Доставке нужен адрес — тот же, что спрашивают при новой
              // доставке. Телефон правят потом, в деталях заказа.
              if (picked is MoveToKind && picked.kind == OrderType.delivery)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s3),
                  child: TextField(
                    controller: _address,
                    enabled: !_busy,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: l10n.deliveryAddressLabel,
                      helperText: _needsAddress ? l10n.moveNeedsAddress : null,
                    ),
                  ),
                ),
              // Район — только когда номер гостя у заказа уже есть: без него
              // служба заказ не берёт. Без номера район ставят потом, вместе
              // с телефоном.
              if (picked is MoveToKind &&
                  picked.kind == OrderType.delivery &&
                  isFullTurkmenPhone(widget.order.customerPhone))
                DeliveryRegionField(
                  selected: _region,
                  enabled: !_busy,
                  onChanged: (r) => setState(() => _region = r),
                ),
              if (_mergeable) ...[
                const SizedBox(height: AppSpace.s3),
                Text(
                  l10n.moveIntoOrder,
                  style: AppStyle.labelSm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  l10n.moveIntoOrderHint,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
                if (_mergeTargets == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpace.s3),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                else if (_mergeTargets!.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
                    child: Text(
                      l10n.moveIntoOrderNone,
                      style: AppStyle.paraSm.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  )
                else
                  for (final into in _mergeTargets!)
                    option(
                      key: ValueKey('merge-into-${into.id}'),
                      selected:
                          picked is MoveIntoOrder && picked.order.id == into.id,
                      title: '№${into.publicNumber}',
                      subtitle: [
                        if ((into.customerName ?? '').trim().isNotEmpty)
                          into.customerName!.trim(),
                        if (into.orderType.toUpperCase() == 'DELIVERY' &&
                            (into.deliveryAddress ?? '').trim().isNotEmpty)
                          into.deliveryAddress!.trim(),
                        Money.format(into.total),
                      ].join(' · '),
                      target: MoveIntoOrder(into),
                    ),
              ],
              const SizedBox(height: AppSpace.s3),
              if (targets.tables.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s5),
                  child: Text(
                    l10n.noFreeTablesToMove,
                    style: AppStyle.paraSm.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                )
              else
                for (final table in targets.tables)
                  option(
                    selected:
                        picked is MoveToTable && picked.table.id == table.id,
                    title: table.name,
                    subtitle: [
                      hallName[table.hallId] ?? '',
                      table.floorStatus == TableFloorStatus.occupied
                          ? l10n.moveTableBusy
                          : l10n.seatsCount(table.seats),
                    ].where((s) => s.isNotEmpty).join(' · '),
                    target: MoveToTable(table),
                  ),
            ],
          ),
        );
      },
    );
  }
}

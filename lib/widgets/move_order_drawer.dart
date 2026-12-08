import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../providers/order_provider.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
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
Future<OrderType?> showMoveOrderDrawer(
  BuildContext context, {
  required PosOrder order,
}) {
  return showDsDrawer<OrderType?>(
    context: context,
    builder: (_) => MoveOrderDrawer(order: order),
  );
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
  const MoveOrderDrawer({super.key, required this.order});

  final PosOrder order;

  @override
  State<MoveOrderDrawer> createState() => _MoveOrderDrawerState();
}

class _MoveOrderDrawerState extends State<MoveOrderDrawer> {
  MoveTarget? _picked;
  bool _busy = false;
  String? _error;
  late final TextEditingController _address = TextEditingController(
    text: widget.order.deliveryAddress ?? '',
  );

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
    final l10n = l10nOf(context);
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
          );
          kind = k;
          said = l10n.orderMovedToKind(orderTypeLabel(l10n, k));
      }
      if (!mounted) return;
      // The floor has changed under both tables — the one they left is free
      // now — so the grid behind this drawer is re-read, not left to guess.
      tables.add(const TablesControlFetchAll());
      navigator.pop(kind);
      messenger.showSnackBar(SnackBar(content: Text(said)));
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
          required bool selected,
          required String title,
          String? subtitle,
          required MoveTarget target,
        }) => ListTile(
          selected: selected,
          enabled: !_busy,
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? AppColors.accentBrand : AppColors.textTertiary,
          ),
          title: Text(
            title,
            style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
          onTap: () => setState(() => _picked = target),
        );

        return DsDrawerSheet(
          title: l10n.moveOrder,
          subtitle: '#${widget.order.publicNumber}',
          onClose: () => Navigator.of(context).pop(),
          footer: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              DsButton(
                label: l10n.cancel,
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: AppSpace.s2),
              DsButton.primary(
                label: l10n.moveAction,
                busy: _busy,
                onPressed: picked == null || _needsAddress ? null : _move,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.moveOrderAnywhereHint,
                style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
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
              for (final kind in targets.kinds)
                option(
                  selected: picked is MoveToKind && picked.kind == kind,
                  title: orderTypeLabel(l10n, kind),
                  target: MoveToKind(kind),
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

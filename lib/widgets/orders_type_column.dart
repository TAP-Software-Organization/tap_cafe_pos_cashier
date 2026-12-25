import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../blocs/tables_control/tables_control.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../providers/order_provider.dart';
import '../providers/reservation_provider.dart';
import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Что показывает раздел «Заказы»: зал или один из списков без стола.
enum OrdersSection { floor, delivery, takeaway, staff, bookings, all }

/// Вид заказа без стола, которому отвечает раздел, — или null.
String? orderTypeOfSection(OrdersSection section) => switch (section) {
  OrdersSection.delivery => 'DELIVERY',
  OrdersSection.takeaway => 'TAKEAWAY',
  OrdersSection.staff => 'STAFF',
  _ => null,
};

/// Раздел, в котором живёт заказ такого вида.
OrdersSection sectionOfOrderType(String orderType) => switch (orderType) {
  'DELIVERY' => OrdersSection.delivery,
  'STAFF' => OrdersSection.staff,
  _ => OrdersSection.takeaway,
};

/// Занятые и все столы зала: как их рисуют плитки, а не как хранит база —
/// посаженная бронь без счёта тоже занята. Присоединённые столы не считаются:
/// их обслуживают через главный.
({int busy, int total}) floorLoad(TablesControlState state, {String? hallId}) {
  var busy = 0;
  var total = 0;
  for (final table in state.tables) {
    if (table.parentTableId != null) continue;
    if (hallId != null && table.hallId != hallId) continue;
    if (hallId == null && !state.halls.any((h) => h.id == table.hallId)) {
      continue;
    }
    total++;
    if (table.floorStatus == TableFloorStatus.occupied) busy++;
  }
  return (busy: busy, total: total);
}

/// Правая колонка раздела «Заказы»: куда пойти — зал, доставка, «с собой»,
/// персонал, брони, все заказы — и красная «Новый заказ» внизу.
///
/// Выбранный раздел чёрный. Числа под подписью — то, что в работе; красный
/// кружок — то, на что ещё никто не ответил. Счёт приходит с каждым событием
/// зала, колонка сама его не запрашивает.
class OrdersTypeColumn extends StatelessWidget {
  const OrdersTypeColumn({
    super.key,
    required this.selected,
    required this.onSelected,
    this.onNewOrder,
    this.newOrderLabel,
  });

  final OrdersSection selected;
  final ValueChanged<OrdersSection> onSelected;

  /// Null — красной плитки нет: тому, кто заказы только смотрит, начинать
  /// их нечем.
  final VoidCallback? onNewOrder;

  /// «Новый заказ», а в бронях — «Новая бронь».
  final String? newOrderLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final counts = context.watch<OrderProvider>().tableLessCounts;
    final bookings = context.watch<ReservationProvider>().counts;
    final floor = floorLoad(context.watch<TablesControlBloc>().state);

    Widget tile(
      OrdersSection section,
      String label,
      IconData icon, {
      String? count,
      int pending = 0,
    }) {
      return GlassActionTile.wide(
        key: ValueKey('orders-section-${section.name}'),
        label: label,
        icon: icon,
        tone: section == selected
            ? GlassTileTone.selected
            : GlassTileTone.glass,
        count: count,
        alert: pending > 0 ? '$pending' : null,
        onPressed: () => onSelected(section),
      );
    }

    Widget typeTile(OrdersSection section, String label, IconData icon) {
      final count = counts[orderTypeOfSection(section)];
      return tile(
        section,
        label,
        icon,
        // Прочерк, пока счёт ещё едет: лучше, чем число, которое может
        // оказаться неверным.
        count: count == null ? '—' : '${count.active}',
        pending: count?.pending ?? 0,
      );
    }

    // Плитки одной высоты, поэтому системный размер шрифта здесь ограничен
    // так же, как на плитках столов: планшет с крупным текстом переполнил
    // бы каждую.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: SizedBox(
        width: GlassLayout.of(context).actionTileWideWidth,
        child: GlassActionColumn(
          bottom: onNewOrder == null
              ? null
              : GlassActionTile.wide(
                  key: const ValueKey('orders-new-order'),
                  label: newOrderLabel ?? l10n.newOrder,
                  icon: Icons.add,
                  tone: GlassTileTone.primary,
                  onPressed: onNewOrder,
                ),
          children: [
            tile(
              OrdersSection.floor,
              l10n.ordersGlassHall,
              Icons.grid_view_outlined,
              count: '${floor.busy} / ${floor.total}',
            ),
            typeTile(
              OrdersSection.delivery,
              l10n.orderTypeDelivery,
              Icons.local_shipping_outlined,
            ),
            typeTile(
              OrdersSection.takeaway,
              l10n.orderTypeTakeaway,
              Icons.shopping_bag_outlined,
            ),
            typeTile(
              OrdersSection.staff,
              l10n.orderTypeStaff,
              Icons.person_outline,
            ),
            tile(
              OrdersSection.bookings,
              l10n.reservations,
              Icons.event_outlined,
              count: '${bookings.today}',
              pending: bookings.pending,
            ),
            tile(
              OrdersSection.all,
              l10n.allOrders,
              Icons.receipt_long_outlined,
            ),
          ],
        ),
      ),
    );
  }
}

/// Какой заказ без стола начать: «Новый заказ» нажали там, где вид заказа
/// не выбран, — в зале, в бронях, во «Всех заказах».
///
/// Заказ за стол отсюда не начинают: ему нужен стол, а стол выбирают в зале.
/// Возвращает `DELIVERY`, `TAKEAWAY`, `STAFF` или null, если передумали.
Future<String?> showNewOrderTypeChooser(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (context) {
      final l10n = l10nOf(context);
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: GlassSurface(
          level: GlassLevel.solid,
          radius: AppRadius.card,
          padding: const EdgeInsets.all(AppSpace.g7),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.ordersGlassNewOrderTitle,
                  style: AppStyle.title.copyWith(color: AppColors.ink),
                ),
                const SizedBox(height: AppSpace.g2),
                Text(
                  l10n.ordersGlassNewOrderHint,
                  style: AppStyle.label.copyWith(
                    color: AppColors.ink2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpace.g6),
                Row(
                  children: [
                    for (final (type, label, icon) in [
                      (
                        'DELIVERY',
                        l10n.orderTypeDelivery,
                        Icons.local_shipping_outlined,
                      ),
                      (
                        'TAKEAWAY',
                        l10n.orderTypeTakeaway,
                        Icons.shopping_bag_outlined,
                      ),
                      ('STAFF', l10n.orderTypeStaff, Icons.person_outline),
                    ]) ...[
                      if (type != 'DELIVERY')
                        const SizedBox(width: AppSpace.g3),
                      Expanded(
                        child: GlassActionTile(
                          key: ValueKey('new-order-type-$type'),
                          label: label,
                          icon: icon,
                          expand: true,
                          blur: false,
                          onPressed: () => Navigator.of(context).pop(type),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpace.g6),
                Align(
                  alignment: Alignment.centerRight,
                  child: GlassPill(
                    label: l10n.cancel,
                    tone: GlassPillTone.flat,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

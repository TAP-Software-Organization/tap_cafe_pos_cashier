import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../blocs/staff_control/staff_control.dart';
import '../blocs/tables_control/tables_control.dart';
import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../providers/order_provider.dart';
import '../providers/reservation_provider.dart';
import '../services/orders_api_service.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import '../widgets/join_tables_drawer.dart';
import '../widgets/reservations_drawer.dart';

/// Which tables the grid shows.
enum TableFilter { all, busy, free }

/// The floor, as the first level of the Orders tab.
///
/// A cashier works by table, not by a flat list of order numbers — they are
/// asked for "the bill on table 4", never for "order #37". Picking a table
/// opens its orders.
class OrdersTableGrid extends StatefulWidget {
  const OrdersTableGrid({
    super.key,
    required this.onTableSelected,
    required this.onOrderTypeSelected,
    required this.onShowAllOrders,
  });

  /// Delivery and takeaway have no table, so the floor plan is no way to
  /// reach them. Their own cards are.
  final ValueChanged<String> onOrderTypeSelected;

  /// Out of the floor plan entirely, into every order the branch has in one
  /// list. The floor answers "what is on table 4"; it cannot answer "where
  /// is that order" when nobody remembers which table it was on.
  final VoidCallback onShowAllOrders;

  final void Function(RestaurantTable table, RestaurantHall hall)
  onTableSelected;

  @override
  State<OrdersTableGrid> createState() => _OrdersTableGridState();
}

class _OrdersTableGridState extends State<OrdersTableGrid> {
  final TextEditingController _search = TextEditingController();
  TableFilter _filter = TableFilter.all;

  @override
  void initState() {
    super.initState();
    // One small call, for a screen opening before any event has arrived.
    // After that the numbers ride along with the events themselves.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OrderProvider>().loadTableLessCounts();
    });
  }

  /// Reloads the floor and the counts on the table-less cards.
  Future<void> _refresh() async {
    context.read<TablesControlBloc>().add(const TablesControlFetchAll());
    await context.read<OrderProvider>().loadTableLessCounts();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(RestaurantTable table) {
    switch (_filter) {
      case TableFilter.busy:
        if (!table.isBusy) return false;
      case TableFilter.free:
        if (table.isBusy) return false;
      case TableFilter.all:
        break;
    }
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return true;
    return table.name.toLowerCase().contains(query);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    // The server counts these and sends the numbers with every staff event,
    // so the cards follow the floor without this screen asking.
    final counts = context.watch<OrderProvider>().tableLessCounts;
    final bookings = context.watch<ReservationProvider>().counts;

    return BlocBuilder<TablesControlBloc, TablesControlState>(
      builder: (context, state) {
        if (state.isLoading && state.halls.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        // Merged child tables are served through their parent, so they are not
        // somewhere a bill can be opened.
        List<RestaurantTable> tablesOf(RestaurantHall hall) => state
            .tablesForHall(hall.id)
            .where((t) => t.parentTableId == null)
            .toList();

        final allTables = [for (final h in state.halls) ...tablesOf(h)];
        final busy = allTables.where((t) => t.isBusy).length;
        final visible = {
          for (final hall in state.halls)
            hall: tablesOf(hall).where(_matches).toList(),
        }..removeWhere((_, tables) => tables.isEmpty);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Toolbar(
              filter: _filter,
              onFilter: (f) => setState(() => _filter = f),
              search: _search,
              onSearchChanged: (_) => setState(() {}),
              summary: l10n.tablesBusySummary(busy, allTables.length),
              onShowAllOrders: widget.onShowAllOrders,
            ),
            Expanded(
              // Pull to refresh. The floor moves without this screen being
              // told — a table freed at another till, an order taken on a
              // phone — and the counts on the delivery cards are fetched
              // once, so there has to be a way to ask again by hand.
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: visible.isEmpty
                  ? ListView(
                      // Scrollable even when empty, or the gesture has
                      // nothing to pull on.
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 320,
                          child: DsEmptyState(
                            icon: Icons.search_off,
                            title: l10n.noTablesMatch,
                            message: l10n.noTablesMatchHint,
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpace.s5),
                      children: [
                        Row(
                          children: [
                            for (final entry in _kNoTableTypes.entries) ...[
                              if (entry.key != _kNoTableTypes.keys.first)
                                const SizedBox(width: AppSpace.s3),
                              Expanded(
                                child: _NoTableCard(
                                  icon: entry.value,
                                  label: _noTableLabel(context, entry.key),
                                  summary: l10n.deliveryOrdersSummary(
                                    counts[entry.key]?.active ?? 0,
                                  ),
                                  count: counts[entry.key],
                                  onTap: () =>
                                      widget.onOrderTypeSelected(entry.key),
                                ),
                              ),
                            ],
                            const SizedBox(width: AppSpace.s3),
                            // Bookings sit on no table either — until the
                            // floor gives them one.
                            Expanded(
                              child: _NoTableCard(
                                icon: Icons.event_available_outlined,
                                label: l10n.reservations,
                                summary: l10n.reservationsSummary(
                                  bookings.today,
                                ),
                                count: (
                                  active: bookings.today,
                                  pending: bookings.pending,
                                ),
                                onTap: () => showReservationsDrawer(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.s6),
                        for (final entry in visible.entries) ...[
                          _HallHeader(
                            name: entry.key.name,
                            summary: l10n.hallBusySummary(
                              tablesOf(entry.key).where((t) => t.isBusy).length,
                              tablesOf(entry.key).length,
                            ),
                          ),
                          const SizedBox(height: AppSpace.s3),
                          _TableCards(
                            tables: entry.value,
                            onTap: (table) =>
                                widget.onTableSelected(table, entry.key),
                            // Held rather than tapped: a tap opens the bill,
                            // which is what this screen is for a hundred times
                            // an evening. Pushing tables together happens once.
                            onHold: (table) =>
                                showJoinTablesDrawer(context, table: table),
                          ),
                          const SizedBox(height: AppSpace.s6),
                        ],
                      ],
                    ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.filter,
    required this.onFilter,
    required this.search,
    required this.onSearchChanged,
    required this.summary,
    required this.onShowAllOrders,
  });

  final TableFilter filter;
  final ValueChanged<TableFilter> onFilter;
  final TextEditingController search;
  final ValueChanged<String> onSearchChanged;
  final String summary;
  final VoidCallback onShowAllOrders;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s3,
      ),
      decoration: const BoxDecoration(
        color: AppColors.backgroundTertiary,
        border: Border(bottom: BorderSide(color: AppColors.borderDefault)),
      ),
      child: Row(
        children: [
          Flexible(
            child: DsSegment<TableFilter>(
              value: filter,
              onChanged: onFilter,
              items: [
                DsSegmentItem(value: TableFilter.all, label: l10n.all),
                DsSegmentItem(value: TableFilter.busy, label: l10n.filterBusy),
                DsSegmentItem(value: TableFilter.free, label: l10n.filterFree),
              ],
            ),
          ),
          // The count both fills the gap and gives way: Expanded takes what
          // the controls leave, and the ellipsis eats into the words rather
          // than pushing the button off the end of the bar. A Spacer here
          // instead was 32 pixels over on the tablet with the menu open.
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                summary,
                style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          DsSearchField(
            controller: search,
            hintText: l10n.searchTable,
            width: 220,
            onChanged: onSearchChanged,
          ),
          const SizedBox(width: AppSpace.s3),
          // The way off the floor plan. The segment beside it picks which
          // tables to show; this one stops showing tables at all.
          DsButton(
            label: l10n.allOrders,
            icon: Icons.receipt_long_outlined,
            size: DsButtonSize.sm,
            onPressed: onShowAllOrders,
          ),
        ],
      ),
    );
  }
}

class _HallHeader extends StatelessWidget {
  const _HallHeader({required this.name, required this.summary});

  final String name;
  final String summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          name.toUpperCase(),
          style: AppStyle.sub2xs.copyWith(color: AppColors.textTertiary),
        ),
        const SizedBox(width: AppSpace.s2),
        Text(
          summary,
          style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
        ),
        const SizedBox(width: AppSpace.s3),
        const Expanded(
          child: Divider(height: 1, color: AppColors.borderDefault),
        ),
      ],
    );
  }
}

class _TableCards extends StatelessWidget {
  const _TableCards({
    required this.tables,
    required this.onTap,
    required this.onHold,
  });

  final List<RestaurantTable> tables;
  final ValueChanged<RestaurantTable> onTap;
  final ValueChanged<RestaurantTable> onHold;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Cards keep a readable width and the row takes as many as fit,
        // rather than stretching four across a wide floor.
        const min = 200.0;
        const gap = AppSpace.s3;
        final columns = ((constraints.maxWidth + gap) / (min + gap))
            .floor()
            .clamp(1, 8);
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final table in tables)
              SizedBox(
                width: width,
                child: _TableCard(
                  table: table,
                  onTap: () => onTap(table),
                  onHold: () => onHold(table),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The kinds of order that sit on no table, and the icon each is known by.
const Map<String, IconData> _kNoTableTypes = {
  'DELIVERY': Icons.delivery_dining_outlined,
  'TAKEAWAY': Icons.shopping_bag_outlined,
};

String _noTableLabel(BuildContext context, String orderType) {
  final l10n = l10nOf(context);
  return orderType == 'DELIVERY' ? l10n.orderTypeDelivery : l10n.orderTypeTakeaway;
}

/// The way into orders that sit on no table. It keeps the shape of a table
/// card so the eye reads it as one more place an order can live, and the
/// brand edge marks work in progress the same way a busy table does.
class _NoTableCard extends StatelessWidget {
  const _NoTableCard({
    required this.icon,
    required this.label,
    required this.summary,
    required this.count,
    required this.onTap,
  });

  final IconData icon;
  final String label;

  /// What the number under the label means — orders in progress for the two
  /// order kinds, guests expected today for the bookings.
  final String summary;
  final ({int active, int pending})? count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = count?.active ?? 0;
    final pending = count?.pending ?? 0;
    final busy = active > 0;

    return Material(
      color: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.r12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.r12),
            border: Border.all(
              color: busy ? AppColors.accentBrand : AppColors.borderDefault,
              width: busy ? 1.5 : 1,
            ),
            boxShadow: AppShadow.xs,
          ),
          padding: const EdgeInsets.all(AppSpace.s4),
          child: Row(
            children: [
              DsIconTile(icon: icon, tone: busy ? DsTone.brand : DsTone.neutral),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: AppStyle.labelSm.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      // A dash while the count is still on its way — better
                      // than a number that might be wrong.
                      // A dash while the count is still on its way.
                      count == null ? '—' : summary,
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              // Orders nobody has taken yet, beside the arrow: the number a
              // cashier is deciding whether to go in on.
              if (pending > 0) ...[
                DsPill(label: '$pending', tone: DsTone.warning),
                const SizedBox(width: AppSpace.s2),
              ],
              const Icon(
                Icons.chevron_right,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TableCard extends StatelessWidget {
  const _TableCard({
    required this.table,
    required this.onTap,
    required this.onHold,
  });

  final RestaurantTable table;
  final VoidCallback onTap;
  final VoidCallback onHold;

  /// Names of the waiters this table is assigned to, from the staff list the
  /// Staff tab loads. Falls back to a count when that list is not in hand.
  String _waiterLabel(BuildContext context, StaffControlState staff) {
    final l10n = l10nOf(context);
    if (table.assignedWaiterIds.isEmpty) return l10n.noWaiterAssigned;

    final names = [
      for (final id in table.assignedWaiterIds)
        for (final member in staff.staff)
          if (member.id == id) member.displayName,
    ];
    if (names.isEmpty)
      return l10n.assignedWaitersCount(table.assignedWaiterIds.length);
    return names.join(', ');
  }

  /// What a held table says about itself.
  ///
  /// The hour matters more than the word: a host looking at an amber card
  /// needs to know whether the guests are due in ten minutes or already
  /// sitting there. Falls back to the bare word for a table somebody flipped
  /// to reserved by hand, which has no booking behind it.
  static String _bookingLine(AppLocalizations l10n, TableBooking? booking) {
    if (booking == null) return l10n.tableReserved;
    if (booking.seated && booking.guestName.isNotEmpty) {
      return l10n.tableReservedSeated(booking.guestName);
    }
    return l10n.tableReservedAt(DateFormat('HH:mm').format(booking.reservedFor));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final busy = table.isBusy;
    // A booked table used to look exactly like a free one: the card read
    // isBusy and nothing else, so the one fact a host needs before seating
    // anybody was the one it did not show. Amber for booked is the console's
    // own convention — the table picker in the basket has used it all along.
    final booked = table.floorStatus == TableFloorStatus.reserved;
    final edge = busy
        ? AppColors.accentBrand
        : booked
        ? AppColors.borderWarning
        : AppColors.borderDefault;

    return Material(
      color: Colors.transparent,
      // Material 3 tints a surface by its elevation, which quietly pulled the
      // white card toward the page grey — so the fill is set on the box below
      // and the tint switched off here.
      surfaceTintColor: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.r12),
      child: InkWell(
        onTap: onTap,
        onLongPress: onHold,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        child: Ink(
          decoration: BoxDecoration(
            // White for a free table, a soft brand wash for a busy one — a
            // real fill, so the card is a card and not a bare outline on a
            // same-coloured page.
            // White for every card; the orange lives on the edge, not in the
            // body. The brand-wash fill made a busy card glow, which was
            // louder than it needed to be.
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.r12),
            // The brand edge marks a busy table, amber a booked one; a free
            // one keeps the hairline.
            border: Border.all(
              color: edge,
              width: busy || booked ? 1.5 : 1,
            ),
            boxShadow: AppShadow.xs,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: busy || booked
                            ? edge
                            : AppColors.borderStrong,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s2),
                    Expanded(
                      child: Text(
                        // A banquet is drawn once, under the head table's
                        // name, with the tables it swallowed named after it.
                        table.hasJoinedTables
                            ? '${table.name} + '
                                  '${table.joinedTables.map((t) => t.name).join(', ')}'
                            : table.name,
                        style: AppStyle.labelMd.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (table.hasJoinedTables) ...[
                      const DsBadge(label: '⛓', tone: DsTone.brand),
                      const SizedBox(width: AppSpace.s2),
                    ],
                    if (busy)
                      DsPill(
                        label: '${table.openOrdersCount}',
                        tone: DsTone.brand,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.s2),
                BlocBuilder<StaffControlBloc, StaffControlState>(
                  builder: (context, staff) => Row(
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 14,
                        color: AppColors.textTertiary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.seatsCount(table.seats),
                        style: AppStyle.paraXs.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                      const SizedBox(width: AppSpace.s2),
                      Container(
                        width: 1,
                        height: 12,
                        color: AppColors.borderDefault,
                      ),
                      const SizedBox(width: AppSpace.s2),
                      Expanded(
                        child: Text(
                          _waiterLabel(context, staff),
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textTertiary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s2),
                const Divider(height: 1, color: AppColors.borderDefault),
                const SizedBox(height: AppSpace.s2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      busy ? Money.format(table.dueTotal) : '—',
                      style: AppStyle.labelMd.copyWith(
                        color: busy
                            ? AppColors.textPrimary
                            : AppColors.textDisabled,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const Spacer(),
                    // The words give way, never the figure. Three cards to a
                    // row on the tablet with the menu open leaves this line
                    // about thirty pixels short, and what was being clipped
                    // was whichever of the two sat on the right.
                    Flexible(
                      child: Text(
                        // The state line carries the word, as it does for
                        // free and busy. Amber alone is no use to whoever
                        // cannot tell it from grey.
                        busy
                            ? l10n.tapToOpen
                            : booked
                            ? _bookingLine(l10n, table.booking)
                            : l10n.tableFree,
                        style: AppStyle.paraXs.copyWith(
                          color: busy
                              ? AppColors.textBrand
                              : booked
                              ? AppColors.textWarning
                              : AppColors.textTertiary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

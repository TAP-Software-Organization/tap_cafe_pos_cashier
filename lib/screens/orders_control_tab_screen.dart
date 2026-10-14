import 'dart:async';

import 'package:tap_console/l10n/app_l10n.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/widgets/buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/blocs.dart';
import '../providers/providers.dart';
import '../services/orders_api_service.dart' show kOrdersLive;
import '../widgets/pos_order_card.dart';
import '../utils/money.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import 'orders_table_grid.dart';
import '../models/models.dart';

class OrdersControlTabScreen extends StatefulWidget {
  const OrdersControlTabScreen({super.key});

  @override
  State<OrdersControlTabScreen> createState() => _OrdersControlTabScreenState();
}

class _OrdersControlTabScreenState extends State<OrdersControlTabScreen> {
  /// Null shows the floor; a table shows that table's bills. The Orders tab is
  /// two levels because a cashier is asked for "the bill on table 4", never
  /// for an order number.
  RestaurantTable? _table;

  /// The list is showing one kind of table-less order rather than a table's
  /// bills. Mutually exclusive with [_table]: an order with a table is never
  /// one without.
  String? _showingType;

  /// Every order the branch has, in one list, with no table and no kind
  /// narrowing it. The floor answers "what is on table 4"; this answers
  /// "where is that order" when nobody remembers which table it was on.
  bool _showingAll = false;

  /// Which status chip is picked in that list. Null is every order;
  /// [kOrdersLive] is the ones still going, which is not one status.
  String? _status;
  RestaurantHall? _hall;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  DateTime? _dateFrom;
  DateTime? _dateTo;
  Timer? _searchDebounce;

  /// The order a banner asked to show, and the seq that asked for it. The
  /// screen opens the list that order lives in and lights its card up long
  /// enough to be found among the others.
  String? _focusedOrderId;

  /// Which cards the cashier has folded away, by order id rather than by
  /// position: the list reorders itself whenever an order moves, and a set
  /// keyed on position would fold whichever order happened to slide into
  /// that row. Lives here rather than in the card because the list rebuilds
  /// on every realtime event and would otherwise unfold everything.
  final Set<String> _collapsed = {};
  int _handledFocusSeq = 0;

  /// A focus request is waiting for the floor plan to load before it can be
  /// carried out. Kept so the fetch is asked for once, not every build.
  bool _awaitingFloor = false;
  Timer? _focusFade;
  final GlobalKey _focusedCardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Orders are loaded once by DashboardScreen._bootstrapSession.
    // Fetch here only if the list is still empty (e.g. first open of tab).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final orders = context.read<OrderProvider>();
      if (orders.orders.isEmpty && !orders.isLoading) {
        orders.fetchOrders();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce?.cancel();
    _focusFade?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      final provider = context.read<OrderProvider>();
      provider.setSearch(query.trim().isEmpty ? null : query.trim());
    });
  }

  void _openTable(RestaurantTable table, RestaurantHall hall) {
    setState(() {
      _table = table;
      _hall = hall;
      _showingType = null;
      _showingAll = false;
      _status = null;
      _searchController.clear();
    });
    context.read<OrderProvider>().showTable(table.id);
  }

  /// Delivery and takeaway sit on no table, so they are opened by type.
  void _openOrderType(String orderType) {
    setState(() {
      _table = null;
      _hall = null;
      _showingType = orderType;
      _showingAll = false;
      _status = null;
      _searchController.clear();
    });
    context.read<OrderProvider>().showOrderType(orderType);
  }

  /// Off the floor plan and into everything the branch has open.
  ///
  /// `showTable(null)` is already "the whole branch, no filters" — the list
  /// has always been able to show this, there was simply no way to ask for
  /// it. Only the screen had to learn a third thing to be.
  void _openAllOrders() {
    setState(() {
      _table = null;
      _hall = null;
      _showingType = null;
      _showingAll = true;
      _status = null;
      _searchController.clear();
    });
    context.read<OrderProvider>().showTable(null);
  }

  void _backToTables() {
    setState(() {
      _table = null;
      _hall = null;
      _showingType = null;
      _showingAll = false;
      _status = null;
      _searchController.clear();
    });
    context.read<OrderProvider>().showTable(null);
  }

  /// Someone tapped the banner announcing an order. Open the list it lives in
  /// — a table's bills, or the pile its kind sits in — and mark the card.
  ///
  /// Noticed while building, acted on after: opening a list calls setState,
  /// and a widget may not rebuild itself in the middle of being built.
  void _noticeFocusRequest(OrderProvider orders) {
    if (orders.focusSeq == _handledFocusSeq) return;

    final tableId = orders.focusTableId;
    if (tableId != null && !_knowsTable(tableId)) {
      // The floor has not arrived yet — an order that lands seconds after the
      // console opens gets here first. Ask for it and keep the request; the
      // next build will have somewhere to go.
      if (!_awaitingFloor) {
        _awaitingFloor = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          context.read<TablesControlBloc>().add(const TablesControlFetchAll());
        });
      }
      return;
    }

    _handledFocusSeq = orders.focusSeq;
    _awaitingFloor = false;

    final orderType = orders.focusOrderType;
    final orderId = orders.focusOrderId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (tableId != null) {
        final tables = context.read<TablesControlBloc>().state;
        final table = tables.tables.where((t) => t.id == tableId).firstOrNull;
        final hall = table == null
            ? null
            : tables.halls.where((h) => h.id == table.hallId).firstOrNull;
        if (table != null && hall != null) {
          _openTable(table, hall);
        }
      } else if (orderType != null) {
        _openOrderType(orderType);
      }

      setState(() => _focusedOrderId = orderId);
      // Long enough to catch the eye crossing the screen, short enough that
      // the card is not still glowing when the next order lands.
      _focusFade?.cancel();
      _focusFade = Timer(const Duration(seconds: 6), () {
        if (mounted) setState(() => _focusedOrderId = null);
      });

      // The card may be below the fold on a busy table.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _focusedCardKey.currentContext;
        if (target == null) return;
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
          alignment: 0.1,
        );
      });
    });
  }

  /// Whether the floor this screen holds knows the table an order sits at.
  bool _knowsTable(String tableId) {
    final tables = context.read<TablesControlBloc>().state;
    final table = tables.tables.where((t) => t.id == tableId).firstOrNull;
    if (table == null) return false;
    return tables.halls.any((h) => h.id == table.hallId);
  }

  @override
  Widget build(BuildContext context) {
    _noticeFocusRequest(context.watch<OrderProvider>());

    if (_table == null && _showingType == null && !_showingAll) {
      return OrdersTableGrid(
        onTableSelected: _openTable,
        onOrderTypeSelected: _openOrderType,
        onShowAllOrders: _openAllOrders,
      );
    }

    return Column(
      children: [
        if (_showingAll)
          _buildAllHeader()
        else if (_showingType != null)
          _buildTypeHeader()
        else
          _buildTableHeader(),
        Expanded(
          child: Consumer<OrderProvider>(
            builder: (context, provider, _) {
              if (provider.isLoading && provider.orders.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (provider.error != null && provider.orders.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      Text(l10nOf(context).errorLabel(provider.error ?? '')),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => provider.refreshOrders(),
                        icon: const Icon(Icons.refresh),
                        label: Text(l10nOf(context).retry),
                      ),
                    ],
                  ),
                );
              }

              final orders = provider.orders;

              if (orders.isEmpty) {
                return RefreshIndicator(
                  onRefresh: () => provider.refreshOrders(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.5,
                        child: _buildEmptyState(),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () => provider.refreshOrders(),
                      child: ListView.builder(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(24),
                        itemCount: orders.length,
                        itemBuilder: (context, index) {
                          final order = orders[index];
                          final focused = order.id == _focusedOrderId;
                          final id = order.id;
                          final card = PosOrderCard(
                            order: order,
                            expanded: id == null || !_collapsed.contains(id),
                            onToggleExpanded: id == null
                                ? null
                                : () => setState(
                                    () => _collapsed.contains(id)
                                        ? _collapsed.remove(id)
                                        : _collapsed.add(id),
                                  ),
                          );
                          return Padding(
                            key: focused ? _focusedCardKey : null,
                            padding: const EdgeInsets.only(bottom: 16),
                            child: focused
                                // A ring rather than a different card: the
                                // cashier is looking for one bill among
                                // several, and it should still look like the
                                // others once they have found it.
                                ? DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.r14 + 3,
                                      ),
                                      border: Border.all(
                                        color: AppColors.accentBrand,
                                        width: 3,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(3),
                                      child: card,
                                    ),
                                  )
                                : card,
                          );
                        },
                      ),
                    ),
                  ),
                  _PaginationBar(provider: provider),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Which table's bills are on screen, and the way back to the floor.
  /// The same header the floor uses, with what a table would say about seats
  /// and open bills replaced by what a type's list has: how many are on it.
  /// The header over every order the branch has: what is being looked at,
  /// and the three ways of narrowing it.
  ///
  /// The count is of what is still live rather than of what is on the page.
  /// The list is paginated, and "12 orders" under a screen showing 25 of
  /// them would be answering a question nobody asked.
  Widget _buildAllHeader() {
    final l10n = l10nOf(context);
    final provider = context.watch<OrderProvider>();
    final hasRange = _dateFrom != null && _dateTo != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s6,
        AppSpace.s4,
        AppSpace.s6,
        AppSpace.s3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DsButton(
                label: l10n.backToTables,
                icon: Icons.arrow_back,
                onPressed: _backToTables,
              ),
              const SizedBox(width: AppSpace.s4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.allOrders,
                      style: AppStyle.labelMd.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      // How many the current filter found, across every
                      // page. Counting the live ones instead read as "none
                      // open" under the Closed chip — true, and no answer to
                      // the question that was just asked.
                      l10n.ordersFound(provider.totalOrders),
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textTertiary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s4),
              DsSearchField(
                controller: _searchController,
                hintText: l10n.searchTableOrOrder,
                width: 240,
                onChanged: _onSearchChanged,
              ),
              const SizedBox(width: AppSpace.s2),
              DsButton(
                label: hasRange ? _rangeLabel() : l10n.dateRange,
                icon: Icons.calendar_today_outlined,
                trailingIcon: hasRange ? Icons.close : null,
                onPressed: hasRange ? _clearDateRange : _pickDateRange,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s3),
          // On a row of their own: five of them next to a search box and a
          // date button do not fit the width the till gives this screen.
          // They scroll sideways rather than wrap, so the row keeps its
          // height whatever language the console is in.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (value, label) in <(String?, String)>[
                  (null, l10n.all),
                  (kOrdersLive, l10n.ordersFilterLive),
                  ('PENDING', l10n.orderStatusPending),
                  ('CLOSED', l10n.orderStatusClosed),
                  ('CANCELLED', l10n.orderStatusCancelled),
                ]) ...[
                  DsChoiceChip(
                    label: label,
                    selected: _status == value,
                    onTap: () => _pickStatus(value),
                  ),
                  const SizedBox(width: AppSpace.s2),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _pickStatus(String? status) {
    if (_status == status) return;
    setState(() => _status = status);
    context.read<OrderProvider>().setStatusFilter(status);
  }

  Widget _buildTypeHeader() {
    final l10n = l10nOf(context);
    final orders = context.watch<OrderProvider>().orders;
    final active = orders
        .where((o) => !const {'CLOSED', 'CANCELLED'}
            .contains(o.orderStatus.toUpperCase()))
        .length;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s6,
        AppSpace.s4,
        AppSpace.s6,
        AppSpace.s4,
      ),
      child: Row(
        children: [
          DsButton(
            label: l10n.backToTables,
            icon: Icons.arrow_back,
            onPressed: _backToTables,
          ),
          const SizedBox(width: AppSpace.s4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _showingType == 'DELIVERY'
                      ? l10n.orderTypeDelivery
                      : l10n.orderTypeTakeaway,
                  style: AppStyle.labelMd.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  l10n.deliveryOrdersSummary(active),
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    final l10n = l10nOf(context);
    final table = _table!;

    final hasRange = _dateFrom != null && _dateTo != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s6,
        AppSpace.s4,
        AppSpace.s6,
        AppSpace.s4,
      ),
      child: Row(
        children: [
          DsButton(
            label: l10n.backToTables,
            icon: Icons.arrow_back,
            onPressed: _backToTables,
          ),
          const SizedBox(width: AppSpace.s4),
          // Expanded, not Flexible with a Spacer: sharing the slack with a
          // spacer left the title half the room it could have had, and on a
          // narrow console there is no slack to share at all.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  table.name,
                  style: AppStyle.labelMd.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  [
                    if (_hall != null) _hall!.name,
                    l10n.seatsCount(table.maxPeople),
                    if (table.isBusy)
                      l10n.openOrdersDue(
                        table.openOrdersCount,
                        Money.format(table.dueTotal),
                      )
                    else
                      l10n.noOpenTicket,
                  ].join(' · '),
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s4),
          // Up here with the table rather than on a strip of their own: one
          // table's bills are few enough that a whole toolbar under the title
          // was a band of empty space above the first order.
          DsSearchField(
            controller: _searchController,
            hintText: l10n.searchTableOrOrder,
            width: 240,
            onChanged: _onSearchChanged,
          ),
          const SizedBox(width: AppSpace.s2),
          DsButton(
            label: hasRange ? _rangeLabel() : l10n.dateRange,
            icon: Icons.calendar_today_outlined,
            trailingIcon: hasRange ? Icons.close : null,
            onPressed: hasRange ? _clearDateRange : _pickDateRange,
          ),
        ],
      ),
    );
  }

  String _rangeLabel() {
    String d(DateTime v) =>
        '${v.day.toString().padLeft(2, '0')}.${v.month.toString().padLeft(2, '0')}';
    return '${d(_dateFrom!)} – ${d(_dateTo!)}';
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    DateTime? from = _dateFrom ?? now.subtract(const Duration(days: 7));
    DateTime? to = _dateTo ?? now;

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              titlePadding: EdgeInsets.only(top: 16),
              contentPadding: EdgeInsets.all(16),
              title: Center(child: Text(l10nOf(context).sortByDate)),
              content: SizedBox(
                width: 220,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(height: 10),
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              l10nOf(context).dateFrom,
                              style: AppStyle.b2Semibold,
                            ),
                            SizedBox(height: 24),
                            Text(
                              l10nOf(context).dateTo,
                              style: AppStyle.b2Semibold,
                            ),
                          ],
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppButton(
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: ctx,
                                    firstDate: DateTime(now.year - 2),
                                    lastDate: now,
                                    initialDate:
                                        (from != null && from!.isAfter(now))
                                        ? now
                                        : (from ?? now),
                                  );
                                  if (picked != null) {
                                    from = picked;
                                    if (to != null &&
                                        from != null &&
                                        from!.isAfter(to!))
                                      to = from;
                                    setDialogState(() {});
                                  }
                                },
                                color: AppColors.backgroundDefault,
                                padding: EdgeInsets.symmetric(
                                  vertical: 6,
                                  horizontal: 12,
                                ),
                                child: Text(
                                  from != null
                                      ? '${from!.day}/${from!.month}/${from!.year}'
                                      : l10nOf(context).select,
                                  style: AppStyle.b1Semibold,
                                ),
                              ),
                              SizedBox(height: 12),
                              AppButton(
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: ctx,
                                    firstDate: from ?? DateTime(now.year - 2),
                                    lastDate: now,
                                    initialDate:
                                        (to != null && !to!.isAfter(now))
                                        ? to!
                                        : now,
                                  );
                                  if (picked != null) {
                                    to = picked;
                                    if (from != null &&
                                        to != null &&
                                        to!.isBefore(from!))
                                      from = to;
                                    setDialogState(() {});
                                  }
                                },
                                color: AppColors.backgroundDefault,
                                padding: EdgeInsets.symmetric(
                                  vertical: 6,
                                  horizontal: 12,
                                ),
                                child: Text(
                                  to != null
                                      ? '${to!.day}/${to!.month}/${to!.year}'
                                      : l10nOf(context).select,
                                  style: AppStyle.b1Semibold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton.secondary(
                            onPressed: () => Navigator.pop(ctx),
                            text: l10nOf(context).cancel,
                            style: AppStyle.b1Semibold,
                            color: AppColors.backgroundDefault,
                            boxShadow: [],
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: AppButton.primary(
                            onPressed: () {
                              if (from != null && to != null) {
                                Navigator.pop(ctx);
                                if (mounted) {
                                  setState(() {
                                    _dateFrom = from;
                                    _dateTo = to;
                                  });
                                  context.read<OrderProvider>().setDateRange(
                                    from,
                                    to,
                                  );
                                }
                              }
                            },
                            boxShadow: [],
                            text: l10nOf(context).accept,
                            style: AppStyle.b1Semibold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _clearDateRange() {
    setState(() {
      _dateFrom = null;
      _dateTo = null;
    });
    context.read<OrderProvider>().setDateRange(null, null);
  }

  Widget _buildEmptyState() {
    // This screen only ever shows one table's bills now, so there is a single
    // thing it can be empty of.
    return DsEmptyState(
      icon: Icons.inbox_outlined,
      title: l10nOf(context).noOrdersForTable,
    );
  }
}

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({required this.provider});

  final OrderProvider provider;

  @override
  Widget build(BuildContext context) {
    if (provider.totalPages <= 1) return const SizedBox.shrink();

    final first = (provider.currentPage - 1) * provider.pageLimit + 1;
    final last = first + provider.orders.length - 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.backgroundTertiary,
        border: Border(top: BorderSide(color: AppColors.borderDefault)),
      ),
      child: Row(
        children: [
          Text(
            '$first–$last / ${provider.totalOrders}',
            style: AppStyle.b2Medium.copyWith(color: AppColors.textSecondary),
          ),
          const Spacer(),
          IconButton(
            onPressed: provider.hasPreviousPage && !provider.isLoading
                ? () => provider.loadPreviousPage()
                : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Text(
            '${provider.currentPage} / ${provider.totalPages}',
            style: AppStyle.b2Semibold,
          ),
          IconButton(
            onPressed: provider.hasNextPage && !provider.isLoading
                ? () => provider.loadNextPage()
                : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

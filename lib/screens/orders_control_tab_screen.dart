import 'dart:async';

import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../models/order_stats.dart';
import '../providers/providers.dart';
import '../widgets/pos_order_card.dart';

class OrdersControlTabScreen extends StatefulWidget {
  const OrdersControlTabScreen({super.key});

  @override
  State<OrdersControlTabScreen> createState() => _OrdersControlTabScreenState();
}

class _OrdersControlTabScreenState extends State<OrdersControlTabScreen> {
  String _selectedFilter = 'all';
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  DateTime? _dateFrom;
  DateTime? _dateTo;
  Timer? _searchDebounce;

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

  void _onFilterChanged(String key) {
    setState(() => _selectedFilter = key);
    context.read<OrderProvider>().setStatusFilter(key == 'all' ? null : key);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildFilters(),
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
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: PosOrderCard(order: order),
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

  Widget _buildFilters() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(width: 20),
        Container(
          height: 40,
          margin: EdgeInsets.only(bottom: 20, top: 20),
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Row(
            children: [
              _buildFilterButton('all', l10nOf(context).all, AppColors.black),
              _buildFilterButton('PENDING', 'PENDING', AppColors.textBrand),
              _buildFilterButton('OPEN', 'OPEN', AppColors.textSuccess),
              _buildFilterButton('CLOSED', 'CLOSED', AppColors.textSecondary),
              _buildFilterButton('CANCELLED', 'CANCELLED', AppColors.textError),
            ],
          ),
        ),
        Spacer(),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(
              width: 160,
              height: 40,
              child: TextFormField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                style: AppStyle.b2Medium,
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  hintText: l10nOf(context).searchById,
                  hintStyle: AppStyle.b2Medium.copyWith(
                    color: AppColors.textTertiary,
                  ),
                  fillColor: AppColors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(40),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(40),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(40),
                    borderSide: BorderSide.none,
                  ),
                  hoverColor: AppColors.white,
                  focusColor: AppColors.white,
                ),
              ),
            ),
            SizedBox(width: 10),
            InkWell(
              onTap: _pickDateRange,
              borderRadius: BorderRadius.circular(40),
              child: Container(
                height: 38,
                padding: EdgeInsets.only(
                  left: 20,
                  right: _dateFrom != null && _dateTo != null ? 10 : 20,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(40),
                  color: AppColors.white,
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.secondaryShadow,
                      blurRadius: 0,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/CalendarBlank.svg',
                      height: 20,
                    ),
                    SizedBox(width: 6),
                    Text(
                      _dateFrom != null && _dateTo != null
                          ? '${_dateFrom!.day}/${_dateFrom!.month}/${_dateFrom!.year} – ${_dateTo!.day}/${_dateTo!.month}/${_dateTo!.year}'
                          : l10nOf(context).sortByDate,
                      style: AppStyle.b2Semibold,
                    ),
                    if (_dateFrom != null || _dateTo != null) ...[
                      SizedBox(width: 8),
                      Container(
                        width: 1,
                        height: 12,
                        color: AppColors.borderDefault,
                      ),
                      SizedBox(width: 4),
                      GestureDetector(
                        onTap: () {
                          _clearDateRange();
                        },
                        child: Container(
                          padding: EdgeInsets.all(4),
                          color: Colors.transparent,
                          child: Icon(
                            Icons.close,
                            size: 18,
                            color: AppColors.black,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SizedBox(width: 10),
            GestureDetector(
              onTap: () => _openStatsDialog(),
              child: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  color: AppColors.backgroundTertiary,
                ),
                child: SvgPicture.asset(
                  'assets/icons/ChartPieSlice.svg',
                  height: 24,
                  width: 24,
                ),
              ),
            ),
            SizedBox(width: 20),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterButton(String key, String label, Color color) {
    final isSelected = _selectedFilter == key;
    return isSelected
        ? BistroButton.primary(
            onPressed: () {},
            text: label,
            padding: EdgeInsets.symmetric(vertical: 4, horizontal: 34),
            style: AppStyle.b2Semibold,
          )
        : InkWell(
            onTap: () => _onFilterChanged(key),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: AppStyle.b2Semibold.copyWith(color: color),
                  ),
                ],
              ),
            ),
          );
  }

  void _openStatsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => _OrderStatsDialog(dateFrom: _dateFrom, dateTo: _dateTo),
    );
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
                              BistroButton(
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
                              BistroButton(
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
                          child: BistroButton.secondary(
                            onPressed: () => Navigator.pop(ctx),
                            text: l10nOf(context).cancel,
                            style: AppStyle.b1Semibold,
                            color: AppColors.backgroundDefault,
                            boxShadow: [],
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: BistroButton.primary(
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
    String message;
    IconData icon;
    Color color;

    switch (_selectedFilter) {
      case 'PENDING':
        message = l10nOf(context).noPendingOrders;
        icon = Icons.pending_actions;
        color = Colors.yellow.shade700;
        break;
      case 'OPEN':
        message = l10nOf(context).noAcceptedOrders;
        icon = Icons.check_circle;
        color = Colors.green;
        break;
      case 'CANCELLED':
        message = l10nOf(context).noCancelledOrders;
        icon = Icons.cancel;
        color = Colors.red;
        break;
      case 'CLOSED':
        message = l10nOf(context).noOrders;
        icon = Icons.inbox;
        color = AppColors.textSecondary;
        break;
      default:
        message = l10nOf(context).noOrders;
        icon = Icons.inbox;
        color = Theme.of(context).colorScheme.onSurface.withOpacity(0.5);
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: color.withOpacity(0.5)),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: color.withOpacity(0.7)),
          ),
        ],
      ),
    );
  }
}

class _OrderStatsDialog extends StatefulWidget {
  final DateTime? dateFrom;
  final DateTime? dateTo;
  const _OrderStatsDialog({this.dateFrom, this.dateTo});

  @override
  State<_OrderStatsDialog> createState() => _OrderStatsDialogState();
}

class _OrderStatsDialogState extends State<_OrderStatsDialog> {
  OrderStats? _stats;
  bool _loading = true;
  String? _error;
  late DateTime? _dateFrom = widget.dateFrom;
  late DateTime? _dateTo = widget.dateTo;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    if (mounted) {
      setState(() {
        _stats = null;
        _loading = false;
        _error = 'Orders API is not connected yet.';
      });
    }
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    DateTime? from = _dateFrom ?? now.subtract(const Duration(days: 7));
    DateTime? to = _dateTo ?? now;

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
                              BistroButton(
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
                              BistroButton(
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
                          child: BistroButton.secondary(
                            onPressed: () => Navigator.pop(ctx),
                            text: l10nOf(context).cancel,
                            style: AppStyle.b1Semibold,
                            color: AppColors.backgroundDefault,
                            boxShadow: [],
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: BistroButton.primary(
                            onPressed: () {
                              if (from != null && to != null) {
                                Navigator.pop(ctx);
                                setState(() {
                                  _dateFrom = from;
                                  _dateTo = to;
                                });
                                _load();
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

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return Dialog(
      backgroundColor: AppColors.backgroundSecondary,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SizedBox(
        width: 700,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(
                children: [
                  Text(l10n.allOrders, style: AppStyle.h4Semibold),
                  const Spacer(),
                  _dateChip(),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundDefault,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Icon(
                        Icons.close,
                        size: 20,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: CircularProgressIndicator(),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 40,
                  horizontal: 24,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 48,
                      color: AppColors.textError,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: AppStyle.b2Medium.copyWith(
                        color: AppColors.textError,
                      ),
                    ),
                    const SizedBox(height: 12),
                    BistroButton.primary(
                      onPressed: _load,
                      text: l10n.retry,
                      style: AppStyle.b2Semibold,
                      padding: EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 20,
                      ),
                    ),
                  ],
                ),
              )
            else
              _buildContent(_stats!),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _dateChip() {
    return GestureDetector(
      onTap: _pickRange,
      child: Container(
        height: 34,
        padding: EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset('assets/icons/CalendarBlank.svg', height: 18),
            const SizedBox(width: 6),
            Text(
              _dateFrom != null && _dateTo != null
                  ? '${_dateFrom!.day}/${_dateFrom!.month}/${_dateFrom!.year} – ${_dateTo!.day}/${_dateTo!.month}/${_dateTo!.year}'
                  : l10nOf(context).sortByDate,
              style: AppStyle.b3Semibold,
            ),
            if (_dateFrom != null || _dateTo != null) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _dateFrom = null;
                    _dateTo = null;
                  });
                  _load();
                },
                child: Icon(
                  Icons.close,
                  size: 16,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildContent(OrderStats stats) {
    final l10n = l10nOf(context);
    final counts = stats.orderCountByStatus;
    final todayCounts = stats.todayOrderCountByStatus;

    final pending = counts['pending'] ?? 0;
    final accepted = counts['accepted'] ?? 0;
    final cancelled = counts['cancelled'] ?? 0;
    final completed = counts['completed'] ?? 0;
    final total = pending + accepted + cancelled + completed;

    final todayPending = todayCounts['pending'] ?? 0;
    final todayAccepted = todayCounts['accepted'] ?? 0;
    final todayCancelled = todayCounts['cancelled'] ?? 0;
    final todayCompleted = todayCounts['completed'] ?? 0;
    final todayTotal =
        todayPending + todayAccepted + todayCancelled + todayCompleted;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary cards row
          Row(
            children: [
              _summaryCard(l10n.allOrders, '$total', AppColors.textPrimary),
              const SizedBox(width: 10),
              _summaryCard(
                l10n.allSales,
                '${stats.netSalesInRange.toStringAsFixed(2)} ${l10n.man}',
                AppColors.textBrand,
              ),
              const SizedBox(width: 10),
              _summaryCard(
                l10n.allCancelled,
                '$cancelled',
                AppColors.textError,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _summaryCard(
                l10n.todaysOrders,
                '$todayTotal',
                AppColors.textPrimary,
              ),
              const SizedBox(width: 10),
              _summaryCard(
                l10n.todaysSales,
                '${stats.netSalesToday.toStringAsFixed(2)} ${l10n.man}',
                AppColors.textBrand,
              ),
              const SizedBox(width: 10),
              _summaryCard(
                l10n.todaysCancelled,
                '$todayCancelled',
                AppColors.textError,
              ),
            ],
          ),

          if (stats.mostSoldProducts.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(l10n.mostSold, style: AppStyle.h5Semibold),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  // Table header
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 36,
                          child: Text(
                            '#',
                            style: AppStyle.b3Semibold.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            l10n.productName,
                            style: AppStyle.b3Semibold.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            l10n.quantity,
                            style: AppStyle.b3Semibold.copyWith(
                              color: AppColors.textTertiary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            l10n.total,
                            style: AppStyle.b3Semibold.copyWith(
                              color: AppColors.textTertiary,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: AppColors.borderDefault),
                  // Table rows
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: stats.mostSoldProducts.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, color: AppColors.borderDefault),
                      itemBuilder: (_, i) {
                        final p = stats.mostSoldProducts[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 36,
                                child: Text(
                                  '${i + 1}',
                                  style: AppStyle.b2Medium.copyWith(
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Text(
                                  p.name,
                                  style: AppStyle.b2Medium,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  '×${p.quantitySold}',
                                  style: AppStyle.b2Semibold.copyWith(
                                    color: AppColors.textBrand,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  '${p.totalRevenue.toStringAsFixed(2)} ${l10nOf(context).man}',
                                  style: AppStyle.b2Medium,
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _summaryCard(String label, String value, Color valueColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppStyle.b3Medium.copyWith(color: AppColors.textTertiary),
            ),
            const SizedBox(height: 4),
            Text(value, style: AppStyle.h5Semibold.copyWith(color: valueColor)),
          ],
        ),
      ),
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

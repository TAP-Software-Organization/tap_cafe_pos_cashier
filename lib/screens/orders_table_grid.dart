import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import '../widgets/join_tables_drawer.dart';
import '../widgets/reservations_drawer.dart';
import '../widgets/table_status.dart';
import 'table_time/table_time_sheets.dart' show showTableGameDrawer;
import '../utils/table_time_format.dart' show formatClock;

/// Which tables the grid shows.
enum TableFilter { all, busy, free, playing }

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
    this.now,
  });

  /// Для тестов: «сейчас», от которого карточка дотикивает часы стола.

  /// Delivery and takeaway have no table, so the floor plan is no way to
  /// reach them. Their own cards are.
  final ValueChanged<String> onOrderTypeSelected;

  /// Out of the floor plan entirely, into every order the branch has in one
  /// list. The floor answers "what is on table 4"; it cannot answer "where
  /// is that order" when nobody remembers which table it was on.
  final VoidCallback onShowAllOrders;

  final DateTime Function()? now;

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

  /// Taken as the cards draw it: a seated booking with no bill yet is busy
  /// here too, or the "Busy" filter would hide a red card.
  static bool _taken(RestaurantTable table) =>
      table.floorStatus == TableFloorStatus.occupied;

  /// Стол открывается тем, чем он для кафе является.
  ///
  /// Там, где стол продаётся часами, визит — это игра и еда вместе, и первым
  /// открывается то, чего на обычной карточке счёта нет: часы, цена, старт и
  /// стоп. Оттуда одна кнопка ведёт к счёту. Стол без тарифа открывается
  /// счётом сразу, как открывался всегда.
  void _open(RestaurantTable table, RestaurantHall hall) {
    if (!table.sellsTime && table.timer == null) {
      widget.onTableSelected(table, hall);
      return;
    }
    showTableGameDrawer(
      context,
      tableId: table.id,
      onOpenOrders: () => widget.onTableSelected(table, hall),
    ).then((changed) {
      if ((changed ?? false) && mounted) _refresh();
    });
  }

  bool _matches(RestaurantTable table) {
    switch (_filter) {
      case TableFilter.busy:
        if (!_taken(table)) return false;
      case TableFilter.free:
        if (_taken(table)) return false;
      // Вечер бильярдной — это вопрос «что сейчас играет»: за ним сюда и
      // приходят, и раньше ради него держали отдельную вкладку.
      case TableFilter.playing:
        if (table.timer == null) return false;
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
        final busy = allTables.where(_taken).length;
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
              showPlaying: allTables.any((t) => t.sellsTime || t.timer != null),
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
                                tablesOf(entry.key).where(_taken).length,
                                tablesOf(entry.key).length,
                              ),
                            ),
                            const SizedBox(height: AppSpace.s3),
                            _TableCards(
                              now: widget.now,
                              tables: entry.value,
                              onTap: (table) => _open(table, entry.key),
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
    this.showPlaying = false,
  });

  /// Есть ли в филиале хоть один стол, который продаётся часами. Нет —
  /// фильтра «Играют» в кафе не появляется: фильтровать нечего.
  final bool showPlaying;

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
          // Фильтр и счёт — в своей строке внутри этой.
          //
          // Оба были гибкими здесь, рядом с поиском и кнопкой. Гибкие дети
          // делят свободное место поровну, и тот, кому столько не нужно,
          // возвращает остаток дырой — а дыра приходится на конец строки:
          // «Все заказы» вставала в шестидесяти точках от края, посреди
          // пустоты, хотя строка шла до самого края. Во вложенной строке
          // дыра остаётся между фильтром и счётом, где пустое место и
          // ожидается, а кнопка снаружи встаёт у края.
          //
          // Гибкость фильтру нужна: при крупном системном шрифте три
          // кнопки в нём шире, чем строка целиком.
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: DsSegment<TableFilter>(
                    value: filter,
                    onChanged: onFilter,
                    items: [
                      DsSegmentItem(value: TableFilter.all, label: l10n.all),
                      DsSegmentItem(
                        value: TableFilter.busy,
                        label: l10n.filterBusy,
                      ),
                      DsSegmentItem(
                        value: TableFilter.free,
                        label: l10n.filterFree,
                      ),
                      if (showPlaying)
                        DsSegmentItem(
                          value: TableFilter.playing,
                          label: l10n.ttPlayingFilter,
                        ),
                    ],
                  ),
                ),
                // Счёт и заполняет пустоту, и уступает её: многоточие
                // съедает слова, а не выталкивает кнопку за край.
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      summary,
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textTertiary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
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
    this.now,
    required this.tables,
    required this.onTap,
    required this.onHold,
  });

  /// Для тестов, насквозь до карточки.
  final DateTime Function()? now;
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
                  now: now,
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
///
/// «Персонал» — между «С собой» и бронями (8 дек 2026): еда сотрудникам и
/// знакомым, которую в конце дня смотрят отдельно.
const Map<String, IconData> _kNoTableTypes = {
  'DELIVERY': Icons.delivery_dining_outlined,
  'TAKEAWAY': Icons.shopping_bag_outlined,
  'STAFF': Icons.badge_outlined,
};

String _noTableLabel(BuildContext context, String orderType) =>
    tableLessTypeLabel(l10nOf(context), orderType);

/// Как зовут раздел заказов без стола: «Доставка», «С собой», «Персонал».
String tableLessTypeLabel(AppLocalizations l10n, String orderType) =>
    switch (orderType) {
      'DELIVERY' => l10n.orderTypeDelivery,
      'STAFF' => l10n.orderTypeStaff,
      _ => l10n.orderTypeTakeaway,
    };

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
              DsIconTile(
                icon: icon,
                tone: busy ? DsTone.brand : DsTone.neutral,
              ),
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
              const Icon(Icons.chevron_right, color: AppColors.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

/// A table's name split into the word on it and the number it is called by:
/// "Table 12" is ("Table", "12"), "VIP-3" is ("VIP", "3"), "12" is ("", "12").
///
/// Names are free text typed in the admin, so this is a guess, and it says
/// when it cannot make one: null for a name that does not end in a number
/// ("Bar", "Table 10A"), which the card then shows whole.
@visibleForTesting
({String label, String number})? splitTableName(String name) {
  final match = RegExp(r'^(.*?)[\s\-–—#№]*(\d{1,4})$').firstMatch(name.trim());
  if (match == null) return null;
  final label = match.group(1)!.trim();
  // A number before the number means the name is not "word + number":
  // "Table 1/2" or "Стол 3.1" would come apart as "TABLE 1/" over "2", and
  // a run of five digits or more in the middle — "Table12345" as "Table1"
  // and "2345". Better whole than wrong.
  if (RegExp(r'\d[\s./,\-–—]*$').hasMatch(label)) return null;
  return (label: label, number: match.group(2)!);
}

/// A table on the floor: its number large, in the colour of its status on a
/// pale tint of it, and what the cashier needs about it beside that.
///
/// The number is what a cashier looks for — "the bill on table 4" — so it
/// takes a third of the card, and the status is the colour behind it rather
/// than a dot beside a line of text.
class _TableCard extends StatefulWidget {
  const _TableCard({
    required this.table,
    required this.onTap,
    required this.onHold,
    this.now,
  });

  final RestaurantTable table;

  /// Для тестов: «сейчас» часов стола.
  final DateTime Function()? now;
  final VoidCallback onTap;
  final VoidCallback onHold;

  /// One height for every card, so the rows of the grid line up whatever a
  /// card has to say.
  static const double height = 104;

  @override
  State<_TableCard> createState() => _TableCardState();
}

class _TableCardState extends State<_TableCard> {
  bool _focused = false;

  /// Момент, от которого карточка дотикивает секунды: когда бокс последний
  /// раз сказал, сколько натикало. Сбрасывается, только когда это число
  /// изменилось, — иначе каждое обновление зала отбрасывало бы часы назад.
  late DateTime _since = _now();

  /// Тикают только карточки, на которых идёт игра. У обычного кафе таймера
  /// нет ни одного, и ни один таймер не создаётся.
  Timer? _tick;

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _syncTick();
  }

  @override
  void didUpdateWidget(_TableCard old) {
    super.didUpdateWidget(old);
    final was = old.table.timer;
    final now = widget.table.timer;
    if (was?.id != now?.id || was?.seconds != now?.seconds) {
      _since = _now();
    }
    _syncTick();
  }

  void _syncTick() {
    final running = widget.table.timer?.running ?? false;
    if (running && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!running) {
      _tick?.cancel();
      _tick = null;
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  static String _statusWord(AppLocalizations l10n, TableFloorStatus status) =>
      switch (status) {
        TableFloorStatus.free => l10n.tableFree,
        TableFloorStatus.occupied => l10n.tableOccupied,
        TableFloorStatus.reserved => l10n.tableReserved,
      };

  /// Held rather than tapped: a tap opens the bill, pushing tables together
  /// happens once an evening.
  void _hold() {
    HapticFeedback.mediumImpact();
    widget.onHold();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final table = widget.table;
    final status = table.floorStatus;
    final name = table.name.trim();
    final radius = BorderRadius.circular(AppRadius.r12);

    // The height is fixed, so the system font size cannot be allowed to grow
    // without limit — a tablet set to large text would overflow every card.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      // One node for the whole card, with the actions on it: the InkWell
      // inside would otherwise make a second, unlabelled button.
      child: Semantics(
        container: true,
        button: true,
        label: [
          if (name.isNotEmpty) name,
          _statusWord(l10n, status),
        ].join(', '),
        onTap: widget.onTap,
        onLongPress: _hold,
        excludeSemantics: true,
        child: SizedBox(
          height: _TableCard.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: AppShadow.xs,
            ),
            child: Material(
              color: AppColors.white,
              // Material 3 tints a surface by its elevation, which quietly
              // pulled the white card toward the page grey.
              surfaceTintColor: Colors.transparent,
              // The card's own rounding clips the status block, so the block
              // needs no radius of its own.
              clipBehavior: Clip.antiAlias,
              // A hairline for every status: the block carries the colour,
              // and a red edge round a red block was too loud.
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: _focused
                    ? const BorderSide(color: AppColors.borderFocus, width: 2)
                    : const BorderSide(color: AppColors.borderDefault),
              ),
              child: Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ColoredBox(
                          color: tableStatusColors(status).tint,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s2,
                              vertical: AppSpace.s3,
                            ),
                            child: _TableNumber(table: table),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpace.s3),
                          child: _TableDetails(
                            table: table,
                            since: _since,
                            now: _now,
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Over the content, not under it: a coloured box paints
                  // over an ink splash beneath it, and the press would not
                  // show on the tinted third.
                  Positioned.fill(
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: widget.onTap,
                        onLongPress: _hold,
                        onFocusChange: (focused) =>
                            setState(() => _focused = focused),
                        highlightColor: const Color(0x14000000),
                        borderRadius: radius,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The left third of a table card: the number, the word above it, and the
/// tables a banquet swallowed below it.
class _TableNumber extends StatelessWidget {
  const _TableNumber({required this.table});

  final RestaurantTable table;

  @override
  Widget build(BuildContext context) {
    final colors = tableStatusColors(table.floorStatus);
    final parts = splitTableName(table.name);
    // A banquet is drawn once, on the head table, with the tables it took
    // in named under its number — by their own numbers where they have one.
    final joined = table.hasJoinedTables
        ? table.joinedTables
              .map((t) => splitTableName(t.name)?.number ?? t.name)
              .join(', ')
        : null;

    return LayoutBuilder(
      builder: (context, constraints) => Center(
        // Shrinks as a whole, rather than overflowing, in the one case the
        // block cannot hold it: a two-line name over a banquet line with
        // the system font turned up.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: constraints.maxWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (parts != null && parts.label.isNotEmpty) ...[
                  // The darker tone: the status colour itself is under 4.5:1
                  // on its tint, which small text needs.
                  Text(
                    parts.label.toUpperCase(),
                    style: AppStyle.subXs.copyWith(
                      color: colors.label,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                ],
                if (parts != null)
                  // Two digits at full size; three or four shrink to fit.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      parts.number,
                      style: AppStyle.h1Bold.copyWith(
                        color: colors.strong,
                        height: 1.0,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      maxLines: 1,
                    ),
                  )
                else
                  _WholeName(
                    name: table.name,
                    color: colors.strong,
                    smallColor: colors.label,
                  ),
                if (joined != null) ...[
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.link, size: 12, color: colors.label),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          '+ $joined',
                          style: AppStyle.b3Bold.copyWith(color: colors.label),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A table name with no number to pull out of it — "Bar", "Table 10A" —
/// shown whole, in the place the number would take.
class _WholeName extends StatelessWidget {
  const _WholeName({
    required this.name,
    required this.color,
    required this.smallColor,
  });

  final String name;

  /// The colour while the name is still large text.
  final Color color;

  /// The colour once the name has shrunk below large text, where the status
  /// colour no longer reaches 4.5:1 on its tint.
  final Color smallColor;

  /// WCAG's large text for a bold face: 14 pt, in logical pixels. Below it
  /// the bar is 4.5:1, not 3:1.
  static const double largeBold = 18.66;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.h4Bold.copyWith(color: color);
    // A table saved with no name still needs something in its place.
    final trimmed = name.trim().isEmpty ? '—' : name.trim();

    return LayoutBuilder(
      builder: (context, constraints) {
        // Lines break between words, never inside one: "Window corner" is
        // two lines, not "Wind" over "ow…". So the size comes down until the
        // longest word fits the block, and the words then take up to two
        // lines at that size.
        var widest = 0.0;
        for (final word in trimmed.split(RegExp(r'\s+'))) {
          final painter = TextPainter(
            text: TextSpan(text: word, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          if (painter.width > widest) widest = painter.width;
          painter.dispose();
        }
        final room = constraints.maxWidth;
        var fitted = widest <= room
            ? style
            // A hair under the exact ratio, so rounding cannot push the
            // word a fraction over and break it after all.
            : style.copyWith(fontSize: style.fontSize! * room / widest * 0.98);
        // Measured as drawn, with the system text size in: a long name
        // shrunk to fit is small text, and takes the darker tone.
        final drawn = MediaQuery.textScalerOf(context).scale(fitted.fontSize!);
        if (drawn < largeBold) fitted = fitted.copyWith(color: smallColor);

        return Text(
          trimmed,
          style: fitted,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}

/// The right two thirds of a table card: seats and waiter on top, then the
/// one thing that matters — the money on a busy table, the word on any other.
class _TableDetails extends StatelessWidget {
  const _TableDetails({
    required this.table,
    required this.since,
    required this.now,
  });

  final RestaurantTable table;

  /// Когда бокс последний раз сказал, сколько натикало на столе.
  final DateTime since;

  /// «Сейчас» — подменяется в тестах.
  final DateTime Function() now;

  /// Names of the waiters this table is assigned to, from the staff list the
  /// Staff tab loads. Falls back to a count when that list is not in hand.
  String _waiterLabel(AppLocalizations l10n, StaffControlState staff) {
    if (table.assignedWaiterIds.isEmpty) return l10n.noWaiterAssigned;

    final names = [
      for (final id in table.assignedWaiterIds)
        for (final member in staff.staff)
          if (member.id == id) member.displayName,
    ];
    if (names.isEmpty) {
      return l10n.assignedWaitersCount(table.assignedWaiterIds.length);
    }
    return names.join(', ');
  }

  /// When a held table's guests are due, or that they are already sitting.
  ///
  /// The hour matters more than the word: a host looking at a booked card
  /// needs to know whether the guests come in ten minutes or are already
  /// there. Nothing for a table somebody flipped to reserved by hand, which
  /// has no booking behind it.
  static String? _bookingLine(AppLocalizations l10n, TableBooking? booking) {
    if (booking == null) return null;
    if (booking.seated && booking.guestName.isNotEmpty) {
      return l10n.tableReservedSeated(booking.guestName);
    }
    return l10n.tableReservedAt(
      DateFormat('HH:mm').format(booking.reservedFor),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final status = table.floorStatus;
    final busy = status == TableFloorStatus.occupied;
    final booked = status == TableFloorStatus.reserved;
    final meta = AppStyle.paraXs.copyWith(color: AppColors.textTertiary);

    // Orders nobody has accepted yet outrank the count of open ones — one
    // pill, never both.
    // A party sat down from a booking is busy before its first order: no
    // count to show yet, and the word stands where the money will be.
    final Widget? badge = !busy
        ? null
        : table.pendingOrdersCount > 0
        ? DsPill(
            label: l10n.tableNewOrders(table.pendingOrdersCount),
            tone: DsTone.info,
            icon: Icons.notifications_active_outlined,
          )
        : table.openOrdersCount > 0
        ? DsPill(label: '${table.openOrdersCount}', tone: DsTone.brand)
        : null;

    // A booking's line: in its violet while it is a hold, in the grey of the
    // rest of the card's metadata once the party is seated and the table is
    // simply taken.
    final seated = table.booking?.seated ?? false;
    // Идущая игра занимает ту же строку и выигрывает её у брони: гость уже
    // сидит, и администратору важнее, сколько натикало, чем на который час
    // стол был записан. Строка на карточке одна — высота карточки общая.
    final timer = table.timer;
    final String? subline = timer != null
        ? timer.prepaidOver
              ? l10n.ttPrepaidOver
              : '${formatClock(timer.secondsAt(since, now()))}'
                    '${timer.running ? '' : ' · ${l10n.ttPaused}'}'
        : booked || seated
        ? _bookingLine(l10n, table.booking)
        : null;
    final sublineColor = timer != null
        ? timer.prepaidOver
              ? AppColors.textError
              : AppColors.textPrimary
        : booked
        ? AppColors.tableBookedText
        : AppColors.textTertiary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // One line of text with the icons inside it, so that when the
            // card is narrow the waiter's name gives way first and nothing
            // spills out of the row.
            Expanded(
              child: BlocBuilder<StaffControlBloc, StaffControlState>(
                builder: (context, staff) => Text.rich(
                  TextSpan(
                    children: [
                      const WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.event_seat_outlined,
                            size: 14,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                      TextSpan(text: '${table.seats}'),
                      const WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpace.s2,
                          ),
                          child: SizedBox(
                            width: 1,
                            height: 12,
                            child: ColoredBox(color: AppColors.borderDefault),
                          ),
                        ),
                      ),
                      const WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.person_outline,
                            size: 14,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                      TextSpan(text: _waiterLabel(l10n, staff)),
                    ],
                  ),
                  style: meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            // Capped, so a long "N new" ellipsizes inside the pill instead
            // of taking the row from the seats and the waiter.
            if (badge != null) ...[
              const SizedBox(width: AppSpace.s2),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 88),
                child: badge,
              ),
            ],
          ],
        ),
        const Spacer(),
        // The figure never loses a digit to an ellipsis; it shrinks instead.
        if (busy && table.isBusy)
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              Money.format(table.dueTotal),
              style: AppStyle.labelLg.copyWith(
                color: AppColors.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              maxLines: 1,
            ),
          )
        else
          // The word, as well as the colour: brick, violet and green alone
          // are no use to whoever cannot tell them apart.
          Text(
            switch (status) {
              TableFloorStatus.occupied => l10n.tableOccupied,
              TableFloorStatus.reserved => l10n.tableReserved,
              TableFloorStatus.free => l10n.tableFree,
            },
            style: AppStyle.labelSm.copyWith(
              color: switch (status) {
                TableFloorStatus.occupied => AppColors.tableBusyText,
                TableFloorStatus.reserved => AppColors.tableBookedText,
                TableFloorStatus.free => AppColors.tableFreeText,
              },
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        if (subline != null)
          Text(
            subline,
            style: meta.copyWith(color: sublineColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}

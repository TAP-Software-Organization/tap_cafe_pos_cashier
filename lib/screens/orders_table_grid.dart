import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/staff_control/staff_control.dart';
import '../blocs/tables_control/tables_control.dart';
import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../utils/colors.dart';
import '../utils/date_locale.dart';
import '../utils/glass_layout.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../providers/order_provider.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import '../widgets/join_tables_drawer.dart';
import '../widgets/orders_type_column.dart';
import '../widgets/reservations_drawer.dart';
import '../widgets/table_status.dart';
import '../utils/table_time_format.dart' show formatClock;

/// Вкладка «Все залы» в ряду залов: не зал, а все они разом, мелкой плиткой.
const String kOrdersAllHalls = '*';

/// Какой зал показан на плане.
///
/// [selected] — что выбрал кассир: id зала, [kOrdersAllHalls] или null, пока
/// он ничего не выбирал. Возвращает зал, а null — когда показаны все залы
/// (или залов нет вовсе). Невыбранное и выбор, которого больше нет (зал
/// удалили), — это первый зал: план открывается на крупных плитках, как на
/// макете. «Все залы» при единственном зале — он сам.
RestaurantHall? floorHallOf(TablesControlState state, String? selected) {
  if (state.halls.isEmpty) return null;
  if (selected == kOrdersAllHalls && state.halls.length > 1) return null;
  return state.halls.where((h) => h.id == selected).firstOrNull ??
      state.halls.first;
}

/// The floor, as the first level of the Orders tab.
///
/// A cashier works by table, not by a flat list of order numbers — they are
/// asked for "the bill on table 4", never for "order #37". Picking a table
/// opens its orders.
///
/// Слева план: ряд залов крупными вкладками со счётчиком, три инструмента
/// (поиск стола, только занятые, соединить) и плитки столов. Справа — колонка
/// типов заказа. Верхней полосы здесь нет: её рисует экран раздела.
class OrdersTableGrid extends StatefulWidget {
  const OrdersTableGrid({
    super.key,
    required this.onTableSelected,
    required this.onOrderTypeSelected,
    required this.onShowAllOrders,
    this.onShowBookings,
    this.onNewOrder,
    this.hallId,
    this.onHallChanged,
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

  /// Брони открываются разделом у того, кто держит экран. Null — шторкой,
  /// как раньше.
  final VoidCallback? onShowBookings;

  /// Красная «Новый заказ» внизу колонки. Null — плитки нет.
  final VoidCallback? onNewOrder;

  /// Выбранный зал, если его держат снаружи (см. [floorHallOf]): план
  /// пересоздаётся каждый раз, когда кассир возвращается от стола, и забыл
  /// бы, на каком зале его оставили. Без [onHallChanged] выбор живёт здесь.
  final String? hallId;
  final ValueChanged<String>? onHallChanged;

  final DateTime Function()? now;

  final void Function(RestaurantTable table, RestaurantHall hall)
  onTableSelected;

  @override
  State<OrdersTableGrid> createState() => _OrdersTableGridState();
}

class _OrdersTableGridState extends State<OrdersTableGrid> {
  String? _ownHall;

  /// Три инструмента над планом. Это взгляд на зал, а не его состояние:
  /// ничего никуда не отправляется, и с уходом с плана всё сбрасывается.
  bool _onlyBusy = false;
  bool _joining = false;
  bool _searching = false;
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    // One small call, for a screen opening before any event has arrived.
    // After that the numbers ride along with the events themselves.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OrderProvider>().loadTableLessCounts();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String? get _selectedHall =>
      widget.onHallChanged != null ? widget.hallId : _ownHall;

  void _pickHall(String id) {
    if (widget.onHallChanged != null) {
      widget.onHallChanged!(id);
    } else {
      setState(() => _ownHall = id);
    }
  }

  /// Reloads the floor and the counts on the table-less cards.
  Future<void> _refresh() async {
    context.read<TablesControlBloc>().add(const TablesControlFetchAll());
    await context.read<OrderProvider>().loadTableLessCounts();
  }

  /// Taken as the cards draw it: a seated booking with no bill yet is busy
  /// here too, or the "Busy" filter would hide a red card.
  static bool _taken(RestaurantTable table) =>
      table.floorStatus == TableFloorStatus.occupied;

  /// Стол открывается тем, чем он для кафе является.
  ///
  /// Стол открывает свой счёт — всегда, и бильярдный тоже. Игра и счёт одно:
  /// старт открывает счёт стола, стоп кладёт в него строку «Время», — и
  /// панель между планом зала и счётом была лишней дверью на этом пути.
  ///
  /// Пока включено «Соединить», нажатие делает то же, что долгое: открывает
  /// шторку соединения для этого стола, и режим на этом кончается.
  void _open(RestaurantTable table, RestaurantHall hall) {
    if (_joining) {
      setState(() => _joining = false);
      showJoinTablesDrawer(context, table: table);
      return;
    }
    widget.onTableSelected(table, hall);
  }

  /// Что из зала показано: всё, пока кассир не попросил иначе.
  ///
  /// «Только занятые» и поиск по названию стола — два инструмента над
  /// планом. Оба выключены, пока их не нажали: зал открывается целиком.
  bool _matches(RestaurantTable table) {
    if (_onlyBusy && !_taken(table)) return false;
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return true;
    return table.name.toLowerCase().contains(query);
  }

  void _section(OrdersSection section) {
    switch (section) {
      case OrdersSection.floor:
        break;
      case OrdersSection.bookings:
        final open = widget.onShowBookings;
        if (open != null) {
          open();
        } else {
          showReservationsDrawer(context);
        }
      case OrdersSection.all:
        widget.onShowAllOrders();
      default:
        widget.onOrderTypeSelected(orderTypeOfSection(section)!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final column = OrdersTypeColumn(
      selected: OrdersSection.floor,
      onSelected: _section,
      onNewOrder: widget.onNewOrder,
    );

    return BlocBuilder<TablesControlBloc, TablesControlState>(
      builder: (context, state) {
        final Widget floor;
        if (state.isLoading && state.halls.isEmpty) {
          floor = const Center(child: CircularProgressIndicator());
        } else {
          floor = _buildFloor(context, state);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: floor),
            const SizedBox(width: AppSpace.g5),
            column,
          ],
        );
      },
    );
  }

  Widget _buildFloor(BuildContext context, TablesControlState state) {
    final l10n = l10nOf(context);
    final layout = GlassLayout.of(context);

    // Merged child tables are served through their parent, so they are not
    // somewhere a bill can be opened.
    List<RestaurantTable> tablesOf(RestaurantHall hall) => state
        .tablesForHall(hall.id)
        .where((t) => t.parentTableId == null)
        .toList();

    final hall = floorHallOf(state, _selectedHall);
    // Стол ищут по всем залам: кассир помнит «седьмой», а не в каком он
    // зале, и поиск в одном выбранном отвечал бы «не найдено» на стол,
    // который стоит за соседней вкладкой.
    final searchingAll = _search.text.trim().isNotEmpty;
    final shown = hall == null || searchingAll ? state.halls : [hall];
    final visible = {
      for (final h in shown) h: tablesOf(h).where(_matches).toList(),
    }..removeWhere((_, tables) => tables.isEmpty);

    final all = floorLoad(state);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: _kToolbarHeight,
          child: Row(
            children: [
              Expanded(
                child: _searching
                    ? _buildSearch(l10n)
                    // Залов ещё нет (новое кафе, пустой ответ бокса) — и
                    // вкладок нет; инструменты остаются на своём месте.
                    : state.halls.isEmpty
                    ? const SizedBox.shrink()
                    : GlassTabs<String>(
                        height: _kToolbarHeight,
                        moreLabel: l10n.glassMore,
                        value: hall?.id ?? kOrdersAllHalls,
                        onChanged: _pickHall,
                        tabs: [
                          if (state.halls.length > 1)
                            GlassTab(
                              value: kOrdersAllHalls,
                              label: l10n.ordersGlassAllHalls,
                              count: '${all.busy} / ${all.total}',
                            ),
                          for (final h in state.halls)
                            GlassTab(
                              value: h.id,
                              label: h.name,
                              count: _load(tablesOf(h)),
                            ),
                        ],
                      ),
              ),
              const SizedBox(width: AppSpace.g3),
              if (!_searching) ...[
                GlassPill(
                  key: const ValueKey('floor-tool-search'),
                  icon: Icons.search,
                  tooltip: l10n.searchTable,
                  height: _kToolbarHeight,
                  onPressed: () => setState(() => _searching = true),
                ),
                const SizedBox(width: AppSpace.g2),
              ],
              GlassPill(
                key: const ValueKey('floor-tool-busy'),
                icon: Icons.check,
                // Подпись — только там, где ей есть место: на узком экране и
                // во «Всех залах» ряд залов длиннее, и инструменты остаются
                // значками с подсказкой.
                label: layout.narrow || hall == null ? null : l10n.filterBusy,
                tooltip: l10n.filterBusy,
                height: _kToolbarHeight,
                selected: _onlyBusy,
                onPressed: () => setState(() => _onlyBusy = !_onlyBusy),
              ),
              const SizedBox(width: AppSpace.g2),
              GlassPill(
                key: const ValueKey('floor-tool-join'),
                icon: Icons.swap_horiz,
                label: layout.narrow || hall == null
                    ? null
                    : l10n.ordersGlassJoin,
                tooltip: l10n.joinTables,
                height: _kToolbarHeight,
                selected: _joining,
                onPressed: () => setState(() => _joining = !_joining),
              ),
            ],
          ),
        ),
        if (_joining)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.g3),
            child: _JoinHint(onCancel: () => setState(() => _joining = false)),
          ),
        const SizedBox(height: AppSpace.g4),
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
                : searchingAll
                ? _buildFound(context, visible)
                : hall == null
                ? _buildAllHalls(context, visible, tablesOf)
                : _buildHall(context, hall, visible[hall]!),
          ),
        ),
        if (hall == null && !searchingAll && visible.isNotEmpty)
          const _Legend(),
      ],
    );
  }

  static String _load(List<RestaurantTable> tables) =>
      '${tables.where(_taken).length} / ${tables.length}';

  Widget _buildSearch(AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => DsSearchField(
              controller: _search,
              hintText: l10n.searchTable,
              width: box.maxWidth.clamp(120, 420),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.g2),
        GlassIconButton(
          icon: Icons.close,
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => setState(() {
            _searching = false;
            _search.clear();
          }),
        ),
      ],
    );
  }

  /// Один зал: крупные плитки, столбцов — сколько велит [GlassLayout].
  Widget _buildHall(
    BuildContext context,
    RestaurantHall hall,
    List<RestaurantTable> tables,
  ) {
    final columns = GlassLayout.of(context).tableColumns;
    return LayoutBuilder(
      builder: (context, box) {
        // Пять рядов на экран, как на макете; на низком окне плитка
        // ужимается до своего предела, и план листается.
        final height = ((box.maxHeight - _kTileGap * 4) / 5).clamp(
          _TableCard.minHeight,
          _TableCard.maxHeight,
        );
        final width = (box.maxWidth - _kTileGap * (columns - 1)) / columns;
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            // Бильярд и обычные столы — две разные работы.
            // На столе, который продаётся только часами, еды
            // не бывает: открывают игру, а счёт за еду идёт
            // на соседний столик. Вперемешку кассир ищет
            // глазами, какой из них какой; группами — нет.
            for (final group in _groups(tables)) ...[
              if (group.label != null) ...[
                _GroupHeader(label: group.label!),
                const SizedBox(height: AppSpace.g3),
              ],
              Wrap(
                spacing: _kTileGap,
                runSpacing: _kTileGap,
                children: [
                  for (final table in group.tables)
                    SizedBox(
                      width: width,
                      height: height,
                      child: _TableCard(
                        table: table,
                        now: widget.now,
                        onTap: () => _open(table, hall),
                        // Held rather than tapped: a tap opens the bill,
                        // which is what this screen is for a hundred times
                        // an evening. Pushing tables together happens once.
                        onHold: () =>
                            showJoinTablesDrawer(context, table: table),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: _kTileGap),
            ],
          ],
        );
      },
    );
  }

  /// Найденные столы из всех залов: крупные плитки, и на каждой сказано, в
  /// каком она зале, — вкладки в это время скрыты строкой поиска.
  Widget _buildFound(
    BuildContext context,
    Map<RestaurantHall, List<RestaurantTable>> visible,
  ) {
    final columns = GlassLayout.of(context).tableColumns;
    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - _kTileGap * (columns - 1)) / columns;
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            Wrap(
              spacing: _kTileGap,
              runSpacing: _kTileGap,
              children: [
                for (final entry in visible.entries)
                  for (final table in entry.value)
                    SizedBox(
                      width: width,
                      height: _TableCard.minHeight,
                      child: _TableCard(
                        table: table,
                        hallName: entry.key.name,
                        now: widget.now,
                        onTap: () => _open(table, entry.key),
                        onHold: () =>
                            showJoinTablesDrawer(context, table: table),
                      ),
                    ),
              ],
            ),
            const SizedBox(height: _kTileGap),
          ],
        );
      },
    );
  }

  /// Все залы разом: мелкая плитка — номер и одна строка под ним, название
  /// зала стоит в том же потоке перед его столами.
  Widget _buildAllHalls(
    BuildContext context,
    Map<RestaurantHall, List<RestaurantTable>> visible,
    List<RestaurantTable> Function(RestaurantHall) tablesOf,
  ) {
    return LayoutBuilder(
      builder: (context, box) {
        const min = 84.0;
        final columns = ((box.maxWidth + _kSmallGap) / (min + _kSmallGap))
            .floor()
            .clamp(3, 16);
        final width = (box.maxWidth - _kSmallGap * (columns - 1)) / columns;
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            Wrap(
              spacing: _kSmallGap,
              runSpacing: _kSmallGap,
              children: [
                for (final entry in visible.entries) ...[
                  SizedBox(
                    width: width,
                    height: _TableCard.smallHeight,
                    child: _HallCell(
                      name: entry.key.name,
                      load: _load(tablesOf(entry.key)),
                      onTap: () => _pickHall(entry.key.id),
                    ),
                  ),
                  for (final table in entry.value)
                    SizedBox(
                      width: width,
                      height: _TableCard.smallHeight,
                      child: _TableCard(
                        table: table,
                        small: true,
                        now: widget.now,
                        onTap: () => _open(table, entry.key),
                        onHold: () =>
                            showJoinTablesDrawer(context, table: table),
                      ),
                    ),
                ],
              ],
            ),
            const SizedBox(height: _kSmallGap),
          ],
        );
      },
    );
  }
}

const double _kToolbarHeight = 56;
const double _kTileGap = 10;
const double _kSmallGap = 6;

/// Подсказка режима «Соединить»: что нажать дальше и как передумать.
class _JoinHint extends StatelessWidget {
  const _JoinHint({required this.onCancel});

  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return GlassSurface(
      level: GlassLevel.strong,
      radius: AppRadius.tile,
      height: AppLayout.touchMin,
      padding: const EdgeInsets.only(left: AppSpace.g6, right: AppSpace.g1),
      child: Row(
        children: [
          const Icon(Icons.swap_horiz, size: 20, color: AppColors.ink),
          const SizedBox(width: AppSpace.g3),
          Expanded(
            child: Text(
              l10n.ordersGlassJoinHint,
              style: AppStyle.label.copyWith(color: AppColors.ink),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          GlassPill(
            label: l10n.cancel,
            tone: GlassPillTone.flat,
            height: 36,
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}

/// Название зала в потоке мелких плиток: перед столами этого зала.
/// Нажатие открывает сам зал — крупными плитками.
class _HallCell extends StatelessWidget {
  const _HallCell({
    required this.name,
    required this.load,
    required this.onTap,
  });

  final String name;
  final String load;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.g1),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: AppStyle.label.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              load,
              style: AppStyle.caption.copyWith(color: AppColors.ink2),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Что значат цвета мелких плиток: на них нет слова, только цвет и число.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    Widget item(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        const SizedBox(width: AppSpace.g2),
        Text(label, style: AppStyle.caption.copyWith(color: AppColors.ink2)),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.g3),
      child: SizedBox(
        height: 24,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              item(AppColors.stateFree, l10n.tableFree),
              const SizedBox(width: AppSpace.g6),
              item(AppColors.stateBusy, l10n.tableOccupied),
              const SizedBox(width: AppSpace.g6),
              item(AppColors.stateGame, l10n.ordersGlassLegendGame),
              const SizedBox(width: AppSpace.g6),
              item(AppColors.stateBooked, l10n.tableReserved),
            ],
          ),
        ),
      ),
    );
  }
}

/// Столы зала, разложенные по тому, как они продаются.
///
/// [label] пустой у зала, где все столы одинаковые: подпись над единственной
/// группой ничего не разделяет, а место занимает.
typedef _TableGroup = ({String? label, List<RestaurantTable> tables});

/// Делит столы зала на те, что продаются только часами, и остальные.
///
/// Часовые идут первыми: в бильярдной это и есть зал, а обычные столики при
/// них — место, куда садятся с едой.
List<_TableGroup> _groups(List<RestaurantTable> tables) {
  final timed = [
    for (final t in tables)
      if (t.timeOnly) t,
  ];
  final plain = [
    for (final t in tables)
      if (!t.timeOnly) t,
  ];

  if (timed.isEmpty || plain.isEmpty) {
    // Зал из одних бильярдных столов или из одних обычных: делить нечего.
    return [(label: null, tables: tables)];
  }
  return [
    (label: _kTimedGroup, tables: timed),
    (label: _kPlainGroup, tables: plain),
  ];
}

/// Подписи групп. Ключи ищутся в словаре по месту вызова — здесь стоят
/// маркеры, которые [_GroupHeader] переводит.
const String _kTimedGroup = 'timed';
const String _kPlainGroup = 'plain';

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final text = label == _kTimedGroup
        ? l10n.tableGroupTimed
        : l10n.tableGroupPlain;

    return Row(
      children: [
        Icon(
          label == _kTimedGroup
              ? Icons.timer_outlined
              : Icons.table_restaurant_outlined,
          size: 16,
          color: AppColors.ink2,
        ),
        const SizedBox(width: AppSpace.g3),
        Text(
          text,
          style: AppStyle.caption.copyWith(
            color: AppColors.ink2,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

/// Как зовут раздел заказов без стола: «Доставка», «С собой», «Персонал».
String tableLessTypeLabel(AppLocalizations l10n, String orderType) =>
    switch (orderType) {
      'DELIVERY' => l10n.orderTypeDelivery,
      'STAFF' => l10n.orderTypeStaff,
      _ => l10n.orderTypeTakeaway,
    };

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
    this.small = false,
    this.hallName,
  });

  final RestaurantTable table;

  /// Зал стола — когда плитка стоит не под своей вкладкой (поиск по всем
  /// залам). Тогда верхняя строка называет зал.
  final String? hallName;

  /// Для тестов: «сейчас» часов стола.
  final DateTime Function()? now;
  final VoidCallback onTap;
  final VoidCallback onHold;

  /// Мелкая плитка «Всех залов»: номер и одна строка под ним.
  final bool small;

  /// One height for every card, so the rows of the grid line up whatever a
  /// card has to say. Высоту задаёт сетка: пять рядов на экран, в этих
  /// пределах.
  static const double minHeight = 104;
  static const double maxHeight = 132;
  static const double smallHeight = 52;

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
    final radius = BorderRadius.circular(
      widget.small ? AppRadius.inner : AppRadius.tile,
    );
    final colors = tableTileColors(table);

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
        child: DecoratedBox(
          // Тень отдельной коробкой снаружи: в украшении самой плитки она
          // легла бы поверх заливки и посерила белое.
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: widget.small ? null : AppShadow.inset,
          ),
          child: Material(
            // Плотное стекло без размытия: плиток на экране десятки, и
            // размытие под каждой — это кадры, которых у кассы нет.
            color: widget.small ? colors.tint : AppColors.glassFallback,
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
                  : widget.small
                  ? BorderSide.none
                  : const BorderSide(color: AppColors.glassEdge),
            ),
            child: Stack(
              children: [
                if (widget.small)
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.g3,
                        vertical: AppSpace.g1,
                      ),
                      child: _SmallTable(
                        table: table,
                        colors: colors,
                        since: _since,
                        now: _now,
                      ),
                    ),
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ColoredBox(
                          color: colors.tint,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s2,
                              vertical: AppSpace.s3,
                            ),
                            child: _TableNumber(table: table, colors: colors),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpace.s3),
                          child: _TableDetails(
                            table: table,
                            hallName: widget.hallName,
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
    );
  }
}

/// Цвета плитки стола. Стол, на котором идёт время, — бирюзовый, какого бы
/// статуса он ни был: игру кассир ищет глазами чаще, чем счёт. Остальные —
/// по статусу, как их красит [tableStatusColors].
TableStatusColors tableTileColors(RestaurantTable table) => table.timer != null
    ? (
        tint: AppColors.stateGame,
        strong: AppColors.stateGameInk,
        label: AppColors.stateGameInk,
      )
    : tableStatusColors(table.floorStatus);

/// Мелкая плитка «Всех залов»: номер стола и одна строка под ним — сумма у
/// занятого, часы у играющего, час брони у записанного. У свободного стола
/// строки нет: зелёный цвет уже всё сказал.
class _SmallTable extends StatelessWidget {
  const _SmallTable({
    required this.table,
    required this.colors,
    required this.since,
    required this.now,
  });

  final RestaurantTable table;
  final TableStatusColors colors;
  final DateTime since;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final name = table.name.trim();
    final timer = table.timer;
    final booking = table.booking;
    // Пауза — значком, а не словом: в плитку 84 px «1:15:00 · Пауза»
    // помещалось только мелким, нечитаемым шрифтом.
    final paused = timer != null && !timer.prepaidOver && !timer.running;
    final String? line = timer != null
        ? timer.prepaidOver
              ? l10n.ttPrepaidOver
              : formatClock(timer.secondsAt(since, now()))
        : table.floorStatus == TableFloorStatus.occupied && table.isBusy
        ? Money.amount(table.dueTotal)
        : table.floorStatus == TableFloorStatus.reserved && booking != null
        ? cashierDateFormat('HH:mm').format(booking.reservedFor)
        : null;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            splitTableName(name)?.number ?? (name.isEmpty ? '—' : name),
            style: AppStyle.sum.copyWith(
              color: colors.strong,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
            maxLines: 1,
          ),
        ),
        if (line != null)
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (paused)
                  Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Icon(
                      Icons.pause,
                      size: 14,
                      color: colors.label,
                      semanticLabel: l10n.ttPaused,
                    ),
                  ),
                Text(
                  line,
                  style: AppStyle.caption.copyWith(
                    color: colors.label,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                  maxLines: 1,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The left third of a table card: the number, the word above it, and the
/// tables a banquet swallowed below it.
class _TableNumber extends StatelessWidget {
  const _TableNumber({required this.table, required this.colors});

  final RestaurantTable table;
  final TableStatusColors colors;

  @override
  Widget build(BuildContext context) {
    final parts = splitTableName(table.name);
    // «СТОЛ» над номером — слово из названия, а у стола, названного одним
    // числом, общее: на макете оно стоит над каждым номером.
    final word = parts == null
        ? null
        : parts.label.isNotEmpty
        ? parts.label
        : l10nOf(context).ordersGlassTable;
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
                if (word != null) ...[
                  // The darker tone: the status colour itself is under 4.5:1
                  // on its tint, which small text needs.
                  Text(
                    word.toUpperCase(),
                    style: AppStyle.tag.copyWith(
                      color: colors.label,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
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
                      style: AppStyle.tableNumber.copyWith(
                        color: colors.strong,
                        height: 1.0,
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
    this.hallName,
    required this.since,
    required this.now,
  });

  final RestaurantTable table;
  final String? hallName;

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
      cashierDateFormat('HH:mm').format(booking.reservedFor),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final status = table.floorStatus;
    final busy = status == TableFloorStatus.occupied;
    final booked = status == TableFloorStatus.reserved;
    final meta = AppStyle.caption.copyWith(color: AppColors.textTertiary);

    // Orders nobody has accepted yet outrank the count of open ones — one
    // pill, never both.
    // A party sat down from a booking is busy before its first order: no
    // count to show yet, and the word stands where the money will be.
    //
    // «N новых» — красной фишкой под суммой, как на макете: это то, что ждёт
    // человека прямо сейчас. Число открытых счетов — тихой, в строке сверху.
    final pending = busy && table.pendingOrdersCount > 0;
    // Один счёт у занятого стола подразумевается сам — о нём говорит сумма;
    // фишка появляется, когда счетов несколько.
    final Widget? badge = busy && !pending && table.openOrdersCount > 1
        ? GlassChip(
            label: '${table.openOrdersCount}',
            kind: GlassChipKind.soft,
            icon: Icons.receipt_long_outlined,
          )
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
            // У свободного стола без официанта сказать про официанта нечего:
            // остаётся «4 места», как на макете. Иначе — места и официант.
            if (hallName != null)
              Expanded(
                child: Text(
                  '$hallName · ${l10n.seatsCount(table.seats)}',
                  style: meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            else if (!busy && table.assignedWaiterIds.isEmpty)
              Expanded(
                child: Text(
                  l10n.seatsCount(table.seats),
                  style: meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            else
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
                constraints: const BoxConstraints(maxWidth: 64),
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
              style: AppStyle.sum.copyWith(color: AppColors.ink, fontSize: 20),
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
            style: AppStyle.body.copyWith(
              fontWeight: FontWeight.w800,
              color: switch (status) {
                TableFloorStatus.occupied => AppColors.tableBusyText,
                TableFloorStatus.reserved => AppColors.tableBookedText,
                TableFloorStatus.free => AppColors.tableFreeText,
              },
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        // Фишка и строка под суммой делят один ряд: высота плитки общая, и
        // вторая строка в ней не поместилась бы на низком окне.
        if (subline != null || pending)
          Row(
            children: [
              if (pending)
                Flexible(
                  // Ужимается целиком, а не теряет буквы: «12 новых» в узкой
                  // плитке должно остаться числом.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: GlassChip(
                      label: l10n.tableNewOrders(table.pendingOrdersCount),
                      kind: GlassChipKind.brand,
                    ),
                  ),
                ),
              if (pending && subline != null)
                const SizedBox(width: AppSpace.g2),
              if (subline != null && timer != null)
                // Часы стола — бирюзовой фишкой, как на макете; кончилось
                // оплаченное время — красной.
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: GlassChip(
                      label: subline,
                      kind: timer.prepaidOver
                          ? GlassChipKind.tint
                          : GlassChipKind.time,
                      icon: Icons.timer_outlined,
                    ),
                  ),
                )
              else if (subline != null)
                Flexible(
                  child: Text(
                    subline,
                    style: meta.copyWith(color: sublineColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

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
import '../services/orders_api_service.dart';
import '../utils/api_error_message.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/delivery_stage.dart';
import '../widgets/pos_order_card.dart';
import '../utils/money.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import '../widgets/side_scroll.dart';
import 'orders_table_grid.dart';
import 'table_time/order_games_panel.dart';
import 'table_time/table_game_strip.dart';
import '../models/table_time.dart';
import '../services/table_time_api_service.dart';
import '../models/models.dart';

/// Номер, набранный так, как его произносят, против номера, как он хранится.
///
/// В базе телефон лежит сплошняком — `+99365289020`, — а кассир повторяет за
/// гостем «65 28-90-20». Поиск по подстроке такое не находит, и экран
/// отвечает «ничего не найдено» на верный номер.
///
/// Если набрано похожее на телефон, пробелы, скобки и чёрточки убираются.
/// Всё остальное — название блюда, имя, комментарий — уходит как есть:
/// в «Чи-борек» чёрточка часть слова, а не разделитель цифр.
///
/// «#12» и «№ 12» — номер заказа так, как он написан на чеке: знак
/// отбрасывается, и в поиск уходит число. Бокс сам понимает короткий номер:
/// 1…100 находит 12, 112, 212… (живые первыми), больше 100 — точный номер.
String normalizeOrderQuery(String raw) {
  final query = raw.trim();
  final numbered = _numberSign.firstMatch(query);
  if (numbered != null) return numbered.group(1)!;
  if (query.isEmpty || !_phoneish.hasMatch(query)) return query;
  return query.replaceAll(RegExp(r'[\s()-]'), '');
}

final RegExp _phoneish = RegExp(r'^[\d\s()+-]+$');
final RegExp _numberSign = RegExp(r'^[#№]\s*(\d+)$');

/// Ширина боковой панели игры на часовом столе.
///
/// Кнопка «Гость уходит» с иконкой — самая широкая вещь внутри; уже этого
/// подпись переносится на вторую строку и столбик начинает прыгать.
const double _kGamePanelWidth = 320;

class OrdersControlTabScreen extends StatefulWidget {
  const OrdersControlTabScreen({
    super.key,
    this.onNewOrder,
    this.onNewTableOrder,
    this.onNewTableBill,
    this.ordersApi,
    this.tableTimeApi,
  });

  /// Кассир просит новый заказ без стола: `DELIVERY`, `TAKEAWAY` или `STAFF`.
  ///
  /// Ведёт наружу, в дашборд: корзина и переключение вкладок живут там, а
  /// этот экран сидит внутри вкладки «Заказы» и до них не дотягивается.
  final void Function(String orderType)? onNewOrder;

  /// То же, но для стола, на который кассир уже смотрит.
  ///
  /// Со стола заказ начинали из меню: уйти в «Меню», положить блюдо,
  /// открыть корзину, выбрать в ней стол из списка — и всё это, стоя у
  /// стола, который на экране уже открыт.
  final void Function(RestaurantTable table)? onNewTableOrder;

  /// Новый счёт за занятым столом: сели другие гости.
  final void Function(RestaurantTable table)? onNewTableBill;

  final OrdersApiService? ordersApi;

  /// Доска времени столов. Подменяется в тестах — иначе полоса игры лезет в
  /// сеть по-настоящему и рисует пустоту вместо часов.
  final TableTimeApiService? tableTimeApi;

  @override
  State<OrdersControlTabScreen> createState() => _OrdersControlTabScreenState();
}

class _OrdersControlTabScreenState extends State<OrdersControlTabScreen> {
  /// Null shows the floor; a table shows that table's bills. The Orders tab is
  /// two levels because a cashier is asked for "the bill on table 4", never
  /// for an order number.
  RestaurantTable? _table;

  /// Сеансы игры по счетам этого стола. Пусто у стола, который часами не
  /// торгуется: лишнего запроса на каждый открытый счёт в обычном кафе быть
  /// не должно.
  Map<String, List<TablePastSession>> _games = const {};

  /// Растёт, когда игру тронули на этом экране: полоса стола и плашки счетов
  /// показывают одну и ту же игру и перечитывают её вместе.
  int _gamesSeq = 0;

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

  /// The delivery list's "Не доставлены" chip. A failed run is the run's
  /// status, not the order's — the order goes back to READY — so this is
  /// picked out here, from the live list, rather than asked of the server.
  bool _onlyFailed = false;

  /// The delivery list's «Оплачено курьером» chip: live deliveries the
  /// courier has already paid for at pickup. They leave the «Открытые» list
  /// and sit here, where the cashier closes them all at once.
  bool _onlyCourierPaid = false;

  /// «Закрыть все заказы» is running.
  bool _closingAll = false;

  /// Delivery orders this screen has already asked the runs of, so a list
  /// that rebuilds on every event does not ask again each time.
  final Set<String> _runsAsked = {};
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

  /// Which cards the cashier has opened, by order id rather than by
  /// position: the list reorders itself whenever an order moves, and a set
  /// keyed on position would open whichever order happened to slide into
  /// that row. Lives here rather than in the card because the list rebuilds
  /// on every realtime event and would otherwise forget everything.
  ///
  /// Закрытые по умолчанию. Раскрытая карточка — это блюда, деньги и
  /// кнопки; в смене их два десятка, и список превращался в простыню, по
  /// которой надо прокручивать, чтобы увидеть следующий заказ. Свёрнутая
  /// всё равно называет номер, стол, время и состояние — всё, по чему
  /// заказ ищут глазами. Открывают тот, с которым собираются работать.
  final Set<String> _expanded = {};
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
      final asked = normalizeOrderQuery(query);
      provider.setSearch(asked.isEmpty ? null : asked);
    });
  }

  void _openTable(RestaurantTable table, RestaurantHall hall) {
    setState(() {
      _table = table;
      _hall = hall;
      _showingType = null;
      _showingAll = false;
      // Стол открывается на живых: закрытый счёт рядом с живым кассиры
      // путали (Расул, 8 дек 2026). Старые — через даты или «Все заказы».
      _status = kOrdersLive;
      _dateFrom = null;
      _dateTo = null;
      _searchController.clear();
    });
    context.read<OrderProvider>().showTable(table.id, status: kOrdersLive);
    _loadGames(table);
  }

  /// Игры стола, разложенные по счетам. Один заказ — одна игра, но если счёт
  /// не закрыли, в нём их несколько, и карточка покажет обе.
  Future<void> _loadGames(RestaurantTable table) async {
    if (!table.sellsTime && table.timer == null) {
      if (_games.isNotEmpty) setState(() => _games = const {});
      return;
    }
    try {
      final rows = await TableTimeApiService.instance.history(
        table.id,
        limit: 50,
      );
      if (!mounted || _table?.id != table.id) return;
      final byOrder = <String, List<TablePastSession>>{};
      for (final row in rows) {
        final id = row.orderId;
        if (id != null) byOrder.putIfAbsent(id, () => []).add(row);
      }
      setState(() => _games = byOrder);
    } catch (_) {
      // Счёт важнее истории: не показали игру — не повод прятать деньги.
    }
  }

  void _onGameChanged() {
    if (!mounted) return;
    context.read<TablesControlBloc>().add(const TablesControlFetchAll());
    context.read<OrderProvider>().refreshOrders();
    final table = _table;
    if (table != null) _loadGames(table);
    setState(() => _gamesSeq++);
  }

  /// Полоса игры перечитывается и тогда, когда игру начали не с неё — с
  /// отправкой заказа, — и когда у стола появился второй счёт.
  String _stripKey() {
    final id = _table!.id;
    final timer = context
        .watch<TablesControlBloc>()
        .state
        .tables
        .where((t) => t.id == id)
        .firstOrNull
        ?.timer;
    return [
      timer?.id,
      timer?.orderId,
      for (final order in context.watch<OrderProvider>().orders)
        if (order.tableId == id && !order.isSettled) order.id,
    ].join(' ');
  }

  /// Игры счёта в его карточке — или ничего.
  ///
  /// Продаёт ли кафе время, видно по столам: бокс отдаёт цену часа только
  /// там, где платформа это включила. В обычном кафе нет ни плашки, ни
  /// запроса за ней.
  Widget? _gameFor(PosOrder order) {
    final id = order.id;
    if (order.tableId == null) return null;
    final tables = context.read<TablesControlBloc>().state.tables;
    if (!tables.any((t) => t.sellsTime || t.timer != null)) return null;
    final table = _table;
    return OrderGamesPanel(
      key: ValueKey('games-$id'),
      orderId: id,
      live: !order.isSettled,
      sessions: _games[id] ?? const [],
      orders: widget.ordersApi,
      stripTableId: table != null && (table.sellsTime || table.timer != null)
          ? table.id
          : null,
      refreshKey: (
        _gamesSeq,
        order.updatedAt,
        tables.where((t) => t.id == order.tableId).firstOrNull?.timer?.id,
      ),
      priceOf: (tableId) =>
          tables.where((t) => t.id == tableId).firstOrNull?.pricePerHour,
      onChanged: _onGameChanged,
    );
  }

  /// Delivery and takeaway sit on no table, so they are opened by type.
  ///
  /// The delivery pile opens on the ones still going: it used to open on
  /// everything ever delivered or cancelled, mixed in with the live ones.
  ///
  /// «С собой» и «Персонал» — тоже (8 дек 2026): доделанные заказы в
  /// рабочем списке кассиры путали с живыми. Они — под своими фильтрами.
  void _openOrderType(String orderType) {
    const status = kOrdersLive;
    setState(() {
      _table = null;
      _hall = null;
      _showingType = orderType;
      _showingAll = false;
      _status = status;
      _onlyFailed = false;
      _onlyCourierPaid = false;
      _searchController.clear();
    });
    context.read<OrderProvider>().showOrderType(orderType, status: status);
  }

  /// Off the floor plan and into everything the branch has open.
  ///
  /// `showTable(null)` is already "the whole branch, no filters" — the list
  /// has always been able to show this, there was simply no way to ask for
  /// it. Only the screen had to learn a third thing to be.
  ///
  /// Единственный экран, где видно не только сегодняшнее: за октябрьским
  /// счётом приходят сюда, а не на стол, где он мешал бы живым.
  void _openAllOrders() {
    setState(() {
      _table = null;
      _hall = null;
      _showingType = null;
      _showingAll = true;
      _status = null;
      _searchController.clear();
    });
    context.read<OrderProvider>().showTable(null, settledToday: false);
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
    // Перечитать зал, а не показать тот, что был при входе в раздел.
    //
    // Столы загружались один раз, при открытии «Заказов», и дальше менялись
    // только от оповещений. Пропустил оповещение — например, планшет на
    // минуту потерял сеть — и зал врал до самого выхода из раздела:
    // занятый стол показывался свободным, и гостя сажали к гостю.
    //
    // Возврат к залу — ровно тот момент, когда на него смотрят, и ровно
    // один запрос.
    context.read<TablesControlBloc>().add(const TablesControlFetchAll());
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
      } else if (orderId != null) {
        // An order on no table and of no pile of its own — a bill split off a
        // table. «Все заказы» is the one list that holds it.
        _openAllOrders();
      }

      // Открываем тот заказ, к которому человека привели: подсветка гаснет
      // через шесть секунд, а карточка должна остаться открытой — за ней
      // сюда и шли.
      setState(() {
        _focusedOrderId = orderId;
        if (orderId != null) _expanded.add(orderId);
      });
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

    final body = Column(
      // Шапку растягиваем по ширине: без этого строка меряется по своему
      // содержимому, и всё, что в ней гибкое — фильтры, поиск, — получает
      // не остаток экрана, а крохи, а кнопка справа встаёт посреди пустоты.
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_showingAll)
          _buildAllHeader()
        else if (_showingType != null)
          _buildTypeHeader()
        else ...[
          _buildTableHeader(),
          // Игра идёт в этом же счёте: старт открыл его, стоп положит в
          // него строку «Время». Спрашиваем доску только там, где стол
          // продаётся часами: в обычном кафе полоса не нужна, и лишнего
          // запроса на каждый открытый счёт тоже.
          //
          // На столе, который продаётся только часами, она же уходит вбок —
          // см. _gameAside ниже.
          if ((_table!.sellsTime || _table!.timer != null) && !_gameAside)
            TableGameStrip(
              tableId: _table!.id,
              api: widget.tableTimeApi,
              orders: widget.ordersApi,
              refreshKey: (_gamesSeq, _stripKey()),
              onChanged: _onGameChanged,
            ),
          _buildBillsStrip(),
        ],
        Expanded(
          child: _withGameAside(
            Consumer<OrderProvider>(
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

                if (_showingType == 'DELIVERY') {
                  return BlocBuilder<CouriersBloc, CouriersState>(
                    builder: (context, couriers) =>
                        _buildOrderList(provider, couriers),
                  );
                }
                return _buildOrderList(provider, null);
              },
            ),
          ),
        ),
      ],
    );

    return body;
  }

  /// Бильярдный стол: игра сбоку от карточек счёта.
  ///
  /// Полосой сверху кнопки «Стоп», «Гость уходит», «Партия» занимали две
  /// строки над счётом и съедали его первые карточки — а на часовом столе
  /// кассир за вечер жмёт их чаще, чем смотрит строки. Сбоку они стоят
  /// столбиком и никуда не уезжают, пока счёт листают (Расул, 19 дек 2026).
  ///
  /// Начинается панель там же, где первая карточка: шапка стола и полоса
  /// счетов идут во всю ширину над обеими колонками — они про стол целиком,
  /// а не про одну из них.
  Widget _withGameAside(Widget bills) {
    if (!_gameAside) return bills;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: bills),
        SizedBox(
          width: _kGamePanelWidth,
          // Кнопок на играющем столе набирается на полэкрана, а планшет
          // кассира бывает и в альбомной ладони: панель листается своей
          // прокруткой, не утаскивая за собой счёт.
          child: SingleChildScrollView(
            child: TableGameStrip(
              tableId: _table!.id,
              api: widget.tableTimeApi,
              orders: widget.ordersApi,
              refreshKey: (_gamesSeq, _stripKey()),
              onChanged: _onGameChanged,
            ),
          ),
        ),
      ],
    );
  }

  /// Панель игры стоит сбоку, а не полосой над счётом.
  ///
  /// Только там, где стол продаётся одними часами: в караоке-комнате, где
  /// время продают и едят там же, счёт длинный и место под него дороже.
  bool get _gameAside =>
      _table != null &&
      _table!.timeOnly &&
      (_table!.sellsTime || _table!.timer != null);

  /// The delivery list as the cashier needs it: the most urgent first —
  /// failed runs, couriers gone without paying, couriers waiting to pay — and
  /// only what the chip asks for. A page of live deliveries is shorter than a
  /// page, so sorting it here is enough.
  ///
  /// Every delivery's run is asked for up front: a card folded or scrolled
  /// out of sight still has to sort and filter by it.
  List<PosOrder> _deliveryOrders(List<PosOrder> orders, CouriersState runs) {
    final unasked = [
      for (final order in orders)
        if (isCourierPrepayDelivery(order) &&
            !runs.knows(order.id) &&
            _runsAsked.add(order.id))
          order.id,
    ];
    if (unasked.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final bloc = context.read<CouriersBloc>();
        for (final id in unasked) {
          bloc.add(CouriersLoadForOrder(id));
        }
      });
    }

    DeliveryStage? stageOf(PosOrder order) =>
        deliveryStage(order, runs.deliveryFor(order.id));

    if (_onlyFailed) {
      return [
        for (final order in orders)
          if (stageOf(order) == DeliveryStage.failed) order,
      ];
    }
    if (_status != kOrdersLive) return orders;

    final split = splitCourierPaid(orders, runs.deliveryFor);
    if (_onlyCourierPaid) return split.courierPaid;

    // A box that does not send courierDue gets no stage, and its list stays
    // exactly as the server ordered it.
    final indexed = [
      for (var i = 0; i < split.open.length; i++)
        (order: split.open[i], stage: stageOf(split.open[i]), at: i),
    ].where((e) => e.stage?.isActive ?? true).toList();
    indexed.sort((a, b) {
      final byUrgency =
          (a.stage?.urgency ?? DeliveryStage.noCourier.urgency) -
          (b.stage?.urgency ?? DeliveryStage.noCourier.urgency);
      return byUrgency != 0 ? byUrgency : a.at - b.at;
    });
    return [for (final e in indexed) e.order];
  }

  Widget _buildOrderList(OrderProvider provider, CouriersState? runs) {
    final orders = runs == null
        ? provider.orders
        : _deliveryOrders(provider.orders, runs);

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
        if (runs != null && _onlyCourierPaid) _buildCourierPaidHeader(orders),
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
                  game: _gameFor(order),
                  expanded: id == null || _expanded.contains(id),
                  onToggleExpanded: id == null
                      ? null
                      : () => setState(
                          () => _expanded.contains(id)
                              ? _expanded.remove(id)
                              : _expanded.add(id),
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
          SideScroll(
            builder: (context, controller) => SingleChildScrollView(
              controller: controller,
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
    final isDelivery = _showingType == 'DELIVERY';

    // Новый заказ начинают отсюда, а не из меню.
    //
    // Телефон звонит, когда кассир смотрит на доставки, и до этой кнопки
    // дорога была такая: уйти в меню, положить блюдо, открыть корзину,
    // переключить в ней тип. Четыре шага, из которых три — не про заказ.
    final canCreate =
        context.watch<AuthProvider>().user?.canCreateOrders ?? false;
    final onNewOrder = widget.onNewOrder;

    Widget summary(int active) => Text(
      l10n.deliveryOrdersSummary(active),
      style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    // Всё в одну строку: кнопки, название, фильтры.
    //
    // Фильтры стояли под шапкой второй полосой и съедали высоту у самих
    // заказов, а «К столам» и «Новый заказ» носили подписи, которые кассир
    // прочитал один раз в жизни. Стрелка и плюс говорят то же самое и
    // оставляют место под список.
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s5,
        AppSpace.s3,
        AppSpace.s5,
        AppSpace.s3,
      ),
      child: Row(
        children: [
          DsIconButton(
            icon: Icons.arrow_back,
            tooltip: l10n.backToTables,
            onPressed: _backToTables,
          ),
          const SizedBox(width: AppSpace.s2),
          // Ширина с потолком, а не Flexible: Flexible тоже гибкий, и
          // свободное место он делит с фильтрами пополам — половина строки
          // уходила в пустоту за названием, а фильтры жались и обрезались.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tableLessTypeLabel(l10n, _showingType ?? 'TAKEAWAY'),
                  style: AppStyle.labelMd.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                // Доставленный заказ уже не в работе, даже пока бокс его не
                // закрыл — об этом говорит его стадия.
                if (isDelivery)
                  BlocBuilder<CouriersBloc, CouriersState>(
                    builder: (context, runs) => summary(
                      orders.where((o) {
                        final stage = deliveryStage(o, runs.deliveryFor(o.id));
                        return stage?.isActive ?? _isLiveLegacy(o);
                      }).length,
                    ),
                  )
                else
                  summary(orders.where(_isLiveLegacy).length),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s4),
          if (isDelivery)
            Expanded(
              // Слева направо, как читают: выбранный фильтр по умолчанию —
              // «Открытые», он первый, и прокрутка к концу прятала именно
              // его.
              child: SideScroll(
                builder: (context, controller) => SingleChildScrollView(
                  controller: controller,
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (status, failed, paid, label)
                          in <(String?, bool, bool, String)>[
                            (kOrdersLive, false, false, l10n.ordersFilterLive),
                            (
                              kOrdersLive,
                              false,
                              true,
                              l10n.deliveryFilterCourierPaid,
                            ),
                            (
                              kOrdersLive,
                              true,
                              false,
                              l10n.deliveryFilterFailed,
                            ),
                            (
                              'CLOSED',
                              false,
                              false,
                              l10n.deliveryFilterDelivered,
                            ),
                            (
                              'CANCELLED',
                              false,
                              false,
                              l10n.orderStatusCancelled,
                            ),
                            // «Все» убран (8 дек 2026): рабочий список
                            // доделанных не показывает, а для них есть
                            // «Доставлены» и «Отменённые».
                          ]) ...[
                        DsChoiceChip(
                          key: paid
                              ? const ValueKey('delivery-chip-courier-paid')
                              : null,
                          label: label,
                          compact: true,
                          selected:
                              _status == status &&
                              _onlyFailed == failed &&
                              _onlyCourierPaid == paid,
                          onTap: () => _pickDeliveryChip(
                            status,
                            failed,
                            courierPaid: paid,
                          ),
                        ),
                        const SizedBox(width: AppSpace.s2),
                      ],
                    ],
                  ),
                ),
              ),
            )
          else
            // «С собой» и «Персонал»: открытые по умолчанию, закрытые и
            // отменённые — сегодняшние, под своим фильтром.
            Expanded(
              child: SideScroll(
                builder: (context, controller) => SingleChildScrollView(
                  controller: controller,
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (status, label) in <(String, String)>[
                        (kOrdersLive, l10n.ordersFilterLive),
                        ('CLOSED', l10n.orderStatusClosed),
                        ('CANCELLED', l10n.orderStatusCancelled),
                      ]) ...[
                        DsChoiceChip(
                          key: ValueKey('type-chip-$status'),
                          label: label,
                          compact: true,
                          selected: _status == status,
                          onTap: () => _pickStatus(status),
                        ),
                        const SizedBox(width: AppSpace.s2),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          // Поиск по телефону. У доставки и «с собой» стола нет, и найти
          // заказ можно было только глазами по списку: гость звонит и
          // называет свой номер, а не номер заказа.
          const SizedBox(width: AppSpace.s2),
          DsSearchField(
            controller: _searchController,
            hintText: l10n.searchPhoneOrOrder,
            width: 220,
            onChanged: _onSearchChanged,
          ),
          if (canCreate && onNewOrder != null) ...[
            const SizedBox(width: AppSpace.s2),
            _NewOrderButton(onPressed: () => onNewOrder(_showingType!)),
          ],
        ],
      ),
    );
  }

  /// The head of the «Оплачено курьером» list: how many, for how much, and
  /// «Закрыть все заказы».
  Widget _buildCourierPaidHeader(List<PosOrder> paid) {
    final l10n = l10nOf(context);
    final user = context.watch<AuthProvider>().user;
    // Whoever may press "Delivered" on one of them may press it on all.
    final allowed =
        (user?.canCapturePayments ?? false) ||
        (user?.canAssignDeliveries ?? false);
    final sum = paid.fold<double>(
      0,
      (s, o) => s + DeliveryMoney.of(o).paidByCourier,
    );
    return Container(
      key: const ValueKey('courier-paid-header'),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s6,
        AppSpace.s3,
        AppSpace.s6,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.courierPaidListSummary(paid.length, Money.format(sum)),
              style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          DsButton.primary(
            key: const ValueKey('courier-paid-close-all'),
            label: l10n.closeAllOrders,
            size: DsButtonSize.sm,
            busy: _closingAll,
            onPressed: allowed && !_closingAll
                ? () => _closeAllCourierPaid(paid, sum)
                : null,
          ),
        ],
      ),
    );
  }

  /// Every order on the «Оплачено курьером» list goes delivered and closes.
  ///
  /// The courier's money is already on the till, so this takes none: it is
  /// the single "Delivered" button pressed for each in turn, and the box
  /// closes a paid order as it marks it delivered. One the box refuses is
  /// named at the end; the rest go through regardless.
  Future<void> _closeAllCourierPaid(List<PosOrder> paid, double sum) async {
    if (paid.isEmpty) return;
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    final couriers = context.read<CouriersBloc>();
    final batch = List<PosOrder>.of(paid);

    final ok = await showConfirmDialog(
      context: context,
      title: l10n.closeAllConfirmTitle(batch.length),
      message: l10n.closeAllConfirmBody(Money.format(sum)),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.closeAllOrders,
    );
    if (ok != true || !mounted) return;

    setState(() => _closingAll = true);
    final result = await orders.markDeliveredMany(batch);
    for (final order in batch) {
      couriers.add(CouriersLoadForOrder(order.id, force: true));
    }
    if (!mounted) return;
    setState(() => _closingAll = false);

    String reason(Object error) => error is ApiRefusal
        ? error.message
        : error is BoxTooOld
        ? l10n.markDeliveredNeedsBoxUpdate
        : l10n.moneyNotSaved;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('courier-paid-close-all-result'),
        title: Text(l10n.closeAllResult(result.closed)),
        content: result.failed.isEmpty
            ? null
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.closeAllFailed(result.failed.length)),
                  const SizedBox(height: AppSpace.s2),
                  for (final f in result.failed)
                    Text(
                      '№${f.order.orderNumber} — ${reason(f.error)}',
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textError,
                      ),
                    ),
                ],
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  /// Still going, by the order status alone — what the type list always
  /// counted, and still counts for takeaway and for an older box.
  static bool _isLiveLegacy(PosOrder order) =>
      !const {'CLOSED', 'CANCELLED'}.contains(order.orderStatus.toUpperCase());

  /// "Доставлены" asks the server for CLOSED: a delivery only closes once it
  /// is delivered and paid for, and one delivered but unpaid is still live.
  void _pickDeliveryChip(
    String? status,
    bool onlyFailed, {
    bool courierPaid = false,
  }) {
    if (_status == status &&
        _onlyFailed == onlyFailed &&
        _onlyCourierPaid == courierPaid) {
      return;
    }
    final refetch = _status != status;
    setState(() {
      _status = status;
      _onlyFailed = onlyFailed;
      _onlyCourierPaid = courierPaid;
    });
    if (refetch) context.read<OrderProvider>().setStatusFilter(status);
  }

  Widget _buildTableHeader() {
    final l10n = l10nOf(context);
    final table = _table!;
    final canCreate =
        context.watch<AuthProvider>().user?.canCreateOrders ?? false;
    final onNewTableOrder = widget.onNewTableOrder;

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
          // Живые счета стола и то, что он заказывал сегодня.
          //
          // Открывается стол по-прежнему на живых: закрытый счёт рядом с
          // живым кассиры путали (Расул, 8 дек 2026). Но «что за этим столом
          // брали сегодня» спрашивают каждый день, а ответ лежал за кнопкой
          // дат — то есть нигде. Теперь это один тап, и он никуда не уводит:
          // тот же список, тот же стол, просто с доделанными счетами.
          DsChoiceChip(
            label: l10n.ordersFilterLive,
            compact: true,
            selected: _status == kOrdersLive && !hasRange,
            onTap: _clearDateRange,
          ),
          const SizedBox(width: AppSpace.s2),
          DsChoiceChip(
            label: l10n.periodToday,
            compact: true,
            selected: _isTodayAtTable,
            onTap: _showTodayAtTable,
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
          // Тот же плюс, что у доставки и «с собой», и по той же причине:
          // кассир стоит там, где начинается заказ. У занятого стола он не
          // заводит второй счёт — бокс кладёт блюда на открытый, отдельным
          // кругом, как и бывает со вторым подходом к столу.
          // На бильярдном столе еды не бывает: он продаётся часами, а гости
          // едят за соседним столиком — своим счётом и своим чеком (Расул,
          // 16 дек 2026). Бокс такой заказ всё равно откажется принять, и
          // кнопка, отвечающая отказом, хуже кнопки, которой нет.
          if (canCreate && onNewTableOrder != null && !table.timeOnly) ...[
            const SizedBox(width: AppSpace.s2),
            _NewOrderButton(onPressed: () => onNewTableOrder(table)),
          ],
        ],
      ),
    );
  }

  /// Все открытые счета стола одной строкой: номер, сумма, просили ли счёт.
  ///
  /// За одним столом бывает несколько счетов, а карточки ниже — в полэкрана
  /// каждая: второй счёт уходил под сгиб, и его не замечали. Здесь видны все
  /// сразу, нажатие открывает нужный, и здесь же заводят новый.
  Widget _buildBillsStrip() {
    final l10n = l10nOf(context);
    final table = _table!;
    final bills = [
      for (final order in context.watch<OrderProvider>().orders)
        if (order.tableId == table.id && !order.isSettled) order,
    ];
    if (bills.isEmpty) return const SizedBox.shrink();
    final canCreate =
        context.watch<AuthProvider>().user?.canCreateOrders ?? false;
    // Второй счёт на бильярде — то же самое: счёт у него один, за игру.
    final onNewBill = table.timeOnly ? null : widget.onNewTableBill;

    return Padding(
      key: const ValueKey('table-bills-strip'),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s6,
        0,
        AppSpace.s6,
        AppSpace.s2,
      ),
      child: Wrap(
        spacing: AppSpace.s2,
        runSpacing: AppSpace.s2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            l10n.tableBills,
            style: AppStyle.b2Medium.copyWith(color: AppColors.textSecondary),
          ),
          for (final bill in bills)
            DsButton(
              key: ValueKey('table-bill-${bill.id}'),
              label: [
                l10n.ttBill(bill.publicNumber),
                Money.format(bill.amountDue),
                if (bill.billRequested) l10n.billAsked,
              ].join(' · '),
              icon: bill.billRequested
                  ? Icons.receipt_long
                  : Icons.receipt_long_outlined,
              onPressed: () => context.read<OrderProvider>().focusOrder(
                orderId: bill.id,
                tableId: table.id,
              ),
            ),
          if (canCreate && onNewBill != null)
            DsButton.primary(
              key: const ValueKey('table-new-bill'),
              label: l10n.billChoiceNew,
              icon: Icons.add,
              onPressed: () => onNewBill(table),
            ),
        ],
      ),
    );
  }

  /// Открыт ли стол на сегодняшнем дне целиком — живые и доделанные.
  bool get _isTodayAtTable {
    final from = _dateFrom;
    final to = _dateTo;
    if (from == null || to == null || _status != null) return false;
    final now = DateTime.now();
    return _sameDay(from, now) && _sameDay(to, now);
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Все сегодняшние счета этого стола: закрытые и отменённые тоже.
  ///
  /// Ровно то же, что выбрать сегодняшний день в датах, — а это и есть
  /// вопрос про историю, поэтому статус снимается вместе с ним.
  void _showTodayAtTable() {
    if (_isTodayAtTable) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    setState(() {
      _dateFrom = today;
      _dateTo = today;
      _status = null;
    });
    context.read<OrderProvider>().setDateRange(
      today,
      today,
      changeStatus: true,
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
              title: Center(child: Text(l10nOfRead(context).sortByDate)),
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
                              l10nOfRead(context).dateFrom,
                              style: AppStyle.b2Semibold,
                            ),
                            SizedBox(height: 24),
                            Text(
                              l10nOfRead(context).dateTo,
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
                                      : l10nOfRead(context).select,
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
                                      : l10nOfRead(context).select,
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
                            text: l10nOfRead(context).cancel,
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
                                  final atTable = _table != null;
                                  setState(() {
                                    _dateFrom = from;
                                    _dateTo = to;
                                    // У стола даты — вопрос про историю:
                                    // закрытые за эти дни тоже нужны.
                                    if (atTable) _status = null;
                                  });
                                  context.read<OrderProvider>().setDateRange(
                                    from,
                                    to,
                                    changeStatus: atTable,
                                  );
                                }
                              }
                            },
                            boxShadow: [],
                            text: l10nOfRead(context).accept,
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
    final atTable = _table != null;
    setState(() {
      _dateFrom = null;
      _dateTo = null;
      if (atTable) _status = kOrdersLive;
    });
    context.read<OrderProvider>().setDateRange(
      null,
      null,
      changeStatus: atTable,
      status: kOrdersLive,
    );
  }

  Widget _buildEmptyState() {
    final l10n = l10nOf(context);
    if (_showingType == 'DELIVERY') {
      return DsEmptyState(
        icon: Icons.delivery_dining_outlined,
        title: _onlyFailed
            ? l10n.noDeliveriesFailed
            : _onlyCourierPaid
            ? l10n.noDeliveriesCourierPaid
            : _status == kOrdersLive
            ? l10n.noDeliveriesLive
            : l10n.noDeliveryOrders,
      );
    }
    // Otherwise one table's bills or one table-less kind.
    return DsEmptyState(
      icon: Icons.inbox_outlined,
      title: _status == kOrdersLive ? l10n.noLiveOrders : l10n.noOrdersForTable,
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

/// «Новый заказ» — плюсом в красном квадрате.
///
/// Подпись тут не нужна: кнопка стоит в шапке списка заказов, и плюс в ней
/// значит ровно одно. Место, которое занимала подпись, ушло фильтрам,
/// переехавшим в ту же строку.
class _NewOrderButton extends StatelessWidget {
  const _NewOrderButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: l10nOf(context).newOrder,
      child: AppPressable(
        onPressed: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        child: Container(
          height: AppLayout.touchTarget,
          width: AppLayout.touchTarget,
          decoration: BoxDecoration(
            color: AppColors.backgroundBrand,
            borderRadius: BorderRadius.circular(AppRadius.r10),
          ),
          child: const Icon(Icons.add, size: 22, color: AppColors.textOnBrand),
        ),
      ),
    );
  }
}

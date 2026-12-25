import 'dart:async';

import 'package:tap_console/l10n/app_l10n.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/style.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/blocs.dart';
import '../providers/providers.dart';
import '../services/orders_api_service.dart';
import '../services/sync_api_service.dart';
import '../utils/api_error_message.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/delivery_stage.dart';
import '../widgets/order_delivery_panel.dart';
import '../widgets/pos_order_card.dart';
import '../utils/money.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import '../utils/glass_layout.dart';
import '../widgets/console_header.dart';
import '../widgets/orders_glass_dialog.dart';
import '../widgets/orders_type_column.dart';
import '../widgets/reservations_drawer.dart';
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

/// Сколько верхняя полоса оставляет заголовку с подзаголовком и кнопке
/// возврата, прежде чем отдать остальное правой части.
const double _kTopBarTitleRoom = 220;
const double _kTopBarBackRoom = 130;

/// Уже этого полоса обходится без часов: они есть на самой кассе.
const double _kTopBarClockFrom = 900;

class OrdersControlTabScreen extends StatefulWidget {
  const OrdersControlTabScreen({
    super.key,
    this.onNewOrder,
    this.onNewTableOrder,
    this.onNewTableBill,
    this.ordersApi,
    this.tableTimeApi,
    this.topBarActions,
    this.onLanguageChanged,
    this.syncApi,
  });

  /// Откуда полоса узнаёт, на связи ли бокс. Подменяется в тестах, чтобы
  /// боевая правая часть полосы не ходила в сеть.
  final SyncApiService? syncApi;

  /// Кассир сменил язык кнопкой в верхней полосе: снаружи перечитывают то,
  /// что переведено на сервере (меню). Действует, пока правая часть полосы
  /// своя, а не подменена через [topBarActions].
  final VoidCallback? onLanguageChanged;

  /// Правая часть верхней полосы. Null — как в кассе: касса, смена, язык,
  /// связь и часы ([ConsoleStatusActions]). Подменяется в тестах: полоса
  /// ходит в сеть за состоянием связи и ждёт блок смены.
  final List<Widget>? topBarActions;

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

  /// Открыта книга броней — разделом на месте списка, а не шторкой поверх
  /// зала. Не стол, не вид заказа и не «Все заказы»: четвёртое, чем этот
  /// экран умеет быть.
  bool _showingBookings = false;

  /// Какой зал выбран на плане (см. [floorHallOf]). Живёт здесь, а не в
  /// плане: план пересоздаётся при каждом возврате от стола.
  String? _floorHall;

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

  /// Поле поиска раскрыто из лупы (списки доставки, «с собой», персонала):
  /// на макете там стоит значок, а поле появляется, когда им ищут.
  bool _searchOpen = false;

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

  /// По каким заказам идёт ход с деньгами. Тоже по id и тоже здесь, а не в
  /// строке: пока бокс отвечает, список успевает пересортироваться, и
  /// «занято» на месте строки досталось бы соседнему заказу.
  final OrderMoves _moves = OrderMoves();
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
    // Отказ по деньгам из строки списка: карточка этого заказа раскрывается,
    // и отказ написан в ней под кнопкой — не полосой, которая уйдёт раньше,
    // чем её прочтут.
    _moves.onRefused = (orderId) {
      if (mounted) setState(() => _expanded.add(orderId));
    };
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
    _moves.dispose();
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

  /// Список меняется — отложенный поиск прежнего списка больше не нужен.
  ///
  /// Набранное уходит в бокс через 400 мс; сменить раздел успевают быстрее,
  /// и запрос «плов» из доставки падал бы уже на счета стола, у которого
  /// поле поиска при этом пустое.
  void _dropPendingSearch() {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    // Вызывается перед сменой раздела, рядом с setState: в новом разделе
    // поиск снова свёрнут в лупу.
    _searchOpen = false;
  }

  void _openTable(RestaurantTable table, RestaurantHall hall) {
    _dropPendingSearch();
    setState(() {
      _table = table;
      _hall = hall;
      // План вернётся на зал этого стола: баннер мог привести к столу из
      // другого зала, чем тот, что был выбран.
      _floorHall = hall.id;
      _showingType = null;
      _showingAll = false;
      _showingBookings = false;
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
    _dropPendingSearch();
    setState(() {
      _table = null;
      _hall = null;
      _showingType = orderType;
      _showingAll = false;
      _showingBookings = false;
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
    _dropPendingSearch();
    setState(() {
      _table = null;
      _hall = null;
      _showingType = null;
      _showingAll = true;
      _showingBookings = false;
      _status = null;
      _searchController.clear();
    });
    context.read<OrderProvider>().showTable(null, settledToday: false);
  }

  void _backToTables() {
    _dropPendingSearch();
    setState(() {
      _table = null;
      _hall = null;
      _showingType = null;
      _showingAll = false;
      _showingBookings = false;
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

  /// Книга броней — разделом. Список заказов под ней не трогаем: бронь не
  /// заказ, и возвращаются отсюда всегда через один из остальных разделов,
  /// а каждый из них перечитывает своё сам.
  void _openBookings() {
    _dropPendingSearch();
    setState(() {
      _table = null;
      _hall = null;
      _showingType = null;
      _showingAll = false;
      _showingBookings = true;
      _status = null;
      _searchController.clear();
    });
  }

  /// Что сейчас выбрано в правой колонке. Счёт стола — это всё ещё зал.
  OrdersSection get _section => _showingBookings
      ? OrdersSection.bookings
      : _showingAll
      ? OrdersSection.all
      : _showingType != null
      ? sectionOfOrderType(_showingType!)
      : OrdersSection.floor;

  bool get _onFloor =>
      _table == null &&
      _showingType == null &&
      !_showingAll &&
      !_showingBookings;

  /// Нажали плитку в правой колонке.
  void _go(OrdersSection section) {
    switch (section) {
      case OrdersSection.floor:
        // С плана на план идти некуда; со счёта стола «Зал» — это возврат.
        if (!_onFloor) _backToTables();
      case OrdersSection.bookings:
        if (!_showingBookings) _openBookings();
      case OrdersSection.all:
        if (!_showingAll) _openAllOrders();
      default:
        final type = orderTypeOfSection(section)!;
        if (_showingType != type) _openOrderType(type);
    }
  }

  /// Красная «Новый заказ» внизу колонки — что она начинает там, где стоит.
  ///
  /// В списке доставки, «с собой» и персонала — заказ этого вида; у стола —
  /// заказ за этот стол (не на бильярде: там еды не бывает); в зале и во
  /// «Всех заказах» вид не выбран, и кассира спрашивают. Null — кнопки нет:
  /// тому, кому заказы создавать не разрешено, и там, где начинать нечего.
  VoidCallback? _newOrderAction(BuildContext context) {
    final canCreate =
        context.watch<AuthProvider>().user?.canCreateOrders ?? false;
    if (!canCreate) return null;

    final table = _table;
    if (table != null) {
      final onNewTableOrder = widget.onNewTableOrder;
      // На бильярдном столе еды не бывает: он продаётся часами, а гости
      // едят за соседним столиком — своим счётом и своим чеком (Расул,
      // 16 дек 2026). Бокс такой заказ всё равно откажется принять, и
      // кнопка, отвечающая отказом, хуже кнопки, которой нет.
      if (onNewTableOrder == null || table.timeOnly) return null;
      return () => onNewTableOrder(table);
    }

    final onNewOrder = widget.onNewOrder;
    if (onNewOrder == null) return null;
    final type = _showingType;
    if (type != null) return () => onNewOrder(type);
    return () async {
      final picked = await showNewOrderTypeChooser(context);
      if (picked != null) onNewOrder(picked);
    };
  }

  @override
  Widget build(BuildContext context) {
    _noticeFocusRequest(context.watch<OrderProvider>());

    final l10n = l10nOf(context);
    final table = _table;
    final Widget content;

    if (_onFloor) {
      content = OrdersTableGrid(
        onTableSelected: _openTable,
        onOrderTypeSelected: _openOrderType,
        onShowAllOrders: _openAllOrders,
        onShowBookings: _openBookings,
        onNewOrder: _newOrderAction(context),
        hallId: _floorHall,
        onHallChanged: (id) => setState(() => _floorHall = id),
      );
    } else {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _showingBookings
                ? ReservationsPanel(onNewBooking: () => takeNewBooking(context))
                : _buildOrdersSection(),
          ),
          const SizedBox(width: AppSpace.g5),
          // В списках доставки, «с собой», персонала и в бронях красная
          // кнопка стоит в верхнем ряду, как на макетах; у стола и во «Всех
          // заказах» места в ряду под неё нет — там она плиткой внизу колонки.
          OrdersTypeColumn(
            selected: _section,
            onSelected: _go,
            onNewOrder: _showingBookings || _showingType != null
                ? null
                : _newOrderAction(context),
          ),
        ],
      );
    }

    final pad = GlassLayout.of(context).screenPad;
    return Padding(
      padding: EdgeInsets.fromLTRB(pad, 0, pad, pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Правая часть полосы шире, чем кажется: касса, смена, язык,
          // связь, часы — а на туркменском и с раскрытой шторкой разделов
          // (264 px) на экране 1024 ей не хватает места. Поэтому она сидит в
          // коробке с потолком ширины: сначала уходят часы, потом всё, что
          // осталось, ужимается целиком. Заголовок режется последним — ему
          // всегда оставлено место.
          LayoutBuilder(
            builder: (context, box) {
              final reserved =
                  _kTopBarTitleRoom + (table == null ? 0 : _kTopBarBackRoom);
              final room = (box.maxWidth - reserved).clamp(
                0.0,
                double.infinity,
              );
              final actions =
                  widget.topBarActions ??
                  [
                    ConsoleStatusActions(
                      onLanguageChanged: widget.onLanguageChanged,
                      syncApi: widget.syncApi,
                      showClock: box.maxWidth >= _kTopBarClockFrom,
                    ),
                  ];
              return GlassTopBar(
                // У стола полоса называет стол и ведёт назад, к плану; во
                // всех остальных разделах это «Заказы» с живой строкой о
                // том, что сейчас на экране.
                title: table?.name ?? l10n.orders,
                subtitle: _subtitle(context),
                backLabel: table == null ? null : l10n.backToTables,
                onBack: table == null ? null : _backToTables,
                actions: [
                  if (actions.isNotEmpty)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: room),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final (i, action) in actions.indexed) ...[
                              if (i > 0) const SizedBox(width: 10),
                              action,
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          Expanded(child: content),
        ],
      ),
    );
  }

  /// Живая строка верхней полосы: что открыто и сколько там работы.
  String _subtitle(BuildContext context) {
    final l10n = l10nOf(context);
    final table = _table;

    if (table != null) {
      return [
        if (_hall != null) _hall!.name,
        l10n.seatsCount(table.maxPeople),
        if (table.isBusy)
          l10n.openOrdersDue(
            table.openOrdersCount,
            Money.format(table.dueTotal),
          )
        else
          l10n.noOpenTicket,
      ].join(' · ');
    }

    if (_showingBookings) {
      final counts = context.watch<ReservationProvider>().counts;
      return [
        l10n.reservations,
        l10n.reservationsSummary(counts.today),
        if (counts.pending > 0) l10n.ordersGlassBookingsPending(counts.pending),
      ].join(' · ');
    }

    final provider = context.watch<OrderProvider>();
    if (_showingAll) {
      // How many the current filter found, across every page. Counting the
      // live ones instead read as "none open" under the Closed chip — true,
      // and no answer to the question that was just asked.
      return '${l10n.allOrders} · ${l10n.ordersFound(provider.totalOrders)}';
    }

    final type = _showingType;
    if (type != null) {
      final orders = provider.orders;
      final int active;
      if (type == 'DELIVERY') {
        // Доставленный заказ уже не в работе, даже пока бокс его не закрыл —
        // об этом говорит его стадия.
        final runs = context.watch<CouriersBloc>().state;
        active = orders.where((o) {
          final stage = deliveryStage(o, runs.deliveryFor(o.id));
          return stage?.isActive ?? _isLiveLegacy(o);
        }).length;
      } else {
        active = orders.where(_isLiveLegacy).length;
      }
      final pending = provider.tableLessCounts[type]?.pending ?? 0;
      return [
        tableLessTypeLabel(l10n, type),
        l10n.deliveryOrdersSummary(active),
        if (pending > 0) l10n.ordersGlassWaiting(pending),
      ].join(' · ');
    }

    final floor = context.watch<TablesControlBloc>().state;
    final hall = floorHallOf(floor, _floorHall);
    final load = floorLoad(floor, hallId: hall?.id);
    final due = floor.tables
        .where(
          (t) =>
              t.parentTableId == null &&
              (hall == null
                  ? floor.halls.any((h) => h.id == t.hallId)
                  : t.hallId == hall.id),
        )
        .fold<double>(0, (sum, t) => sum + t.dueTotal);
    return [
      hall?.name ?? l10n.ordersGlassAllHalls,
      l10n.hallBusySummary(load.busy, load.total),
      if (due > 0.005) l10n.ordersGlassDue(Money.format(due)),
    ].join(' · ');
  }

  /// Список заказов: счета стола, один вид без стола или все заказы.
  Widget _buildOrdersSection() {
    final table = _table;
    return Column(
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
          if ((table!.sellsTime || table.timer != null) && !_gameAside)
            TableGameStrip(
              tableId: table.id,
              api: widget.tableTimeApi,
              orders: widget.ordersApi,
              refreshKey: (_gamesSeq, _stripKey()),
              onChanged: _onGameChanged,
            ),
          _buildBillsStrip(),
        ],
        const SizedBox(height: AppSpace.g4),
        Expanded(
          child: _withGameAside(
            // Один лист на экран: карточки заказов строками в общей
            // стеклянной карточке, как на макете списка.
            GlassCard(
              padding: EdgeInsets.zero,
              clip: true,
              child: Consumer<OrderProvider>(
                builder: (context, provider, _) {
                  if (provider.isLoading && provider.orders.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (provider.error != null && provider.orders.isEmpty) {
                    return DsEmptyState(
                      icon: Icons.error_outline,
                      title: l10nOf(context).errorLabel(provider.error ?? ''),
                      action: GlassPill(
                        label: l10nOf(context).retry,
                        icon: Icons.refresh,
                        tone: GlassPillTone.strong,
                        onPressed: () => provider.refreshOrders(),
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
        ),
      ],
    );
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
        const SizedBox(width: AppSpace.g4),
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

    return OrderMovesScope(
      moves: _moves,
      child: _orderListBody(provider, runs, orders),
    );
  }

  Widget _orderListBody(
    OrderProvider provider,
    CouriersState? runs,
    List<PosOrder> orders,
  ) {
    return Column(
      children: [
        if (runs != null && _onlyCourierPaid) _buildCourierPaidHeader(orders),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => provider.refreshOrders(),
            child: ListView.separated(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(8),
              itemCount: orders.length,
              // Строка едет за своим заказом вместе с тем, что в ней
              // происходит: список пересортировывается от каждого события.
              findItemIndexCallback: (key) {
                if (key is! ValueKey<String>) return null;
                final at = orders.indexWhere((o) => o.id == key.value);
                return at < 0 ? null : at;
              },
              // Волосок между свёрнутыми строками; раскрытая карточка сама
              // себе рамка, и черта рядом с ней — лишняя.
              separatorBuilder: (context, index) {
                bool open(PosOrder o) => _expanded.contains(o.id);
                return open(orders[index]) || open(orders[index + 1])
                    ? const SizedBox(height: AppSpace.g3)
                    : const GlassHair(indent: AppSpace.g3);
              },
              itemBuilder: (context, index) {
                final order = orders[index];
                final focused = order.id == _focusedOrderId;
                final id = order.id;
                final card = PosOrderCard(
                  order: order,
                  game: _gameFor(order),
                  // Во «Всех заказах» строка ведёт внутрь стрелкой, кнопок
                  // в ней нет — как на макете этого списка.
                  rowActions: !_showingAll,
                  // Окна заказа возвращают в этот список: на стол, если
                  // открыт стол, иначе в «Заказы».
                  backLabel: _table?.name,
                  expanded: _expanded.contains(id),
                  onToggleExpanded: () => setState(
                    () => _expanded.contains(id)
                        ? _expanded.remove(id)
                        : _expanded.add(id),
                  ),
                );
                return KeyedSubtree(
                  key: ValueKey<String>(id),
                  child: KeyedSubtree(
                    key: focused ? _focusedCardKey : null,
                    child: focused
                        // A ring rather than a different card: the
                        // cashier is looking for one bill among
                        // several, and it should still look like the
                        // others once they have found it.
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                AppRadius.tile + 3,
                              ),
                              border: Border.all(
                                color: AppColors.brand,
                                width: 3,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(3),
                              child: card,
                            ),
                          )
                        : card,
                  ),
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
    return _toolbar(
      // Вкладки, которые не вошли в ширину, уходят в «Ещё»: ряд держит
      // высоту, на каком бы языке ни была касса.
      filters: GlassTabs<String>(
        moreLabel: l10n.glassMore,
        value: _status ?? _kAnyStatus,
        onChanged: (value) => _pickStatus(value == _kAnyStatus ? null : value),
        tabs: [
          GlassTab(value: _kAnyStatus, label: l10n.all),
          GlassTab(value: kOrdersLive, label: l10n.ordersFilterLive),
          GlassTab(value: 'PENDING', label: l10n.orderStatusPending),
          GlassTab(value: 'CLOSED', label: l10n.orderStatusClosed),
          GlassTab(value: 'CANCELLED', label: l10n.orderStatusCancelled),
        ],
      ),
      searchHint: l10n.searchTableOrOrder,
      trailing: [_dateRangePill()],
    );
  }

  /// Ряд над списком: фильтры слева, поиск и то, что экран добавил, справа.
  ///
  /// [searchFolded] — поиск свёрнут в лупу и раскрывается по нажатию: так на
  /// макетах доставки и «с собой», где ряд делят вкладки и «Новый заказ».
  Widget _toolbar({
    required Widget filters,
    required String searchHint,
    List<Widget> trailing = const [],
    bool searchFolded = false,
  }) {
    final narrow = GlassLayout.of(context).narrow;
    final folded =
        searchFolded && !_searchOpen && _searchController.text.isEmpty;
    return SizedBox(
      height: AppLayout.control,
      child: Row(
        children: [
          Expanded(child: filters),
          const SizedBox(width: AppSpace.g3),
          if (folded)
            GlassIconButton(
              key: const ValueKey('orders-search-open'),
              icon: Icons.search,
              tooltip: searchHint,
              onPressed: () => setState(() => _searchOpen = true),
            )
          else
            OrdersGlassSearchField(
              controller: _searchController,
              hintText: searchHint,
              // Раскрытое из лупы поле на узком экране делит ряд с «Новым
              // заказом»; постоянное — нет, и «Стол или номер заказа» в нём
              // должно читаться целиком.
              width: searchFolded ? (narrow ? 190 : 240) : 272,
              autofocus: searchFolded,
              onChanged: _onSearchChanged,
              // Свернуть обратно в лупу — и снять то, что искали.
              onClose: searchFolded
                  ? () {
                      _searchController.clear();
                      _onSearchChanged('');
                      setState(() => _searchOpen = false);
                    }
                  : null,
            ),
          for (final item in trailing) ...[
            const SizedBox(width: AppSpace.g3),
            item,
          ],
        ],
      ),
    );
  }

  /// Красная «Новый заказ» верхнего ряда — как на макетах списков. Null,
  /// когда начинать нечего или не разрешено (см. [_newOrderAction]).
  Widget? _newOrderPill() {
    final action = _newOrderAction(context);
    if (action == null) return null;
    final narrow = GlassLayout.of(context).narrow;
    return GlassPrimaryButton.compact(
      key: const ValueKey('orders-new-order'),
      label: l10nOf(context).newOrder,
      icon: Icons.add,
      radius: AppRadius.pill,
      onPressed: action,
    ).withMaxWidth(narrow ? 170 : 220);
  }

  /// «Период»: выбрать даты, а когда они выбраны — показать их и снять.
  Widget _dateRangePill() {
    final l10n = l10nOf(context);
    final hasRange = _dateFrom != null && _dateTo != null;
    final narrow = GlassLayout.of(context).narrow;
    return GlassPill(
      key: const ValueKey('orders-date-range'),
      // На узком экране без диапазона — один значок: подпись «Период»
      // отнимала бы место у фильтров.
      label: hasRange
          ? _rangeLabel()
          : narrow
          ? null
          : l10n.dateRange,
      tooltip: l10n.dateRange,
      icon: hasRange ? Icons.close : Icons.calendar_today_outlined,
      selected: hasRange,
      onPressed: hasRange ? _clearDateRange : _pickDateRange,
    );
  }

  void _pickStatus(String? status) {
    if (_status == status) return;
    setState(() => _status = status);
    context.read<OrderProvider>().setStatusFilter(status);
  }

  /// Счётчик на вкладке фильтра доставки.
  ///
  /// «Открытые», «Оплачено курьером» и «Не доставлены» — три взгляда на один
  /// загруженный список живых заказов, их считаем здесь. «Доставлены» и
  /// «Отменён» бокс отдаёт отдельным запросом: число есть только у того из
  /// них, что открыт сейчас.
  String? _deliveryChipCount(_DeliveryChip chip) {
    final provider = context.watch<OrderProvider>();
    if (_status != chip.status) return null;
    if (chip.status != kOrdersLive) return '${provider.totalOrders}';
    final runs = context.watch<CouriersBloc>().state;
    final orders = provider.orders;
    if (chip.onlyFailed) {
      return '${orders.where((o) => deliveryStage(o, runs.deliveryFor(o.id)) == DeliveryStage.failed).length}';
    }
    final split = splitCourierPaid(orders, runs.deliveryFor);
    if (chip.onlyCourierPaid) return '${split.courierPaid.length}';
    return '${split.open.where((o) => deliveryStage(o, runs.deliveryFor(o.id))?.isActive ?? true).length}';
  }

  Widget _buildTypeHeader() {
    final l10n = l10nOf(context);
    final isDelivery = _showingType == 'DELIVERY';

    // Всё в одну строку, как на макете: фильтры, лупа и красная «Новый
    // заказ». Название раздела и счёт — в верхней полосе.
    //
    // Новый заказ начинают отсюда, а не из меню: телефон звонит, когда
    // кассир смотрит на доставки.
    if (isDelivery) {
      // Слева направо, как читают: выбранный фильтр по умолчанию —
      // «Открытые», он первый.
      //
      // «Все» убран (8 дек 2026): рабочий список доделанных не показывает,
      // а для них есть «Доставлены» и «Отменённые».
      const chips = <_DeliveryChip>[
        _DeliveryChip.live,
        _DeliveryChip.courierPaid,
        _DeliveryChip.failed,
        _DeliveryChip.delivered,
        _DeliveryChip.cancelled,
      ];
      final current = chips
          .where(
            (c) =>
                _status == c.status &&
                _onlyFailed == c.onlyFailed &&
                _onlyCourierPaid == c.onlyCourierPaid,
          )
          .firstOrNull;
      return _toolbar(
        filters: GlassTabs<_DeliveryChip>(
          moreLabel: l10n.glassMore,
          value: current ?? _DeliveryChip.live,
          onChanged: (chip) => _pickDeliveryChip(
            chip.status,
            chip.onlyFailed,
            courierPaid: chip.onlyCourierPaid,
          ),
          tabs: [
            for (final chip in chips)
              GlassTab(
                count: _deliveryChipCount(chip),
                value: chip,
                label: switch (chip) {
                  _DeliveryChip.live => l10n.ordersFilterLive,
                  _DeliveryChip.courierPaid => l10n.deliveryFilterCourierPaid,
                  _DeliveryChip.failed => l10n.deliveryFilterFailed,
                  _DeliveryChip.delivered => l10n.deliveryFilterDelivered,
                  _DeliveryChip.cancelled => l10n.orderStatusCancelled,
                },
              ),
          ],
        ),
        // Поиск по телефону. У доставки и «с собой» стола нет, и найти
        // заказ можно было только глазами по списку: гость звонит и
        // называет свой номер, а не номер заказа.
        searchHint: l10n.searchPhoneOrOrder,
        searchFolded: true,
        trailing: [?_newOrderPill()],
      );
    }

    // «С собой» и «Персонал»: открытые по умолчанию, закрытые и
    // отменённые — сегодняшние, под своим фильтром.
    return _toolbar(
      filters: GlassTabs<String>(
        moreLabel: l10n.glassMore,
        value: _status ?? kOrdersLive,
        onChanged: _pickStatus,
        tabs: [
          for (final (value, label) in [
            (kOrdersLive, l10n.ordersFilterLive),
            ('CLOSED', l10n.orderStatusClosed),
            ('CANCELLED', l10n.orderStatusCancelled),
          ])
            GlassTab(
              value: value,
              label: label,
              // Счётчик — только у открытого сейчас фильтра: остальные
              // списки бокс ещё не отдавал, и считать в них нечего.
              count: (_status ?? kOrdersLive) == value
                  ? '${context.watch<OrderProvider>().totalOrders}'
                  : null,
            ),
        ],
      ),
      searchHint: l10n.searchPhoneOrOrder,
      searchFolded: true,
      trailing: [?_newOrderPill()],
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
    return Padding(
      key: const ValueKey('courier-paid-header'),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.g7,
        AppSpace.g4,
        AppSpace.g4,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.courierPaidListSummary(paid.length, Money.format(sum)),
              style: AppStyle.body.copyWith(color: AppColors.ink),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          // Чёрная, а не красная: красная на экране одна — «Новый заказ».
          GlassPill(
            key: const ValueKey('courier-paid-close-all'),
            label: l10n.closeAllOrders,
            icon: _closingAll ? Icons.hourglass_empty : Icons.check,
            tone: GlassPillTone.selected,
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
      builder: (ctx) => OrdersGlassDialog(
        key: const ValueKey('courier-paid-close-all-result'),
        title: l10n.closeAllResult(result.closed),
        actions: [
          GlassPill(
            label: l10n.close,
            tone: GlassPillTone.selected,
            expand: true,
            blur: false,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
        child: result.failed.isEmpty
            ? const SizedBox.shrink()
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.closeAllFailed(result.failed.length),
                    style: AppStyle.label.copyWith(color: AppColors.ink),
                  ),
                  const SizedBox(height: AppSpace.s2),
                  for (final f in result.failed)
                    Text(
                      '№${f.order.orderNumber} — ${reason(f.error)}',
                      style: AppStyle.caption.copyWith(
                        color: AppColors.tintInk,
                      ),
                    ),
                ],
              ),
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
    final hasRange = _dateFrom != null && _dateTo != null;

    // Название стола, зал, места и долг — в верхней полосе; «Новый заказ» —
    // красной плиткой внизу правой колонки. Здесь остались фильтры, поиск
    // и даты.
    return _toolbar(
      // Живые счета стола и то, что он заказывал сегодня.
      //
      // Открывается стол по-прежнему на живых: закрытый счёт рядом с
      // живым кассиры путали (Расул, 8 дек 2026). Но «что за этим столом
      // брали сегодня» спрашивают каждый день, а ответ лежал за кнопкой
      // дат — то есть нигде. Теперь это один тап, и он никуда не уводит:
      // тот же список, тот же стол, просто с доделанными счетами.
      filters: Row(
        children: [
          GlassPill(
            key: const ValueKey('table-filter-live'),
            label: l10n.ordersFilterLive,
            selected: _status == kOrdersLive && !hasRange,
            onPressed: _clearDateRange,
          ),
          const SizedBox(width: AppSpace.g2),
          GlassPill(
            key: const ValueKey('table-filter-today'),
            label: l10n.periodToday,
            selected: _isTodayAtTable,
            onPressed: _showTodayAtTable,
          ),
        ],
      ),
      searchHint: l10n.searchTableOrOrder,
      trailing: [_dateRangePill()],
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
      padding: const EdgeInsets.only(top: AppSpace.g3),
      child: Wrap(
        spacing: AppSpace.g2,
        runSpacing: AppSpace.g2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.g2),
            child: Text(
              l10n.tableBills,
              style: AppStyle.label.copyWith(color: AppColors.ink2),
            ),
          ),
          for (final bill in bills)
            GlassPill(
              key: ValueKey('table-bill-${bill.id}'),
              height: AppLayout.touchMin,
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
            GlassPill(
              key: const ValueKey('table-new-bill'),
              height: AppLayout.touchMin,
              label: l10n.billChoiceNew,
              icon: Icons.add,
              tone: GlassPillTone.strong,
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
    String day(DateTime? v) => v == null
        ? l10nOfRead(context).select
        : '${v.day.toString().padLeft(2, '0')}.'
              '${v.month.toString().padLeft(2, '0')}.${v.year}';

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final l10n = l10nOfRead(context);
            return OrdersGlassDialog(
              title: l10n.sortByDate,
              width: 400,
              actions: [
                GlassPill(
                  label: l10n.cancel,
                  expand: true,
                  blur: false,
                  onPressed: () => Navigator.pop(ctx),
                ),
                GlassPrimaryButton(
                  key: const ValueKey('orders-date-range-apply'),
                  label: l10n.accept,
                  icon: Icons.check,
                  height: AppLayout.control,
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
                ),
              ],
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GlassInfoRow(
                    key: const ValueKey('orders-date-from'),
                    icon: Icons.calendar_today_outlined,
                    title: day(from),
                    subtitle: l10n.dateFrom,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        firstDate: DateTime(now.year - 2),
                        lastDate: now,
                        initialDate: (from != null && from!.isAfter(now))
                            ? now
                            : (from ?? now),
                      );
                      if (picked != null) {
                        from = picked;
                        if (to != null && from != null && from!.isAfter(to!)) {
                          to = from;
                        }
                        setDialogState(() {});
                      }
                    },
                  ),
                  const SizedBox(height: AppSpace.g2),
                  GlassInfoRow(
                    key: const ValueKey('orders-date-to'),
                    icon: Icons.calendar_today_outlined,
                    title: day(to),
                    subtitle: l10n.dateTo,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        firstDate: from ?? DateTime(now.year - 2),
                        lastDate: now,
                        initialDate: (to != null && !to!.isAfter(now))
                            ? to!
                            : now,
                      );
                      if (picked != null) {
                        to = picked;
                        if (from != null && to != null && to!.isBefore(from!)) {
                          from = to;
                        }
                        setDialogState(() {});
                      }
                    },
                  ),
                ],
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
      icon: Icons.receipt_long_outlined,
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
    final material = MaterialLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.g7,
        AppSpace.g2,
        AppSpace.g4,
        AppSpace.g4,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10nOf(
                context,
              ).ordersGlassRange(first, last, provider.totalOrders),
              style: AppStyle.label.copyWith(
                color: AppColors.ink2,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          GlassIconButton(
            icon: Icons.chevron_left,
            tooltip: material.previousPageTooltip,
            level: GlassLevel.solid,
            onPressed: provider.hasPreviousPage && !provider.isLoading
                ? () => provider.loadPreviousPage()
                : null,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.g5),
            child: Text(
              '${provider.currentPage} / ${provider.totalPages}',
              style: AppStyle.body.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          GlassIconButton(
            icon: Icons.chevron_right,
            tooltip: material.nextPageTooltip,
            level: GlassLevel.solid,
            onPressed: provider.hasNextPage && !provider.isLoading
                ? () => provider.loadNextPage()
                : null,
          ),
        ],
      ),
    );
  }
}

/// «Все» в ряду статусов: у фильтра это null, а вкладке нужно значение.
const String _kAnyStatus = '*';

/// Фильтры списка доставки. Три первых спрашивают у бокса одно и то же —
/// живые заказы — и различаются тем, что из них показано.
enum _DeliveryChip {
  live(kOrdersLive),
  courierPaid(kOrdersLive, onlyCourierPaid: true),
  failed(kOrdersLive, onlyFailed: true),
  delivered('CLOSED'),
  cancelled('CANCELLED');

  const _DeliveryChip(
    this.status, {
    this.onlyFailed = false,
    this.onlyCourierPaid = false,
  });

  final String status;
  final bool onlyFailed;
  final bool onlyCourierPaid;
}

extension on Widget {
  /// Кнопка по ширине подписи, но не шире [width]: длинная подпись на
  /// другом языке ужимается, а не выталкивает соседей из ряда.
  Widget withMaxWidth(double width) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: width),
    child: FittedBox(fit: BoxFit.scaleDown, child: this),
  );
}

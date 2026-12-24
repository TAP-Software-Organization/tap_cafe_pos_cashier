import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/paginated_orders.dart';
import '../models/pos_order.dart';
import '../services/auth_service.dart';
import '../services/orders_api_service.dart';
import '../services/socket_service.dart';
import '../services/till_printer_choice.dart';
import '../utils/order_number.dart';
import 'language_provider.dart';

/// A table a waiter took even though a booking was holding it.
///
/// The desk owns the booking, so it hears the moment this happens rather than
/// when the booked guests arrive to a taken table.
class BookingOverride {
  const BookingOverride({
    required this.tableName,
    required this.customerName,
    required this.reservedFor,
    this.orderNumber,
    this.by,
  });

  final String tableName;
  final String customerName;
  final DateTime reservedFor;
  final int? orderNumber;

  /// Who seated them. Null when the server did not name anyone.
  final String? by;

  static BookingOverride? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final when = DateTime.tryParse(json['reservedFor'] as String? ?? '');
    if (when == null) return null;
    return BookingOverride(
      tableName: (json['tableName'] as String?) ?? '',
      customerName: (json['customerName'] as String?) ?? '',
      reservedFor: when.toLocal(),
      orderNumber: (json['orderNumber'] as num?)?.toInt(),
      by: json['by'] as String?,
    );
  }
}

class OrderProvider extends ChangeNotifier {
  OrderProvider({
    OrdersApiService? ordersApiService,
    SocketService? socketService,
    AuthService? authService,
    Future<String?> Function()? billPrinterId,
  }) : _ordersApiService = ordersApiService ?? OrdersApiService(),
       _socketService = socketService ?? SocketService.instance,
       _authService = authService ?? AuthService.instance,
       _billPrinterId =
           billPrinterId ?? TillPrinterChoice.instance.printerIdForBill;

  final OrdersApiService _ordersApiService;
  final SocketService _socketService;
  final AuthService _authService;

  /// Принтер этой кассы для счёта, или null — принтер филиала.
  final Future<String?> Function() _billPrinterId;

  StreamSubscription<Map<String, dynamic>>? _eventSub;
  StreamSubscription<bool>? _connectionSub;

  List<PosOrder> _orders = [];
  int _page = 1;
  int _limit = 25;
  int _total = 0;
  int _totalPages = 1;
  bool _isLoading = false;
  bool _isConnected = false;
  String? _error;
  String? _statusFilter;
  String? _tableFilter;

  /// 'DELIVERY', 'TAKEAWAY' or null for every kind. Mutually exclusive with
  /// [_tableFilter]: an order with a table is never one without.
  String? _orderTypeFilter;
  String? _searchQuery;
  DateTime? _dateFrom;
  DateTime? _dateTo;

  /// Показывать ли из доделанных только сегодняшние.
  ///
  /// Экран стола и списки «Доставка» и «С собой» — про сегодняшний день, а
  /// не про всю историю кафе: октябрьские отменённые счета на столе 4
  /// никому не нужны. «Все заказы» — наоборот, про всю историю, и там этого
  /// ограничения нет. Живые заказы приходят в обоих случаях любого
  /// возраста: счёт, открытый вчера, сегодня ещё закрывают.
  bool _settledToday = true;

  /// Bumps on each staff-event so the dashboard can react (toast / tab switch).
  int _staffEventSeq = 0;
  String? _staffEventMessage;
  String? _staffEventType;

  /// The dish and the table an event is about, when it is about one. Kept as
  /// raw values rather than a sentence: the console speaks three languages and
  /// this provider has no l10n, so whoever draws the banner writes the words.
  String? _staffEventDish;
  String? _staffEventTable;
  int _ordersBadge = 0;

  /// Every order id this console has already seen, so an order that turns up
  /// can be told from one that merely changed. Whether it came from the guest
  /// tablet, a waiter, this till or an outside system, the event that carries
  /// it may say only ORDER_UPDATED — the id is what makes it new.
  final Set<String> _knownOrderIds = {};

  /// True once a list has come back. Until then everything looks new, and
  /// announcing a shift's worth of standing orders is not what anyone wants.
  bool _hasLoadedOnce = false;

  /// How much delivery and takeaway is on the go, as the server last counted
  /// it. Sent with every staff event, so the floor no longer works it out by
  /// fetching a hundred orders of each kind after every change.
  Map<String, ({int active, int pending})> _tableLessCounts = const {};

  /// The order that has just appeared, for the banner to show once.
  String? _newOrderNumber;
  String? _newOrderWhere;
  int _newOrderSeq = 0;

  /// Enough to find it again when the banner is tapped: which list it lives
  /// in, and which card in that list is the one.
  String? _newOrderId;
  String? _newOrderTableId;
  String? _newOrderType;

  /// A request to put one order in front of the cashier. The orders screen
  /// watches this: it opens the list the order lives in — a table's bills, or
  /// the delivery pile — and lights the card up long enough to be found.
  String? _focusOrderId;
  String? _focusTableId;
  String? _focusOrderType;
  int _focusSeq = 0;

  List<PosOrder> get orders => List.unmodifiable(_orders);
  bool get isLoading => _isLoading;
  bool get isLoadingMore => false;
  bool get isConnected => _isConnected;

  bool get hasNextPage => _page < _totalPages;
  bool get hasPreviousPage => _page > 1;
  int get currentPage => _page;
  int get totalPages => _totalPages;
  int get totalOrders => _total;
  int get pageLimit => _limit;

  String? get error => _error;
  String? get statusFilter => _statusFilter;
  String? get searchQuery => _searchQuery;
  DateTime? get dateFrom => _dateFrom;
  DateTime? get dateTo => _dateTo;
  String? get staffEventMessage => _staffEventMessage;
  String? get staffEventType => _staffEventType;
  String? get staffEventDish => _staffEventDish;
  String? get staffEventTable => _staffEventTable;
  int get staffEventSeq => _staffEventSeq;
  int get ordersBadge => _ordersBadge;

  /// Number of the order that just appeared, or null when there is none to
  /// announce. [newOrderSeq] changes with each one, so the same number
  /// arriving twice is still two announcements.
  Map<String, ({int active, int pending})> get tableLessCounts =>
      _tableLessCounts;

  String? get newOrderNumber => _newOrderNumber;
  String? get newOrderWhere => _newOrderWhere;
  int get newOrderSeq => _newOrderSeq;

  String? get focusOrderId => _focusOrderId;
  String? get focusTableId => _focusTableId;
  String? get focusOrderType => _focusOrderType;
  int get focusSeq => _focusSeq;

  /// Ask the orders screen to show one order. Called when the cashier taps the
  /// banner that announced it.
  void focusOrder({String? orderId, String? tableId, String? orderType}) {
    _focusOrderId = orderId;
    _focusTableId = tableId;
    _focusOrderType = orderType;
    _focusSeq++;
    notifyListeners();
  }

  /// The order that has just been announced, as somewhere to go. Read before
  /// [consumeNewOrder] clears the banner's copy.
  ({String? id, String? tableId, String? orderType}) get newOrderTarget =>
      (id: _newOrderId, tableId: _newOrderTableId, orderType: _newOrderType);

  /// Called once the banner has been shown.
  void consumeNewOrder() {
    _newOrderNumber = null;
    _newOrderWhere = null;
  }

  /// An order this console opened itself. It is on screen already and needs no
  /// announcement to the person who just made it.
  void markSeen(String orderId) => _knownOrderIds.add(orderId);

  /// Asks the server for the counts once, for a screen opening before any
  /// event has arrived.
  Future<void> loadTableLessCounts() async {
    try {
      final counts = await _ordersApiService.fetchOrderCounts();
      if (counts.isEmpty) return;
      _tableLessCounts = counts;
      notifyListeners();
    } catch (_) {
      // The numbers are a courtesy on the card; the way in is the card itself.
    }
  }

  void _remember(Iterable<PosOrder> orders) {
    for (final order in orders) {
      _knownOrderIds.add(order.id);
    }
    _hasLoadedOnce = true;
  }

  Future<void> ensureInitialized() async {
    await fetchOrders();
  }

  void connectRealtime() {
    final token = _authService.accessToken;
    if (token == null || token.isEmpty) return;

    // Keep a single subscription even if connectRealtime is called again.
    _connectionSub ??= _socketService.connectionStatusStream.listen((
      connected,
    ) {
      if (_isConnected == connected) return;
      _isConnected = connected;
      notifyListeners();
    });

    _eventSub ??= _socketService.eventStream.listen(_onStaffEvent);

    _socketService.connect(accessToken: token);
    _isConnected = _socketService.isConnected;
    notifyListeners();
  }

  void disconnectRealtime() {
    _eventSub?.cancel();
    _eventSub = null;
    _connectionSub?.cancel();
    _connectionSub = null;
    _socketService.disconnect();
    _isConnected = false;
    _ordersBadge = 0;
    _staffEventMessage = null;
    _staffEventType = null;
    _staffEventDish = null;
    _staffEventTable = null;
    notifyListeners();
  }

  void clearOrdersBadge() {
    if (_ordersBadge == 0) return;
    _ordersBadge = 0;
    notifyListeners();
  }

  void consumeStaffEventUi() {
    _staffEventMessage = null;
  }

  /// The last held table somebody took anyway, until the screen has shown it.
  BookingOverride? _bookingOverride;
  BookingOverride? get bookingOverride => _bookingOverride;

  void consumeBookingOverride() {
    _bookingOverride = null;
  }

  /// Any change of filter starts the listing over: page 4 of the old result
  /// has nothing to do with the new one.
  Future<void> setFilters({
    String? status,
    String? search,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    _statusFilter = status;
    _searchQuery = search;
    _dateFrom = dateFrom;
    _dateTo = dateTo;
    _page = 1;
    await _fetchForNewFilter();
  }

  /// Narrows the list to one kind of order, or back to every kind.
  ///
  /// A delivery has no table, so it cannot be opened the way every other
  /// order is — through the table grid. This is the way in.
  ///
  /// [status] is where the list opens: the delivery pile opens on the ones
  /// still going, the rest on everything.
  Future<void> showOrderType(String? orderType, {String? status}) async {
    _orderTypeFilter = orderType;
    _tableFilter = null;
    _statusFilter = status;
    _searchQuery = null;
    _settledToday = true;
    _page = 1;
    await _fetchForNewFilter();
  }

  /// Narrows the list to one table, or back to the whole branch.
  ///
  /// One method rather than a filter setter per field, because each of those
  /// fetches: opening a table used to call `setStatusFilter(null)` and
  /// `setTableFilter(id)` back to back, firing two requests. The first still
  /// carried the *previous* table's id, and whichever answer landed last won —
  /// so the screen could say "Table 2" over Table 1's bills.
  ///
  /// [status] — где открывается список: стол открывают на живых
  /// ([kOrdersLive]) — доделанные счета кассиры путали с живыми (8 дек
  /// 2026). Пол и «Все заказы» — без статуса.
  Future<void> showTable(
    String? tableId, {
    bool settledToday = true,
    String? status,
  }) async {
    _tableFilter = tableId;
    _orderTypeFilter = null;
    _statusFilter = status;
    _searchQuery = null;
    _settledToday = settledToday;
    _page = 1;
    await _fetchForNewFilter();
  }

  /// Narrows the list to one table. Null shows the whole branch again.
  Future<void> setTableFilter(String? tableId) async {
    _tableFilter = tableId;
    _page = 1;
    await _fetchForNewFilter();
  }

  Future<void> setStatusFilter(String? status) async {
    _statusFilter = status;
    _page = 1;
    await _fetchForNewFilter();
  }

  Future<void> setSearch(String? query) async {
    _searchQuery = query;
    _page = 1;
    await _fetchForNewFilter();
  }

  /// [status] меняет и статус тем же запросом, когда [changeStatus]: у
  /// стола даты — это вопрос про историю, и живые-только там не годятся.
  Future<void> setDateRange(
    DateTime? from,
    DateTime? to, {
    bool changeStatus = false,
    String? status,
  }) async {
    _dateFrom = from;
    _dateTo = to;
    if (changeStatus) _statusFilter = status;
    _page = 1;
    await _fetchForNewFilter();
  }

  Future<void> goToPage(int page) async {
    if (page < 1 || page > _totalPages || page == _page) return;
    _page = page;
    await fetchOrders();
  }

  Future<void> loadNextPage() => goToPage(_page + 1);

  Future<void> loadPreviousPage() => goToPage(_page - 1);

  /// Counts the fetches, so a slow answer to a question nobody is asking any
  /// more can be dropped.
  ///
  /// Tapping table 1 and then table 2 leaves two requests in the air. Without
  /// this the slower one wins whichever it is, and the screen ends up showing
  /// the table the cashier just left under the heading of the one they opened.
  int _fetchSeq = 0;

  Future<void> fetchOrders() async {
    final seq = ++_fetchSeq;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _fetchCurrentPage();
      if (seq != _fetchSeq) return;
      _orders = result.items;
      _remember(_orders);
      _total = result.total;
      _page = result.page;
      _limit = result.limit;
      _totalPages = result.totalPages;
      _error = null;
    } catch (error) {
      if (seq != _fetchSeq) return;
      _error = error.toString();
    } finally {
      // The newer request owns the spinner and will turn it off itself.
      if (seq == _fetchSeq) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Сменился не список, а сам вопрос к серверу.
  ///
  /// Экран рисует ожидание, только пока список пуст, — иначе каждое
  /// обновление по сокету моргало бы спиннером. Но при смене фильтра в
  /// списке лежат ответы на прошлый вопрос: откроешь стол, посмотрев перед
  /// этим доставки, — и мгновение видно ту доставку, а следом «заказов
  /// нет». Чужие строки убираются сразу: пустой список честнее неверного.
  Future<void> _fetchForNewFilter() async {
    _orders = [];
    _total = 0;
    _totalPages = 1;
    await fetchOrders();
  }

  Future<void> refreshOrders() => fetchOrders();

  /// Quiet refresh used by socket events (no full-screen loading flash).
  Future<void> softRefresh() async {
    final seq = ++_fetchSeq;
    try {
      final result = await _fetchCurrentPage();
      if (seq != _fetchSeq) return;
      _orders = result.items;
      _remember(_orders);
      _total = result.total;
      _totalPages = result.totalPages;
      _error = null;
      notifyListeners();
    } catch (error) {
      debugPrint('[Orders] softRefresh failed: $error');
    }
  }

  Future<void>? _eventRefresh;
  bool _eventAgain = false;

  /// События приходят пачкой: один счёт — это пять-шесть сообщений подряд, и
  /// на каждое касса тянула и разбирала весь список, хотя годился только
  /// последний ответ. Теперь один запрос в пути, и ещё один после него, если
  /// за это время что-то пришло: последнее событие без ответа не остаётся.
  Future<void> _refreshForEvent() {
    _eventAgain = true;
    return _eventRefresh ??= () async {
      try {
        while (_eventAgain) {
          _eventAgain = false;
          await softRefresh();
        }
      } finally {
        _eventRefresh = null;
      }
    }();
  }

  Future<PaginatedOrders> _fetchCurrentPage() => _ordersApiService.fetchOrders(
    page: _page,
    limit: _limit,
    status: _statusFilter,
    tableId: _tableFilter,
    orderType: _orderTypeFilter,
    search: _searchQuery,
    dateFrom: _dateFrom,
    dateTo: _dateTo,
    settledToday: _settledToday,
  );

  /// Answers an order nobody has answered yet. Until this happens its lines
  /// are not the kitchen's: an unaccepted line is left out of the pass, so an
  /// order left at PENDING is food nobody is cooking.
  Future<void> acceptOrder(String orderId) async {
    await _ordersApiService.acceptOrder(orderId: orderId);
    await fetchOrders();
  }

  Future<void> cancelOrder(String orderId, {String reason = ''}) async {
    await _ordersApiService.cancelOrder(
      orderId: orderId,
      reason: reason.trim().isEmpty ? 'Cancelled by staff' : reason.trim(),
    );
    await fetchOrders();
  }

  /// Дописать блюда в открытый заказ и перечитать список.
  Future<void> addItems({
    required String orderId,
    required List<Map<String, dynamic>> items,
  }) async {
    await _ordersApiService.addItems(orderId: orderId, items: items);
    await refreshOrders();
  }

  /// Заказ из уже прочитанного списка. Null — его на этой странице нет.
  PosOrder? orderById(String orderId) {
    for (final order in _orders) {
      if (order.id == orderId) return order;
    }
    return null;
  }

  /// Поправить то, что гость продиктовал, и перечитать список.
  Future<void> updateOrderDetails({
    required String orderId,
    String? customerName,
    String? customerPhone,
    String? deliveryAddress,
    String? note,
    bool setDeliveryFee = false,
    double? deliveryFee,
  }) async {
    await _ordersApiService.updateOrderDetails(
      orderId: orderId,
      customerName: customerName,
      customerPhone: customerPhone,
      deliveryAddress: deliveryAddress,
      note: note,
      setDeliveryFee: setDeliveryFee,
      deliveryFee: deliveryFee,
    );
    await fetchOrders();
  }

  /// Снять строку, которой кухня ещё не видела.
  Future<void> removeItem({
    required String orderId,
    required String itemId,
  }) async {
    await _ordersApiService.removeItem(orderId: orderId, itemId: itemId);
    await fetchOrders();
  }

  /// Перевести заказ между «с собой» и доставкой и перечитать список.
  Future<void> changeOrderType({
    required String orderId,
    required String orderType,
    String? deliveryAddress,
    int? deliveryRegionId,
  }) async {
    await _ordersApiService.changeOrderType(
      orderId: orderId,
      orderType: orderType,
      deliveryAddress: deliveryAddress,
      deliveryRegionId: deliveryRegionId,
    );
    await refreshOrders();
  }

  Future<void> updateItem({
    required String orderId,
    required String itemId,
    int? quantity,
    String? note,
    List<String>? extraIds,
    List<Map<String, dynamic>>? comboSlotSelections,
  }) async {
    await _ordersApiService.updateItem(
      orderId: orderId,
      itemId: itemId,
      quantity: quantity,
      note: note,
      extraIds: extraIds,
      comboSlotSelections: comboSlotSelections,
    );
    await fetchOrders();
  }

  Future<void> settleItemCancel({
    required String orderId,
    required String itemId,
    required bool chargeGuest,
    String? reason,
    String? note,
  }) async {
    await _ordersApiService.settleItemCancel(
      orderId: orderId,
      itemId: itemId,
      chargeGuest: chargeGuest,
      reason: reason,
      note: note,
    );
    await fetchOrders();
  }

  Future<void> rejectItemCancel({
    required String orderId,
    required String itemId,
  }) async {
    await _ordersApiService.rejectItemCancel(orderId: orderId, itemId: itemId);
    await fetchOrders();
  }

  Future<void> acceptPendingItems(String orderId) async {
    await _ordersApiService.acceptPendingItems(orderId: orderId);
    await fetchOrders();
  }

  Future<void> markOrderServed(String orderId) async {
    await _ordersApiService.markOrderServed(orderId: orderId);
    await fetchOrders();
  }

  /// What this order is charged for holding its table, or nothing when the
  /// cashier takes it off at the bill.
  Future<void> setBookingFee(String orderId, double bookingFee) async {
    await _ordersApiService.setBookingFee(
      orderId: orderId,
      bookingFee: bookingFee,
    );
    await fetchOrders();
  }

  /// Влить заказ без стола в другой открытый того же вида; см.
  /// [OrdersApiService.mergeOrder].
  Future<void> mergeOrder(String orderId, String targetOrderId) async {
    await _ordersApiService.mergeOrder(
      orderId: orderId,
      targetOrderId: targetOrderId,
    );
    await fetchOrders();
  }

  Future<void> moveOrderToTable(String orderId, String tableId) async {
    await _ordersApiService.moveOrderToTable(
      orderId: orderId,
      tableId: tableId,
    );
    await fetchOrders();
  }

  Future<void> requestBill(
    String orderId, {
    List<({String itemId, int quantity})>? lines,
  }) async {
    await _ordersApiService.requestBill(
      orderId: orderId,
      lines: lines,
      printerId: await _billPrinterId(),
    );
    await fetchOrders();
  }

  /// Takes the picked lines out into a new order; see
  /// [OrdersApiService.splitOrder].
  /// Splits [lines] off into a new bill and answers where it went, so the
  /// screen can take the cashier to it. A box from 7 Dec 2026 keeps it at the
  /// same table beside the main bill; an older box leaves it on no table,
  /// which only «Все заказы» shows.
  Future<({String? id, String? tableId})> splitOrder(
    String orderId, {
    required List<({String itemId, int quantity})> lines,
    String? tableId,
  }) async {
    final result = await _ordersApiService.splitOrder(
      orderId: orderId,
      lines: lines,
      tableId: tableId,
    );
    await fetchOrders();
    final split = result['split'];
    if (split is! Map) return (id: null, tableId: null);
    return (id: split['id']?.toString(), tableId: split['tableId']?.toString());
  }

  Future<void> payOrder(
    String orderId,
    double amount, {
    String type = 'CASH',
    double? givenAmount,
    String? cardLastFour,
  }) async {
    await _ordersApiService.payOrder(
      orderId: orderId,
      amount: amount,
      type: type,
      givenAmount: givenAmount,
      cardLastFour: cardLastFour,
    );
    await fetchOrders();
  }

  /// The courier has handed a delivery over and did not say so in their
  /// app: the till says it, and the box closes a paid order.
  Future<void> markDelivered(String orderId) async {
    await _ordersApiService.markDelivered(orderId: orderId);
    await fetchOrders();
  }

  /// «Закрыть все заказы» on the «Оплачено курьером» list: every one of
  /// [orders] is said delivered, one after another, through the same box
  /// call as the single "Delivered" button. The courier's money is already on
  /// the till, so nothing is paid here — the box marks the run and the order
  /// DELIVERED and closes the paid order itself.
  ///
  /// One order the box refuses does not stop the rest: the ones that went
  /// through are counted, the others come back with what went wrong. The
  /// list is read again once, at the end.
  Future<({int closed, List<({PosOrder order, Object error})> failed})>
  markDeliveredMany(List<PosOrder> orders) async {
    var closed = 0;
    final failed = <({PosOrder order, Object error})>[];
    for (final order in orders) {
      try {
        await _ordersApiService.markDelivered(orderId: order.id);
        closed++;
      } catch (error) {
        failed.add((order: order, error: error));
      }
    }
    try {
      await fetchOrders();
    } catch (_) {
      // The result is what the cashier needs; the list catches up by socket.
    }
    return (closed: closed, failed: failed);
  }

  /// The food of a failed delivery came back: the courier gets their money
  /// back, and the order is cancelled — or, with [cancel] false, kept for
  /// another courier.
  Future<void> courierReturned(
    String orderId, {
    bool cancel = true,
    bool notTaken = false,
  }) async {
    await _ordersApiService.courierReturned(
      orderId: orderId,
      cancel: cancel,
      notTaken: notTaken,
    );
    await fetchOrders();
  }

  Future<List<Map<String, dynamic>>> paymentsFor(String orderId) =>
      _ordersApiService.listPayments(orderId);

  /// Отменяет оплату и перечитывает заказы: отменённая оплата могла вернуть
  /// закрытый заказ в работу.
  Future<void> voidPayment(String paymentId) async {
    await _ordersApiService.voidPayment(paymentId);
    await fetchOrders();
  }

  /// Closes a bill. [writeOffReason] is what the branch is giving up and why,
  /// and the server insists on it whenever the bill is short.
  Future<void> closeOrder(String orderId, {String? writeOffReason}) async {
    await _ordersApiService.closeOrder(
      orderId: orderId,
      writeOffReason: writeOffReason,
    );
    await fetchOrders();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Stands in for the first page of orders, which is what makes everything
  /// arriving afterwards new.
  @visibleForTesting
  void markLoadedForTest() => _remember(const []);

  /// The socket handler, reachable from a test without a socket.
  @visibleForTesting
  Future<void> handleEventForTest(Map<String, dynamic> payload) =>
      _onStaffEvent(payload);

  Future<void> _onStaffEvent(Map<String, dynamic> payload) async {
    final type = payload['type']?.toString() ?? '';
    debugPrint('[Orders] staff event: $type');

    _noteIfNewOrder(payload);

    final counts = parseOrderCounts(payload['counts']);
    if (counts.isNotEmpty) _tableLessCounts = counts;

    // Show immediately from payload, then reconcile with GET /orders.
    if (type == 'NEW_ORDER_PENDING') {
      final rawOrder = payload['order'];
      if (rawOrder is Map) {
        try {
          final order = PosOrder.fromJson(Map<String, dynamic>.from(rawOrder));
          // Only if the cashier is looking at a list this order belongs in.
          // Splicing it in regardless put another table's bill on screen
          // until the refresh below caught up.
          if (_tableFilter != null && order.tableId != _tableFilter) {
            return;
          }
          if (_orderTypeFilter != null && order.orderType != _orderTypeFilter) {
            return;
          }
          _orders = [
            order,
            ..._orders.where((existing) => existing.id != order.id),
          ];
          // Ensure the new PENDING order is visible in the list.
          if (_statusFilter != null &&
              _statusFilter!.isNotEmpty &&
              _statusFilter != order.orderStatus) {
            _statusFilter = null;
          }
          notifyListeners();
        } catch (error) {
          debugPrint('[Orders] failed to parse socket order: $error');
        }
      }
    }

    try {
      await _refreshForEvent();
    } catch (error) {
      debugPrint('[Orders] softRefresh threw: $error');
    }

    try {
      SystemSound.play(SystemSoundType.alert);
    } catch (_) {}

    _staffEventType = type;
    if (type == 'TABLE_BOOKING_OVERRIDDEN') {
      _bookingOverride = BookingOverride.fromJson(payload['hold']);
    }
    _staffEventMessage = _messageForEvent(type, payload);
    final order = payload['order'];
    final orderMap = order is Map ? order : const {};
    final table = orderMap['table'];
    _staffEventDish = _changedDishName(orderMap);
    _staffEventTable = table is Map ? table['name'] as String? : null;
    _staffEventSeq++;

    if (type == 'NEW_ORDER_PENDING') {
      _ordersBadge++;
    }

    notifyListeners();
  }

  /// The dish an event is about, in the language the console is set to. The
  /// order captured all three when it was taken and the event carries all
  /// three; the English one is the fallback for an older server.
  String? _changedDishName(Map<dynamic, dynamic> order) {
    final localized = switch (LanguageProvider.instance.lang) {
      'ru' => order['changedItemNameRu'],
      'tm' => order['changedItemNameTm'],
      _ => null,
    };
    if (localized is String && localized.trim().isNotEmpty) return localized;
    final fallback = order['changedItemName'];
    return fallback is String && fallback.isNotEmpty ? fallback : null;
  }

  /// Raises the announcement when the event carries an order this console has
  /// not seen before.
  ///
  /// Deliberately not keyed on the event type: an order created through the
  /// API — by an outside system, or by a waiter — arrives as ORDER_UPDATED,
  /// which is indistinguishable from a status moving along. The id is not.
  void _noteIfNewOrder(Map<String, dynamic> payload) {
    if (!_hasLoadedOnce) return;

    final raw = payload['order'];
    if (raw is! Map) return;
    final id = raw['id']?.toString();
    if (id == null || id.isEmpty) return;
    if (!_knownOrderIds.add(id)) return;

    final table = raw['table'];
    final tableName = table is Map ? table['name']?.toString() : null;
    _newOrderNumber = publicOrderNumberText(raw['orderNumber']);
    _newOrderWhere = tableName ?? raw['orderType']?.toString();
    _newOrderId = id;
    _newOrderTableId = raw['tableId']?.toString();
    _newOrderType = raw['orderType']?.toString();
    _newOrderSeq++;
  }

  String _messageForEvent(String type, Map<String, dynamic> payload) {
    switch (type) {
      case 'NEW_ORDER_PENDING':
        final order = payload['order'];
        final number = order is Map ? order['orderNumber'] : null;
        if (number != null) {
          return 'New order #${publicOrderNumberText(number)}';
        }
        return 'New order received';
      case 'GUEST_ITEMS_ADDED':
        final order = payload['order'];
        final number = order is Map ? order['orderNumber'] : null;
        return number != null
            ? 'Guest added to order #${publicOrderNumberText(number)}'
            : 'Guest added to an order';
      case 'KITCHEN_PRINT_FAILED':
        final number = payload['orderNumber'];
        return number != null
            ? 'Kitchen ticket for order '
                  '#${publicOrderNumberText(number)} did not print'
            : 'Kitchen ticket did not print';
      case 'ORDER_ITEM_CANCEL_REQUESTED':
        // Drawn as a banner, which writes its own words — this is only the
        // fallback for anything that still reads the message.
        final order = payload['order'];
        final dish = order is Map ? order['changedItemName'] : null;
        return dish != null ? 'Refusal: $dish' : 'A dish refusal is waiting';
      case 'ORDER_ITEM_READY':
        // The kitchen has put a dish up. Nobody walks out of the kitchen to
        // say so, which is the whole reason this event exists.
        final order = payload['order'];
        final dish = order is Map ? order['changedItemName'] : null;
        return dish != null ? 'Ready: $dish' : 'A dish is ready';
      case 'TABLE_BOOKING_OVERRIDDEN':
        // Drawn as a banner, which writes its own words — this is the fallback.
        final hold = payload['hold'];
        final table = hold is Map ? hold['tableName'] : null;
        return table != null
            ? 'Seated at booked table $table'
            : 'Guests seated at a booked table';
      case 'TABLE_CALL_CREATED':
        return 'Table call';
      case 'TABLE_CALL_RESOLVED':
        return 'Table call resolved';
      default:
        return type.isEmpty ? 'Update received' : type;
    }
  }

  @override
  void dispose() {
    disconnectRealtime();
    super.dispose();
  }
}

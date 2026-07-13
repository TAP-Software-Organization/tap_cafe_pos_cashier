import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/services.dart';

class OrderProvider extends ChangeNotifier {
  final ApiService _apiService;
  final SocketService _socketService;

  // Orders state
  List<Order> _orders = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isConnected = false;
  String? _error;

  // Pagination state
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalOrders = 0;
  int _pageLimit = 20;

  // Filter state (sent to server)
  String? _statusFilter;
  String? _searchQuery;
  DateTime? _dateFrom;
  DateTime? _dateTo;

  // Stream subscriptions
  StreamSubscription<Order>? _newOrderSubscription;
  StreamSubscription<OrderStatusUpdate>? _statusUpdateSubscription;
  StreamSubscription<bool>? _connectionSubscription;

  // Getters
  List<Order> get orders => List.unmodifiable(_orders);
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isConnected => _isConnected;
  String? get error => _error;

  int get currentPage => _currentPage;
  int get totalPages => _totalPages;
  int get totalOrders => _totalOrders;
  int get pageLimit => _pageLimit;
  bool get hasNextPage => _currentPage < _totalPages;

  String? get statusFilter => _statusFilter;
  String? get searchQuery => _searchQuery;
  DateTime? get dateFrom => _dateFrom;
  DateTime? get dateTo => _dateTo;

  /// Filtered getters still work on the local page for convenience
  List<Order> get pendingOrders =>
      _orders.where((order) => order.status == OrderStatus.pending).toList();

  List<Order> get acceptedOrders =>
      _orders.where((order) => order.status == OrderStatus.accepted).toList();

  List<Order> get cancelledOrders =>
      _orders.where((order) => order.status == OrderStatus.cancelled).toList();

  List<Order> get activeOrders => _orders
      .where(
        (order) =>
            order.status == OrderStatus.pending ||
            order.status == OrderStatus.accepted,
      )
      .toList();

  List<Order> getOrdersByType(OrderType type) =>
      _orders.where((order) => order.type == type).toList();

  int get pendingOrdersCount => pendingOrders.length;
  int get acceptedOrdersCount => acceptedOrders.length;

  bool _initialized = false;

  OrderProvider({ApiService? apiService, SocketService? socketService})
    : _apiService = apiService ?? ApiService(),
      _socketService = socketService ?? SocketService();

  /// Connects the order socket and performs the first orders fetch (both of
  /// which go through [ApiService]/[SocketService]). Only runs once per
  /// instance — call this when cashier-mode features (Orders tab, live
  /// order updates) are actually needed, not eagerly at app startup.
  Future<void> ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    await _initialize();
  }

  Future<void> _initialize() async {
    _socketService.connect();

    _connectionSubscription = _socketService.connectionStatusStream.listen((
      connected,
    ) {
      _isConnected = connected;
      notifyListeners();

      if (connected) {
        print('✅ OrderProvider: Connected to socket server');
      } else {
        print('❌ OrderProvider: Disconnected from socket server');
      }
    });

    _newOrderSubscription = _socketService.newOrderStream.listen(
      (order) {
        print('📥 OrderProvider: New order received - #${order.id}');
        _addOrUpdateOrder(order);
      },
      onError: (error) {
        print('❌ OrderProvider: Error in new order stream - $error');
      },
    );

    _statusUpdateSubscription = _socketService.orderStatusUpdateStream.listen(
      (update) {
        print(
          '📝 OrderProvider: Order status update - #${update.orderId} -> ${update.status}',
        );
        _updateOrderStatus(update.orderId, update.status);
      },
      onError: (error) {
        print('❌ OrderProvider: Error in status update stream - $error');
      },
    );

    await fetchOrders();
  }

  /// Apply filters — resets list and loads page 1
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
    await _resetAndFetch();
  }

  Future<void> setStatusFilter(String? status) async {
    _statusFilter = status;
    await _resetAndFetch();
  }

  Future<void> setSearch(String? query) async {
    _searchQuery = query;
    await _resetAndFetch();
  }

  Future<void> setDateRange(DateTime? from, DateTime? to) async {
    _dateFrom = from;
    _dateTo = to;
    await _resetAndFetch();
  }

  /// Load the next page and append items to the existing list
  Future<void> loadNextPage() async {
    if (!hasNextPage || _isLoadingMore) return;

    try {
      _isLoadingMore = true;
      notifyListeners();

      final result = await _apiService.fetchOrders(
        page: _currentPage + 1,
        limit: _pageLimit,
        status: _statusFilter,
        search: _searchQuery,
        dateFrom: _dateFrom,
        dateTo: _dateTo,
      );

      _orders = [..._orders, ...result.items];
      _totalPages = result.totalPages;
      _totalOrders = result.total;
      _currentPage = result.page;
      _isLoadingMore = false;

      print(
        '✅ OrderProvider: Loaded page $_currentPage/$_totalPages, '
        'now ${_orders.length} orders in list',
      );
      notifyListeners();
    } catch (e) {
      _isLoadingMore = false;
      print('❌ OrderProvider: Error loading next page - $e');
      notifyListeners();
    }
  }

  /// Reset to page 1, clear list, and fetch fresh
  Future<void> _resetAndFetch() async {
    _currentPage = 1;
    _orders = [];
    await fetchOrders();
  }

  /// Fetch orders (page 1 / refresh). Replaces the current list.
  Future<void> fetchOrders() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      print('🔄 OrderProvider: Fetching orders page=$_currentPage ...');
      final result = await _apiService.fetchOrders(
        page: _currentPage,
        limit: _pageLimit,
        status: _statusFilter,
        search: _searchQuery,
        dateFrom: _dateFrom,
        dateTo: _dateTo,
      );

      _orders = result.items;
      _totalPages = result.totalPages;
      _totalOrders = result.total;
      _currentPage = result.page;
      _isLoading = false;
      _error = null;

      print(
        '✅ OrderProvider: Fetched ${_orders.length} orders '
        '(page $_currentPage/$_totalPages, total $_totalOrders)',
      );
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      print('❌ OrderProvider: Error fetching orders - $e');
      notifyListeners();
      rethrow;
    }
  }

  /// Pull-to-refresh: reset to page 1
  Future<void> refreshOrders() async {
    _currentPage = 1;
    await fetchOrders();
  }

  /// Polling-safe refresh: fetches page 1 and merges into the existing list
  /// without resetting pagination state.
  Future<void> softRefresh() async {
    try {
      final result = await _apiService.fetchOrders(
        page: 1,
        limit: _pageLimit,
        status: _statusFilter,
        search: _searchQuery,
        dateFrom: _dateFrom,
        dateTo: _dateTo,
      );

      _totalPages = result.totalPages;
      _totalOrders = result.total;

      for (final order in result.items) {
        final index = _orders.indexWhere((o) => o.id == order.id);
        if (index != -1) {
          _orders[index] = order;
        } else {
          _orders.insert(0, order);
        }
      }

      notifyListeners();
    } catch (e) {
      print('❌ OrderProvider: Error in soft refresh - $e');
    }
  }

  Future<void> acceptOrder(int orderId) async {
    try {
      print('✅ OrderProvider: Accepting order #$orderId');
      _updateOrderStatusLocally(orderId, OrderStatus.accepted);
      final updatedOrder = await _apiService.updateStatus(
        orderId, 
        OrderStatus.accepted,
      );
      _addOrUpdateOrder(updatedOrder);
      print('✅ OrderProvider: Order #$orderId accepted successfully');
    } catch (e) {
      print('❌ OrderProvider: Error accepting order #$orderId - $e');
      await fetchOrders();
      rethrow;
    }
  }
  
  Future<void> cancelOrder(int orderId) async {
    try {
      print('❌ OrderProvider: Cancelling order #$orderId');
      _updateOrderStatusLocally(orderId, OrderStatus.cancelled);
      final updatedOrder = await _apiService.updateStatus(
        orderId,
        OrderStatus.cancelled,
      );
      _addOrUpdateOrder(updatedOrder);
      print('✅ OrderProvider: Order #$orderId cancelled successfully');
    } catch (e) {
      print('❌ OrderProvider: Error cancelling order #$orderId - $e');
      await fetchOrders();
      rethrow;
    }
  }

  Future<void> deleteOrder(int orderId) async {
    try {
      print('🗑️ OrderProvider: Deleting order #$orderId');
      _orders.removeWhere((order) => order.id == orderId);
      notifyListeners();
      await _apiService.deleteOrder(orderId);
      print('✅ OrderProvider: Order #$orderId deleted successfully');
    } catch (e) {
      print('❌ OrderProvider: Error deleting order #$orderId - $e');
      await fetchOrders();
      rethrow;
    }
  }

  Order? getOrderById(int orderId) {
    try {
      return _orders.firstWhere((order) => order.id == orderId);
    } catch (e) {
      return null;
    }
  }

  void _addOrUpdateOrder(Order order) {
    final index = _orders.indexWhere((o) => o.id == order.id);

    if (index != -1) {
      _orders[index] = order;
    } else {
      _orders.insert(0, order);
    }

    notifyListeners();
  }

  void _updateOrderStatus(int orderId, String status) {
    final index = _orders.indexWhere((o) => o.id == orderId);

    if (index != -1) {
      try {
        final orderStatus = OrderStatus.fromString(status);
        _orders[index] = _orders[index].copyWith(
          status: orderStatus,
          updatedAt: DateTime.now(),
        );
        notifyListeners();
      } catch (e) {
        print('❌ OrderProvider: Invalid status string - $status');
      }
    }
  }

  void _updateOrderStatusLocally(int orderId, OrderStatus status) {
    final index = _orders.indexWhere((o) => o.id == orderId);

    if (index != -1) {
      _orders[index] = _orders[index].copyWith(
        status: status,
        updatedAt: DateTime.now(),
      );
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void sortByNewest() {
    _orders.sort((a, b) {
      if (a.createdAt == null || b.createdAt == null) return 0;
      return b.createdAt!.compareTo(a.createdAt!);
    });
    notifyListeners();
  }

  void sortByOldest() {
    _orders.sort((a, b) {
      if (a.createdAt == null || b.createdAt == null) return 0;
      return a.createdAt!.compareTo(b.createdAt!);
    });
    notifyListeners();
  }

  void sortByAmount() {
    _orders.sort((a, b) => b.items.length.compareTo(a.items.length));
    notifyListeners();
  }

  @override
  void dispose() {
    print('🧹 OrderProvider: Disposing...');
    _newOrderSubscription?.cancel();
    _statusUpdateSubscription?.cancel();
    _connectionSubscription?.cancel();
    _socketService.dispose();
    super.dispose();
  }
}

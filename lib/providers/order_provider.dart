import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/pos_order.dart';
import '../services/auth_service.dart';
import '../services/orders_api_service.dart';
import '../services/socket_service.dart';

class OrderProvider extends ChangeNotifier {
  OrderProvider({
    OrdersApiService? ordersApiService,
    SocketService? socketService,
    AuthService? authService,
  })  : _ordersApiService = ordersApiService ?? OrdersApiService(),
        _socketService = socketService ?? SocketService.instance,
        _authService = authService ?? AuthService.instance;

  final OrdersApiService _ordersApiService;
  final SocketService _socketService;
  final AuthService _authService;

  StreamSubscription<Map<String, dynamic>>? _eventSub;
  StreamSubscription<bool>? _connectionSub;

  List<PosOrder> _orders = [];
  bool _isLoading = false;
  bool _isConnected = false;
  String? _error;
  String? _statusFilter;
  String? _searchQuery;
  DateTime? _dateFrom;
  DateTime? _dateTo;

  /// Bumps on each staff-event so the dashboard can react (toast / tab switch).
  int _staffEventSeq = 0;
  String? _staffEventMessage;
  String? _staffEventType;
  int _ordersBadge = 0;

  List<PosOrder> get orders => List.unmodifiable(_filteredOrders);
  bool get isLoading => _isLoading;
  bool get isLoadingMore => false;
  bool get isConnected => _isConnected;
  String? get error => _error;
  bool get hasNextPage => false;

  int get currentPage => 1;
  int get totalPages => 1;
  int get totalOrders => _filteredOrders.length;
  int get pageLimit => _filteredOrders.length;

  String? get statusFilter => _statusFilter;
  String? get searchQuery => _searchQuery;
  DateTime? get dateFrom => _dateFrom;
  DateTime? get dateTo => _dateTo;

  int get staffEventSeq => _staffEventSeq;
  String? get staffEventMessage => _staffEventMessage;
  String? get staffEventType => _staffEventType;
  int get ordersBadge => _ordersBadge;

  List<PosOrder> get _filteredOrders {
    var result = List<PosOrder>.from(_orders);

    if (_statusFilter != null && _statusFilter!.isNotEmpty) {
      result = result
          .where((order) => order.orderStatus == _statusFilter)
          .toList();
    }

    if (_searchQuery != null && _searchQuery!.trim().isNotEmpty) {
      final query = _searchQuery!.trim().toLowerCase();
      result = result.where((order) {
        return order.id.toLowerCase().contains(query) ||
            order.orderNumber.toString().contains(query) ||
            (order.customerName?.toLowerCase().contains(query) ?? false) ||
            (order.note?.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    if (_dateFrom != null) {
      result = result.where((order) {
        final createdAt = order.createdAt;
        if (createdAt == null) return false;
        return !createdAt.isBefore(
          DateTime(_dateFrom!.year, _dateFrom!.month, _dateFrom!.day),
        );
      }).toList();
    }

    if (_dateTo != null) {
      result = result.where((order) {
        final createdAt = order.createdAt;
        if (createdAt == null) return false;
        final end = DateTime(
          _dateTo!.year,
          _dateTo!.month,
          _dateTo!.day,
          23,
          59,
          59,
          999,
        );
        return !createdAt.isAfter(end);
      }).toList();
    }

    result.sort((a, b) {
      final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

    return result;
  }

  Future<void> ensureInitialized() async {
    await fetchOrders();
  }

  void connectRealtime() {
    final token = _authService.accessToken;
    if (token == null || token.isEmpty) return;

    // Keep a single subscription even if connectRealtime is called again.
    _connectionSub ??=
        _socketService.connectionStatusStream.listen((connected) {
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
    notifyListeners();
  }

  Future<void> setStatusFilter(String? status) async {
    _statusFilter = status;
    notifyListeners();
  }

  Future<void> setSearch(String? query) async {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> setDateRange(DateTime? from, DateTime? to) async {
    _dateFrom = from;
    _dateTo = to;
    notifyListeners();
  }

  Future<void> loadNextPage() async {}

  Future<void> fetchOrders() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _orders = await _ordersApiService.fetchOrders();
      _error = null;
    } catch (error) {
      _error = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshOrders() => fetchOrders();

  /// Quiet refresh used by socket events (no full-screen loading flash).
  Future<void> softRefresh() async {
    try {
      _orders = await _ordersApiService.fetchOrders();
      _error = null;
      notifyListeners();
    } catch (error) {
      debugPrint('[Orders] softRefresh failed: $error');
    }
  }

  Future<void> acceptOrder(int orderId) async {
    throw UnimplementedError('Order actions are not connected yet.');
  }

  Future<void> cancelOrder(String orderId, {String reason = ''}) async {
    await _ordersApiService.cancelOrder(
      orderId: orderId,
      reason: reason.trim().isEmpty ? 'Cancelled by staff' : reason.trim(),
    );
    await fetchOrders();
  }

  Future<void> closeOrder(String orderId) async {
    await _ordersApiService.closeOrder(orderId: orderId);
    await fetchOrders();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> _onStaffEvent(Map<String, dynamic> payload) async {
    final type = payload['type']?.toString() ?? '';
    debugPrint('[Orders] staff event: $type');

    // Show immediately from payload, then reconcile with GET /orders.
    if (type == 'NEW_ORDER_PENDING') {
      final rawOrder = payload['order'];
      if (rawOrder is Map) {
        try {
          final order = PosOrder.fromJson(
            Map<String, dynamic>.from(rawOrder),
          );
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
      await softRefresh();
    } catch (error) {
      debugPrint('[Orders] softRefresh threw: $error');
    }

    try {
      SystemSound.play(SystemSoundType.alert);
    } catch (_) {}

    _staffEventType = type;
    _staffEventMessage = _messageForEvent(type, payload);
    _staffEventSeq++;

    if (type == 'NEW_ORDER_PENDING') {
      _ordersBadge++;
    }

    notifyListeners();
  }

  String _messageForEvent(String type, Map<String, dynamic> payload) {
    switch (type) {
      case 'NEW_ORDER_PENDING':
        final order = payload['order'];
        final number = order is Map ? order['orderNumber'] : null;
        if (number != null) return 'New order #$number';
        return 'New order received';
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

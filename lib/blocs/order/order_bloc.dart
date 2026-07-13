import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import 'order_event.dart';
import 'order_state.dart';

class OrderBloc extends Bloc<OrderEvent, OrderState> {
  final ApiService _apiService;
  final SocketService _socketService;

  StreamSubscription<Order>? _newOrderSubscription;
  StreamSubscription<OrderStatusUpdate>? _statusUpdateSubscription;
  StreamSubscription<bool>? _connectionSubscription;

  OrderBloc({ApiService? apiService, SocketService? socketService})
    : _apiService = apiService ?? ApiService(),
      _socketService = socketService ?? SocketService(),
      super(const OrderState()) {
    on<OrderFetchOrders>(_onFetchOrders);
    on<OrderFetchById>(_onFetchById);
    on<OrderUpdateStatus>(_onUpdateStatus);
    on<OrderAccept>(_onAccept);
    on<OrderCancel>(_onCancel);
    on<OrderDelete>(_onDelete);
    on<OrderRefresh>(_onRefresh);
    on<OrderFilterByStatus>(_onFilterByStatus);
    on<OrderFilterByType>(_onFilterByType);
    on<OrderConnectSocket>(_onConnectSocket);
    on<OrderDisconnectSocket>(_onDisconnectSocket);
    on<OrderNewOrderReceived>(_onNewOrderReceived);
    on<OrderStatusUpdateReceived>(_onStatusUpdateReceived);
    on<OrderSocketConnectionChanged>(_onSocketConnectionChanged);

    // Auto-connect socket on initialization
    add(const OrderConnectSocket());
  }

  @override
  Future<void> close() {
    _newOrderSubscription?.cancel();
    _statusUpdateSubscription?.cancel();
    _connectionSubscription?.cancel();
    return super.close();
  }

  Future<void> _onFetchOrders(
    OrderFetchOrders event,
    Emitter<OrderState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: null, successMessage: null));

    try {
      final orders = await _apiService.fetchOrders();
      emit(state.copyWith(orders: orders.items, isLoading: false, error: null));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onFetchById(
    OrderFetchById event,
    Emitter<OrderState> emit,
  ) async {
    try {
      final order = await _apiService.fetchOrderById(event.orderId);
      emit(state.copyWith(selectedOrder: order));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onUpdateStatus(
    OrderUpdateStatus event,
    Emitter<OrderState> emit,
  ) async {
    emit(state.copyWith(isUpdating: true, error: null, successMessage: null));

    try {
      final updatedOrder = await _apiService.updateStatus(
        event.orderId,
        event.status,
      );

      // Update order in list
      final updatedOrders = state.orders.map((order) {
        return order.id == event.orderId ? updatedOrder : order;
      }).toList();

      emit(
        state.copyWith(
          orders: updatedOrders,
          selectedOrder: state.selectedOrder?.id == event.orderId
              ? updatedOrder
              : state.selectedOrder,
          isUpdating: false,
          successMessage: 'Order status updated',
        ),
      );
    } catch (e) {
      emit(state.copyWith(isUpdating: false, error: e.toString()));
    }
  }

  Future<void> _onAccept(OrderAccept event, Emitter<OrderState> emit) async {
    add(
      OrderUpdateStatus(orderId: event.orderId, status: OrderStatus.accepted),
    );
  }

  Future<void> _onCancel(OrderCancel event, Emitter<OrderState> emit) async {
    add(
      OrderUpdateStatus(orderId: event.orderId, status: OrderStatus.cancelled),
    );
  }

  Future<void> _onDelete(OrderDelete event, Emitter<OrderState> emit) async {
    emit(state.copyWith(isDeleting: true, error: null, successMessage: null));

    try {
      await _apiService.deleteOrder(event.orderId);

      // Remove from orders list
      final updatedOrders = state.orders
          .where((order) => order.id != event.orderId)
          .toList();

      emit(
        state.copyWith(
          orders: updatedOrders,
          selectedOrder: state.selectedOrder?.id == event.orderId
              ? null
              : state.selectedOrder,
          isDeleting: false,
          successMessage: 'Order deleted successfully',
        ),
      );
    } catch (e) {
      emit(state.copyWith(isDeleting: false, error: e.toString()));
    }
  }

  Future<void> _onRefresh(OrderRefresh event, Emitter<OrderState> emit) async {
    emit(state.copyWith(isRefreshing: true, error: null, successMessage: null));

    try {
      final orders = await _apiService.fetchOrders();
      emit(state.copyWith(orders: orders.items, isRefreshing: false, error: null));
    } catch (e) {
      emit(state.copyWith(isRefreshing: false, error: e.toString()));
    }
  }

  void _onFilterByStatus(OrderFilterByStatus event, Emitter<OrderState> emit) {
    emit(state.copyWith(filterStatus: event.status));
  }

  void _onFilterByType(OrderFilterByType event, Emitter<OrderState> emit) {
    emit(state.copyWith(filterType: event.type));
  }

  void _onConnectSocket(OrderConnectSocket event, Emitter<OrderState> emit) {
    _socketService.connect();

    // Listen to connection status. Note: this callback can fire long after
    // this handler has returned, so it must go through `add()` (a new
    // event) rather than calling `emit()` directly — calling `emit()` after
    // the handler completes throws (Emitter is closed once the handler
    // that created it finishes).
    _connectionSubscription?.cancel();
    _connectionSubscription = _socketService.connectionStatusStream.listen((
      connected,
    ) {
      add(OrderSocketConnectionChanged(connected));
    });

    // Listen for new orders
    _newOrderSubscription?.cancel();
    _newOrderSubscription = _socketService.newOrderStream.listen((order) {
      add(OrderNewOrderReceived(order));
    });

    // Listen for status updates
    _statusUpdateSubscription?.cancel();
    _statusUpdateSubscription = _socketService.orderStatusUpdateStream.listen((
      update,
    ) {
      add(
        OrderStatusUpdateReceived(
          orderId: update.orderId,
          status: OrderStatus.fromString(update.status),
        ),
      );
    });
  }

  void _onSocketConnectionChanged(
    OrderSocketConnectionChanged event,
    Emitter<OrderState> emit,
  ) {
    emit(state.copyWith(isSocketConnected: event.isConnected));
  }

  void _onDisconnectSocket(
    OrderDisconnectSocket event,
    Emitter<OrderState> emit,
  ) {
    _newOrderSubscription?.cancel();
    _statusUpdateSubscription?.cancel();
    _connectionSubscription?.cancel();
    emit(state.copyWith(isSocketConnected: false));
  }

  void _onNewOrderReceived(
    OrderNewOrderReceived event,
    Emitter<OrderState> emit,
  ) {
    print('🔔 New order received via socket, fetching all orders...');
    // Fetch all orders to ensure sync with server
    add(const OrderFetchOrders());
  }

  void _onStatusUpdateReceived(
    OrderStatusUpdateReceived event,
    Emitter<OrderState> emit,
  ) {
    // Update order status in list
    final updatedOrders = state.orders.map((order) {
      if (order.id == event.orderId) {
        return order.copyWith(status: event.status);
      }
      return order;
    }).toList();

    emit(
      state.copyWith(
        orders: updatedOrders,
        selectedOrder: state.selectedOrder?.id == event.orderId
            ? state.selectedOrder!.copyWith(status: event.status)
            : state.selectedOrder,
      ),
    );
  }
}

import 'package:equatable/equatable.dart';
import '../../models/models.dart';

class OrderState extends Equatable {
  final List<Order> orders;
  final Order? selectedOrder;
  final OrderStatus? filterStatus;
  final OrderType? filterType;
  final bool isLoading;
  final bool isRefreshing;
  final bool isCreating;
  final bool isUpdating;
  final bool isDeleting;
  final bool isSocketConnected;
  final String? error;
  final String? successMessage;

  const OrderState({
    this.orders = const [],
    this.selectedOrder,
    this.filterStatus,
    this.filterType,
    this.isLoading = false,
    this.isRefreshing = false,
    this.isCreating = false,
    this.isUpdating = false,
    this.isDeleting = false,
    this.isSocketConnected = false,
    this.error,
    this.successMessage,
  });

  OrderState copyWith({
    List<Order>? orders,
    Order? selectedOrder,
    OrderStatus? filterStatus,
    OrderType? filterType,
    bool? isLoading,
    bool? isRefreshing,
    bool? isCreating,
    bool? isUpdating,
    bool? isDeleting,
    bool? isSocketConnected,
    String? error,
    String? successMessage,
  }) {
    return OrderState(
      orders: orders ?? this.orders,
      selectedOrder: selectedOrder ?? this.selectedOrder,
      filterStatus: filterStatus ?? this.filterStatus,
      filterType: filterType ?? this.filterType,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isCreating: isCreating ?? this.isCreating,
      isUpdating: isUpdating ?? this.isUpdating,
      isDeleting: isDeleting ?? this.isDeleting,
      isSocketConnected: isSocketConnected ?? this.isSocketConnected,
      error: error ?? this.error,
      successMessage: successMessage ?? this.successMessage,
    );
  }

  /// Get filtered orders
  List<Order> get filteredOrders {
    var filtered = orders;

    // Filter by status
    if (filterStatus != null) {
      filtered = filtered.where((o) => o.status == filterStatus).toList();
    }

    // Filter by type
    if (filterType != null) {
      filtered = filtered.where((o) => o.type == filterType).toList();
    }

    return filtered;
  }

  /// Get pending orders
  List<Order> get pendingOrders =>
      orders.where((o) => o.status == OrderStatus.pending).toList();

  /// Get accepted orders
  List<Order> get acceptedOrders =>
      orders.where((o) => o.status == OrderStatus.accepted).toList();

  /// Get cancelled orders
  List<Order> get cancelledOrders =>
      orders.where((o) => o.status == OrderStatus.cancelled).toList();

  /// Get active orders (pending + accepted)
  List<Order> get activeOrders => orders
      .where((o) =>
          o.status == OrderStatus.pending || o.status == OrderStatus.accepted)
      .toList();

  /// Get orders by type
  List<Order> getOrdersByType(OrderType type) =>
      orders.where((o) => o.type == type).toList();

  /// Get total count
  int get totalCount => orders.length;

  /// Get pending count
  int get pendingCount => pendingOrders.length;

  /// Get accepted count
  int get acceptedCount => acceptedOrders.length;

  @override
  List<Object?> get props => [
        orders,
        selectedOrder,
        filterStatus,
        filterType,
        isLoading,
        isRefreshing,
        isCreating,
        isUpdating,
        isDeleting,
        isSocketConnected,
        error,
        successMessage,
      ];
}


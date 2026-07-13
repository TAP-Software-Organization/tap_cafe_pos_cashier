import 'package:equatable/equatable.dart';
import '../../models/models.dart';

abstract class OrderEvent extends Equatable {
  const OrderEvent();

  @override
  List<Object?> get props => [];
}

/// Fetch all orders
class OrderFetchOrders extends OrderEvent {
  const OrderFetchOrders();
}

/// Fetch order by ID
class OrderFetchById extends OrderEvent {
  final int orderId;

  const OrderFetchById(this.orderId);

  @override
  List<Object?> get props => [orderId];
}

/// Create a new order
class OrderCreate extends OrderEvent {
  final Order order;

  const OrderCreate(this.order);

  @override
  List<Object?> get props => [order];
}

/// Update order status
class OrderUpdateStatus extends OrderEvent {
  final int orderId;
  final OrderStatus status;

  const OrderUpdateStatus({
    required this.orderId,
    required this.status,
  });

  @override
  List<Object?> get props => [orderId, status];
}

/// Accept an order
class OrderAccept extends OrderEvent {
  final int orderId;

  const OrderAccept(this.orderId);

  @override
  List<Object?> get props => [orderId];
}

/// Cancel an order
class OrderCancel extends OrderEvent {
  final int orderId;

  const OrderCancel(this.orderId);

  @override
  List<Object?> get props => [orderId];
}

/// Delete an order
class OrderDelete extends OrderEvent {
  final int orderId;

  const OrderDelete(this.orderId);

  @override
  List<Object?> get props => [orderId];
}

/// Refresh orders list
class OrderRefresh extends OrderEvent {
  const OrderRefresh();
}

/// Filter orders by status
class OrderFilterByStatus extends OrderEvent {
  final OrderStatus? status;

  const OrderFilterByStatus(this.status);

  @override
  List<Object?> get props => [status];
}

/// Filter orders by type
class OrderFilterByType extends OrderEvent {
  final OrderType? type;

  const OrderFilterByType(this.type);

  @override
  List<Object?> get props => [type];
}

/// Connect to socket for real-time updates
class OrderConnectSocket extends OrderEvent {
  const OrderConnectSocket();
}

/// Disconnect from socket
class OrderDisconnectSocket extends OrderEvent {
  const OrderDisconnectSocket();
}

/// New order received from socket
class OrderNewOrderReceived extends OrderEvent {
  final Order order;

  const OrderNewOrderReceived(this.order);

  @override
  List<Object?> get props => [order];
}

/// Order status update received from socket
class OrderStatusUpdateReceived extends OrderEvent {
  final int orderId;
  final OrderStatus status;

  const OrderStatusUpdateReceived({
    required this.orderId,
    required this.status,
  });

  @override
  List<Object?> get props => [orderId, status];
}

/// Internal: socket connection status changed (connected/disconnected).
class OrderSocketConnectionChanged extends OrderEvent {
  final bool isConnected;

  const OrderSocketConnectionChanged(this.isConnected);

  @override
  List<Object?> get props => [isConnected];
}


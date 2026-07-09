import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../models/order.dart';

class SocketService {
  static const String defaultUrl = 'ws://192.168.100.200:3000';
  // static const String defaultUrl = 'ws://localhost:3000';

  io.Socket? _socket;
  final String serverUrl;

  // Stream controllers for broadcasting events
  final _newOrderController = StreamController<Order>.broadcast();
  final _orderStatusUpdateController =
      StreamController<OrderStatusUpdate>.broadcast();
  final _connectionStatusController = StreamController<bool>.broadcast();

  // Streams for UI to listen to
  Stream<Order> get newOrderStream => _newOrderController.stream;
  Stream<OrderStatusUpdate> get orderStatusUpdateStream =>
      _orderStatusUpdateController.stream;
  Stream<bool> get connectionStatusStream => _connectionStatusController.stream;

  bool get isConnected => _socket?.connected ?? false;

  SocketService({String? customUrl}) : serverUrl = customUrl ?? defaultUrl;

  /// Connect to the Socket.IO server
  void connect() {
    if (_socket != null && _socket!.connected) {
      print('⚡ Socket already connected');
      return;
    }

    print('⚡ Connecting to socket server: $serverUrl');

    _socket = io.io(
      serverUrl,
      io.OptionBuilder()
          .setTransports(['websocket']) // Use WebSocket transport
          .disableAutoConnect() // Manually control connection
          .setReconnectionAttempts(5) // Retry 5 times
          .setReconnectionDelay(2000) // Wait 2 seconds between retries
          .setReconnectionDelayMax(5000) // Max 5 seconds delay
          .enableForceNew() // Force new connection
          .build(),
    );

    _setupSocketListeners();
    _socket!.connect();
  }

  /// Set up all socket event listeners
  void _setupSocketListeners() {
    if (_socket == null) return;

    // Connection events
    _socket!.onConnect((_) {
      print('✅ Socket connected successfully');
      _connectionStatusController.add(true);
    });

    _socket!.onDisconnect((_) {
      print('❌ Socket disconnected');
      _connectionStatusController.add(false);
    });

    _socket!.onConnectError((error) {
      print('❌ Socket connection error: $error');
      _connectionStatusController.add(false);
    });

    _socket!.onError((error) {
      print('❌ Socket error: $error');
    });

    _socket!.onReconnect((attempt) {
      print('🔄 Socket reconnecting... Attempt: $attempt');
    });

    _socket!.onReconnectError((error) {
      print('❌ Socket reconnection error: $error');
    });

    _socket!.onReconnectFailed((_) {
      print('❌ Socket reconnection failed');
      _connectionStatusController.add(false);
    });

    // Business logic events
    _socket!.on('new_order', (data) {
      print('📥 New order received: $data');
      try {
        final order = Order.fromJson(data as Map<String, dynamic>);
        _newOrderController.add(order);
      } catch (e) {
        print('❌ Error parsing new order: $e');
      }
    });

    _socket!.on('order_status_updated', (data) {
      print('📥 Order status updated: $data');
      try {
        final update = OrderStatusUpdate.fromJson(data as Map<String, dynamic>);
        _orderStatusUpdateController.add(update);
      } catch (e) {
        print('❌ Error parsing order status update: $e');
      }
    });

    _socket!.on('order_cancelled', (data) {
      print('📥 Order cancelled: $data');
      try {
        final update = OrderStatusUpdate(
          orderId: (data['orderId'] ?? data['id']) as int,
          status: 'Cancelled',
          timestamp: DateTime.now(),
        );
        _orderStatusUpdateController.add(update);
      } catch (e) {
        print('❌ Error parsing order cancellation: $e');
      }
    });

    _socket!.on('order_accepted', (data) {
      print('📥 Order accepted: $data');
      try {
        final update = OrderStatusUpdate(
          orderId: (data['orderId'] ?? data['id']) as int,
          status: 'Accepted',
          timestamp: DateTime.now(),
        );
        _orderStatusUpdateController.add(update);
      } catch (e) {
        print('❌ Error parsing order acceptance: $e');
      }
    });
  }

  /// Emit an event to the server
  void emit(String event, dynamic data) {
    if (_socket == null || !_socket!.connected) {
      print('❌ Cannot emit: Socket not connected');
      return;
    }

    print('📤 Emitting event: $event with data: $data');
    _socket!.emit(event, data);
  }

  /// Listen to a custom event
  void on(String event, Function(dynamic) callback) {
    if (_socket == null) {
      print('❌ Cannot listen: Socket not initialized');
      return;
    }

    _socket!.on(event, callback);
  }

  /// Remove a listener for an event
  void off(String event) {
    if (_socket == null) return;
    _socket!.off(event);
  }

  /// Disconnect from the socket server
  void disconnect() {
    if (_socket == null) return;

    print('⚡ Disconnecting socket...');
    _socket!.disconnect();
    _socket!.dispose();
    _socket = null;
    _connectionStatusController.add(false);
  }

  /// Clean up resources
  void dispose() {
    disconnect();
    _newOrderController.close();
    _orderStatusUpdateController.close();
    _connectionStatusController.close();
  }

  /// Join a specific room (if your backend supports rooms)
  void joinRoom(String roomName) {
    emit('join_room', {'room': roomName});
  }

  /// Leave a specific room
  void leaveRoom(String roomName) {
    emit('leave_room', {'room': roomName});
  }

  /// Send a ping to check connection
  void ping() {
    emit('ping', {'timestamp': DateTime.now().toIso8601String()});
  }
}

/// Model for order status updates
class OrderStatusUpdate {
  final int orderId;
  final String status;
  final DateTime timestamp;
  final String? notes;

  OrderStatusUpdate({
    required this.orderId,
    required this.status,
    required this.timestamp,
    this.notes,
  });

  factory OrderStatusUpdate.fromJson(Map<String, dynamic> json) {
    return OrderStatusUpdate(
      orderId: (json['orderId'] ?? json['order_id'] ?? json['id']) as int,
      status: json['status'] as String,
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'status': status,
      'timestamp': timestamp.toIso8601String(),
      if (notes != null) 'notes': notes,
    };
  }
}

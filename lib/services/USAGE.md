# Services Usage Guide

## API Service

The `ApiService` provides REST API methods for interacting with the BayTown backend.

### Initialization

```dart
import 'package:baytown_admin/services/api_service.dart';

final apiService = ApiService();
// Or with custom URL:
final apiService = ApiService(customBaseUrl: 'https://api.baytown.com');
```

### Fetching Orders

```dart
try {
  final orders = await apiService.fetchOrders();
  print('Fetched ${orders.length} orders');
  
  for (var order in orders) {
    print('Order #${order.id}: ${order.typeDisplay} - ${order.status}');
  }
} catch (e) {
  print('Error fetching orders: $e');
}
```

### Updating Order Status

```dart
try {
  // Accept an order
  final updatedOrder = await apiService.updateStatus(orderId, 'Accepted');
  print('Order accepted: ${updatedOrder.id}');
  
  // Cancel an order
  final cancelledOrder = await apiService.updateStatus(orderId, 'Cancelled');
  print('Order cancelled: ${cancelledOrder.id}');
} catch (e) {
  print('Error updating order: $e');
}
```

### Creating a Manual Order

```dart
import 'package:baytown_admin/models/models.dart';

try {
  final newOrder = Order(
    type: OrderType.dineIn,
    status: OrderStatus.pending,
    items: [
      OrderItem(
        productId: 1,
        quantity: 2,
        price: 9.99,
        notes: 'Extra cheese',
      ),
    ],
    totalAmount: 19.98,
    tableNumber: '5',
    customerName: 'John Doe',
  );
  
  final createdOrder = await apiService.createOrder(newOrder);
  print('Order created: ${createdOrder.id}');
} catch (e) {
  print('Error creating order: $e');
}
```

### Fetching Products

```dart
try {
  final products = await apiService.getProducts();
  print('Fetched ${products.length} products');
  
  for (var product in products) {
    print('${product.name}: \$${product.price}');
  }
} catch (e) {
  print('Error fetching products: $e');
}
```

---

## Socket Service

The `SocketService` provides real-time updates using Socket.IO for live order notifications.

### Initialization

```dart
import 'package:baytown_admin/services/socket_service.dart';

final socketService = SocketService();
// Or with custom URL:
final socketService = SocketService(customUrl: 'https://api.baytown.com');
```

### Connecting to Server

```dart
socketService.connect();
```

### Listening for New Orders

```dart
socketService.newOrderStream.listen((order) {
  print('🔔 New order received!');
  print('Order #${order.id}: ${order.typeDisplay}');
  print('Items: ${order.items.length}');
  print('Total: \$${order.totalAmount}');
  
  // Update UI or trigger notification
  _showNotification(order);
  _addOrderToList(order);
});
```

### Listening for Order Status Updates

```dart
socketService.orderStatusUpdateStream.listen((update) {
  print('📝 Order #${update.orderId} status changed to: ${update.status}');
  
  // Update UI
  _updateOrderInList(update.orderId, update.status);
});
```

### Monitoring Connection Status

```dart
socketService.connectionStatusStream.listen((isConnected) {
  if (isConnected) {
    print('✅ Connected to server');
    _showConnectedIndicator();
  } else {
    print('❌ Disconnected from server');
    _showDisconnectedIndicator();
  }
});
```

### Emitting Custom Events

```dart
// Send a custom event to the server
socketService.emit('order_prepared', {
  'orderId': 123,
  'timestamp': DateTime.now().toIso8601String(),
});
```

### Disconnecting

```dart
socketService.disconnect();
```

### Clean Up on Dispose

```dart
@override
void dispose() {
  socketService.dispose();
  super.dispose();
}
```

---

## Complete Example: Order Management Widget

```dart
import 'package:flutter/material.dart';
import 'package:baytown_admin/models/models.dart';
import 'package:baytown_admin/services/services.dart';

class OrderManagementPage extends StatefulWidget {
  const OrderManagementPage({super.key});

  @override
  State<OrderManagementPage> createState() => _OrderManagementPageState();
}

class _OrderManagementPageState extends State<OrderManagementPage> {
  final apiService = ApiService();
  final socketService = SocketService();
  
  List<Order> orders = [];
  bool isLoading = true;
  bool isConnected = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    // Connect to socket for real-time updates
    socketService.connect();
    
    // Listen for connection status
    socketService.connectionStatusStream.listen((connected) {
      setState(() => isConnected = connected);
    });
    
    // Listen for new orders
    socketService.newOrderStream.listen((order) {
      setState(() {
        orders.insert(0, order);
      });
      _showNotification('New order #${order.id}');
    });
    
    // Listen for status updates
    socketService.orderStatusUpdateStream.listen((update) {
      setState(() {
        final index = orders.indexWhere((o) => o.id == update.orderId);
        if (index != -1) {
          orders[index] = orders[index].copyWith(
            status: OrderStatus.fromString(update.status),
          );
        }
      });
    });
    
    // Fetch initial orders
    await _fetchOrders();
  }

  Future<void> _fetchOrders() async {
    try {
      setState(() => isLoading = true);
      final fetchedOrders = await apiService.fetchOrders();
      setState(() {
        orders = fetchedOrders;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      _showError('Failed to fetch orders: $e');
    }
  }

  Future<void> _updateOrderStatus(int orderId, String status) async {
    try {
      await apiService.updateStatus(orderId, status);
      // The socket will notify us of the update
    } catch (e) {
      _showError('Failed to update order: $e');
    }
  }

  void _showNotification(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  void dispose() {
    socketService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        actions: [
          Icon(
            isConnected ? Icons.wifi : Icons.wifi_off,
            color: isConnected ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 16),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchOrders,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                return Card(
                  child: ListTile(
                    title: Text('Order #${order.id} - ${order.typeDisplay}'),
                    subtitle: Text('${order.items.length} items - \$${order.totalAmount}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (order.status == OrderStatus.pending) ...[
                          IconButton(
                            icon: const Icon(Icons.check, color: Colors.green),
                            onPressed: () => _updateOrderStatus(order.id!, 'Accepted'),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () => _updateOrderStatus(order.id!, 'Cancelled'),
                          ),
                        ] else
                          Chip(label: Text(order.status.value)),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
```

---

## Error Handling

Both services include comprehensive error handling:

### API Service Errors

```dart
try {
  await apiService.fetchOrders();
} on ApiException catch (e) {
  // Custom API exception with status code
  print('API Error (${e.statusCode}): ${e.message}');
} catch (e) {
  // Other errors
  print('Unexpected error: $e');
}
```

### Socket Service

The socket service automatically handles:
- Connection timeouts
- Reconnection attempts (up to 5 times)
- Connection errors (broadcasted via `connectionStatusStream`)
- Parse errors for incoming events

---

## Best Practices

1. **Initialize once**: Create service instances once and reuse them (e.g., using Provider)
2. **Always dispose**: Call `socketService.dispose()` when done
3. **Handle errors**: Wrap API calls in try-catch blocks
4. **Monitor connection**: Listen to `connectionStatusStream` to show connection status
5. **Optimistic updates**: Update UI immediately, then sync with server
6. **Loading states**: Show loading indicators during API calls


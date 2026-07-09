# OrderProvider Usage Guide

The `OrderProvider` is a ChangeNotifier that manages order state and integrates both REST API and real-time Socket.IO updates.

## Features

✅ Automatic initialization of API and Socket services  
✅ Real-time order updates via Socket.IO  
✅ Connection status monitoring  
✅ Optimistic updates for better UX  
✅ Comprehensive order filtering and sorting  
✅ Error handling with automatic rollback  

## Setup

The provider is already configured in `main.dart`:

```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => OrderProvider()),
  ],
  child: MaterialApp(...),
)
```

## Basic Usage

### 1. Accessing the Provider

```dart
import 'package:provider/provider.dart';
import 'package:baytown_admin/providers/providers.dart';

// In a widget:
final orderProvider = context.watch<OrderProvider>();  // Rebuilds on changes
final orderProvider = context.read<OrderProvider>();   // No rebuild
final orderProvider = Provider.of<OrderProvider>(context); // Alternative
```

### 2. Displaying Orders

```dart
class OrderListWidget extends StatelessWidget {
  const OrderListWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();

    if (orderProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (orderProvider.error != null) {
      return Center(child: Text('Error: ${orderProvider.error}'));
    }

    final orders = orderProvider.orders;

    return ListView.builder(
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        return OrderCard(order: order);
      },
    );
  }
}
```

### 3. Filtering Orders

```dart
// Get pending orders only
final pendingOrders = orderProvider.pendingOrders;

// Get accepted orders only
final acceptedOrders = orderProvider.acceptedOrders;

// Get active orders (pending + accepted)
final activeOrders = orderProvider.activeOrders;

// Get orders by type
final dineInOrders = orderProvider.getOrdersByType(OrderType.dineIn);
final takeawayOrders = orderProvider.getOrdersByType(OrderType.takeaway);
final deliveryOrders = orderProvider.getOrdersByType(OrderType.delivery);

// Example: Display pending orders count
Text('Pending: ${orderProvider.pendingOrdersCount}')
```

### 4. Accepting/Cancelling Orders

```dart
ElevatedButton(
  onPressed: () async {
    try {
      await context.read<OrderProvider>().acceptOrder(order.id!);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order accepted!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  },
  child: const Text('Accept'),
)

// Cancel order
ElevatedButton(
  onPressed: () async {
    try {
      await context.read<OrderProvider>().cancelOrder(order.id!);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order cancelled')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  },
  child: const Text('Cancel'),
)
```

### 5. Creating a Manual Order

```dart
Future<void> _createManualOrder() async {
  final newOrder = Order(
    type: OrderType.dineIn,
    status: OrderStatus.pending,
    items: [
      OrderItem(
        productId: 1,
        quantity: 2,
        price: 9.99,
        notes: 'No onions',
      ),
    ],
    totalAmount: 19.98,
    tableNumber: '5',
    customerName: 'John Doe',
  );

  try {
    final createdOrder = await context.read<OrderProvider>().createOrder(newOrder);
    print('Created order: ${createdOrder.id}');
  } catch (e) {
    print('Error creating order: $e');
  }
}
```

### 6. Refreshing Orders

```dart
IconButton(
  icon: const Icon(Icons.refresh),
  onPressed: () async {
    try {
      await context.read<OrderProvider>().refreshOrders();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error refreshing: $e')),
      );
    }
  },
)
```

### 7. Connection Status Indicator

```dart
class ConnectionStatusIndicator extends StatelessWidget {
  const ConnectionStatusIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    final isConnected = context.watch<OrderProvider>().isConnected;

    return Row(
      children: [
        Icon(
          isConnected ? Icons.wifi : Icons.wifi_off,
          color: isConnected ? Colors.green : Colors.red,
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          isConnected ? 'Connected' : 'Disconnected',
          style: TextStyle(
            color: isConnected ? Colors.green : Colors.red,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
```

### 8. Sorting Orders

```dart
PopupMenuButton<String>(
  onSelected: (value) {
    final provider = context.read<OrderProvider>();
    switch (value) {
      case 'newest':
        provider.sortByNewest();
        break;
      case 'oldest':
        provider.sortByOldest();
        break;
      case 'amount':
        provider.sortByAmount();
        break;
    }
  },
  itemBuilder: (context) => [
    const PopupMenuItem(value: 'newest', child: Text('Newest First')),
    const PopupMenuItem(value: 'oldest', child: Text('Oldest First')),
    const PopupMenuItem(value: 'amount', child: Text('By Amount')),
  ],
)
```

## Complete Example: Orders Dashboard

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:baytown_admin/models/models.dart';
import 'package:baytown_admin/providers/providers.dart';

class OrdersDashboard extends StatelessWidget {
  const OrdersDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders Dashboard'),
        actions: [
          // Connection status
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Consumer<OrderProvider>(
                builder: (context, provider, _) {
                  return Icon(
                    provider.isConnected ? Icons.wifi : Icons.wifi_off,
                    color: provider.isConnected ? Colors.green : Colors.red,
                  );
                },
              ),
            ),
          ),
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<OrderProvider>().refreshOrders();
            },
          ),
        ],
      ),
      body: Consumer<OrderProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.orders.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Error: ${provider.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => provider.refreshOrders(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Stats cards
              _buildStatsRow(provider),
              const SizedBox(height: 16),

              // Tabs for different order statuses
              Expanded(
                child: DefaultTabController(
                  length: 3,
                  child: Column(
                    children: [
                      const TabBar(
                        tabs: [
                          Tab(text: 'Pending'),
                          Tab(text: 'Accepted'),
                          Tab(text: 'All'),
                        ],
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            _buildOrderList(provider.pendingOrders),
                            _buildOrderList(provider.acceptedOrders),
                            _buildOrderList(provider.orders),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatsRow(OrderProvider provider) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              'Total',
              provider.totalOrders.toString(),
              Icons.receipt_long,
              Colors.blue,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              'Pending',
              provider.pendingOrdersCount.toString(),
              Icons.pending,
              Colors.orange,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              'Accepted',
              provider.acceptedOrdersCount.toString(),
              Icons.check_circle,
              Colors.green,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderList(List<Order> orders) {
    if (orders.isEmpty) {
      return const Center(child: Text('No orders'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        return OrderCard(order: orders[index]);
      },
    );
  }
}

class OrderCard extends StatelessWidget {
  final Order order;

  const OrderCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order #${order.id}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Chip(
                  label: Text(order.status.value),
                  backgroundColor: _getStatusColor(order.status),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(order.typeDisplay),
            if (order.customerName != null)
              Text('Customer: ${order.customerName}'),
            Text('Items: ${order.items.length}'),
            Text(
              'Total: \$${order.totalAmount.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (order.status == OrderStatus.pending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _acceptOrder(context),
                      icon: const Icon(Icons.check),
                      label: const Text('Accept'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _cancelOrder(context),
                      icon: const Icon(Icons.close),
                      label: const Text('Cancel'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return Colors.orange;
      case OrderStatus.accepted:
        return Colors.green;
      case OrderStatus.cancelled:
        return Colors.red;
    }
  }

  Future<void> _acceptOrder(BuildContext context) async {
    try {
      await context.read<OrderProvider>().acceptOrder(order.id!);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order accepted!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _cancelOrder(BuildContext context) async {
    try {
      await context.read<OrderProvider>().cancelOrder(order.id!);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order cancelled')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
}
```

## Real-time Updates

The provider automatically listens to socket events:

- **`new_order`**: New orders are automatically added to the list
- **`order_status_updated`**: Order status changes are reflected immediately
- **`order_accepted`**: Accepted orders are updated
- **`order_cancelled`**: Cancelled orders are updated

You don't need to manually handle these events - the provider does it for you!

## Error Handling

The provider includes optimistic updates with automatic rollback:

```dart
// When you call acceptOrder():
// 1. UI updates immediately (optimistic)
// 2. API call is made
// 3. If API fails, orders are refetched to restore correct state
// 4. Error is re-thrown so you can show user feedback
```

## Best Practices

1. ✅ Use `context.watch<OrderProvider>()` when you need rebuilds
2. ✅ Use `context.read<OrderProvider>()` for one-time actions
3. ✅ Always wrap async operations in try-catch
4. ✅ Check `context.mounted` before showing snackbars after async operations
5. ✅ The provider auto-connects to socket and fetches orders on initialization
6. ✅ Use `Consumer<OrderProvider>` for targeted rebuilds
7. ✅ The provider disposes automatically when app closes

## Available Getters

| Getter | Description |
|--------|-------------|
| `orders` | All orders |
| `pendingOrders` | Orders with pending status |
| `acceptedOrders` | Orders with accepted status |
| `cancelledOrders` | Orders with cancelled status |
| `activeOrders` | Pending + accepted orders |
| `isLoading` | Loading state |
| `isConnected` | Socket connection status |
| `error` | Last error message |
| `totalOrders` | Total count of orders |
| `pendingOrdersCount` | Count of pending orders |
| `acceptedOrdersCount` | Count of accepted orders |

## Available Methods

| Method | Description |
|--------|-------------|
| `fetchOrders()` | Fetch all orders from API |
| `refreshOrders()` | Same as fetchOrders |
| `acceptOrder(id)` | Accept an order |
| `cancelOrder(id)` | Cancel an order |
| `createOrder(order)` | Create a new order |
| `deleteOrder(id)` | Delete an order |
| `getOrderById(id)` | Get single order by ID |
| `getOrdersByType(type)` | Filter by order type |
| `sortByNewest()` | Sort by newest first |
| `sortByOldest()` | Sort by oldest first |
| `sortByAmount()` | Sort by amount (highest first) |
| `clearError()` | Clear error message |


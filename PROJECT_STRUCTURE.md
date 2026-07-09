# BayTown Admin - Project Structure

## 📁 Directory Structure

```
lib/
├── main.dart                          # App entry point with window config
├── models/                            # Data models
│   ├── order.dart                     # Order model with business logic
│   ├── order_item.dart                # Order item model
│   ├── order_status.dart              # OrderStatus enum (Pending, Accepted, Cancelled)
│   ├── order_type.dart                # OrderType enum (DineIn, Takeaway, Delivery)
│   ├── product.dart                   # Product model
│   └── models.dart                    # Barrel export file
├── services/                          # API and Socket services
│   ├── api_service.dart               # REST API with Dio
│   ├── socket_service.dart            # Real-time updates with Socket.IO
│   ├── services.dart                  # Barrel export file
│   └── USAGE.md                       # Services usage documentation
└── providers/                         # State management
    ├── order_provider.dart            # Order state management
    ├── providers.dart                 # Barrel export file
    └── USAGE.md                       # Provider usage documentation
```

## 🎯 What's Implemented

### ✅ Main Entry Point (`main.dart`)
- Window manager initialization
- Window title: "BayTown Admin"
- Minimum size: 1024x768, centered
- MultiProvider setup with OrderProvider
- Dark theme optimized for kitchen/fast-food environment
- Material 3 design

### ✅ Data Models (`lib/models/`)
**Enums:**
- `OrderStatus`: Pending, Accepted, Cancelled
- `OrderType`: DineIn, Takeaway, Delivery

**Models:**
- `Product`: Menu items with pricing and availability
- `OrderItem`: Individual items in an order
- `Order`: Complete order with customer info and items
  - JSON serialization/deserialization
  - Support for camelCase and snake_case
  - `copyWith()` methods
  - Business logic helpers (`isActive`, `typeDisplay`, `calculateTotal()`)

### ✅ API Service (`lib/services/api_service.dart`)
**Orders:**
- `fetchOrders()` - Get all active orders
- `fetchOrderById(int id)` - Get single order
- `updateStatus(int id, String status)` - Accept/cancel orders
- `createOrder(Order order)` - Manual order creation
- `deleteOrder(int id)` - Delete orders

**Products:**
- `getProducts()` - Fetch menu
- `getProductsByCategory(String category)` - Filter products
- `getProductById(int id)` - Get single product
- `createProduct(Product product)` - Add products
- `updateProduct(int id, Product product)` - Update products
- `updateProductAvailability(int id, bool available)` - Toggle availability
- `deleteProduct(int id)` - Delete products

**Features:**
- Custom `ApiException` with status codes
- Comprehensive error handling
- Request/response logging
- 10-second timeouts

### ✅ Socket Service (`lib/services/socket_service.dart`)
**Events Listened:**
- `new_order` - New orders from POS/website
- `order_status_updated` - Status changes
- `order_accepted` - Order acceptance
- `order_cancelled` - Order cancellation

**Streams:**
- `newOrderStream` - Broadcast new orders
- `orderStatusUpdateStream` - Status changes
- `connectionStatusStream` - Connection monitoring

**Features:**
- Auto-reconnection (5 attempts)
- WebSocket transport
- Room support for multi-location
- Custom event emission

### ✅ Order Provider (`lib/providers/order_provider.dart`)
**State Management:**
- List of orders
- Loading states
- Error handling
- Connection status

**Filtering:**
- `pendingOrders` - Orders awaiting action
- `acceptedOrders` - Accepted orders
- `cancelledOrders` - Cancelled orders
- `activeOrders` - Pending + accepted
- `getOrdersByType(OrderType)` - Filter by type

**Actions:**
- `fetchOrders()` - Load from API
- `refreshOrders()` - Reload orders
- `acceptOrder(int id)` - Accept order (optimistic update)
- `cancelOrder(int id)` - Cancel order (optimistic update)
- `createOrder(Order)` - Create manual order
- `deleteOrder(int id)` - Delete order
- `getOrderById(int id)` - Find by ID

**Sorting:**
- `sortByNewest()` - Latest first
- `sortByOldest()` - Oldest first
- `sortByAmount()` - Highest amount first

**Features:**
- Automatic socket connection
- Real-time updates integration
- Optimistic UI updates
- Automatic error rollback
- Proper disposal of resources

## 🔌 Backend Integration

**Base URL:** `http://localhost:3000`

**Expected Endpoints:**
```
GET    /orders           - Fetch all orders
GET    /orders/:id       - Fetch single order
POST   /orders           - Create new order
PATCH  /orders/:id/status - Update order status
DELETE /orders/:id       - Delete order

GET    /products         - Fetch all products
GET    /products/:id     - Fetch single product
POST   /products         - Create product
PUT    /products/:id     - Update product
PATCH  /products/:id     - Partial update
DELETE /products/:id     - Delete product
```

**Socket Events:**
```
new_order              - Emitted when new order arrives
order_status_updated   - Emitted when status changes
order_accepted         - Emitted when order is accepted
order_cancelled        - Emitted when order is cancelled
```

## 🎨 Theme Colors

```dart
Primary Orange:    #FF6B35  // Fast food branding
Accent Red:        #E63946  // Secondary accent
Dark Background:   #1A1A1A  // Base color
Card Background:   #2D2D2D  // Elevated surfaces
Text Primary:      #FFFFFF  // White text
Text Secondary:    #B0B0B0  // Gray text
```

## 📦 Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  provider: ^6.1.5+1              # State management
  dio: ^5.9.0                     # HTTP client
  thermal_printer: ^1.0.5         # Printer support
  intl: ^0.20.2                   # Internationalization
  socket_io_client: ^3.1.3        # Real-time updates
  window_manager: ^0.5.1          # Desktop window control
  flutter_thermal_printer: ^2.0.0
  flutter_esc_pos_utils: ^1.0.1
```

## 🚀 Getting Started

1. **Install dependencies:**
   ```bash
   flutter pub get
   ```

2. **Run the app:**
   ```bash
   flutter run -d macos  # or windows
   ```

3. **Make sure backend is running:**
   ```bash
   # Backend should be running on http://localhost:3000
   ```

## 📚 Documentation

- **Services Usage:** `lib/services/USAGE.md`
- **Provider Usage:** `lib/providers/USAGE.md`

## 🔜 Next Steps

Suggested features to implement next:

1. **UI Screens:**
   - Orders dashboard
   - Order details page
   - Product management
   - Settings screen

2. **Additional Providers:**
   - `ProductProvider` for menu management
   - `SettingsProvider` for app configuration
   - `AuthProvider` if authentication is needed

3. **Features:**
   - Order notifications with sound
   - Thermal printer integration
   - Order history and analytics
   - Multi-location support
   - Dark/light theme toggle

4. **Testing:**
   - Unit tests for models
   - Widget tests for UI
   - Integration tests for providers

## 💡 Usage Example

```dart
// In your widget:
final orderProvider = context.watch<OrderProvider>();

// Display orders
ListView.builder(
  itemCount: orderProvider.pendingOrders.length,
  itemBuilder: (context, index) {
    final order = orderProvider.pendingOrders[index];
    return OrderCard(order: order);
  },
);

// Accept order
ElevatedButton(
  onPressed: () async {
    await context.read<OrderProvider>().acceptOrder(order.id!);
  },
  child: const Text('Accept Order'),
);
```

## 🐛 Troubleshooting

**Socket not connecting:**
- Verify backend is running on `http://localhost:3000`
- Check console for connection errors
- Monitor `isConnected` status in provider

**API errors:**
- Check network connectivity
- Verify backend endpoints match expected format
- Look for error messages in console (API service logs all requests)

**Orders not updating:**
- Verify socket events are being emitted from backend
- Check provider subscriptions are active
- Look for parsing errors in console


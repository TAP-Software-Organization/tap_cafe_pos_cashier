# BayTown Admin - Kitchen Display System

A modern Flutter desktop application for managing restaurant orders in real-time. Built with Provider for state management, Dio for REST API calls, and Socket.IO for real-time updates.

![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-blue)
![Flutter](https://img.shields.io/badge/flutter-%3E%3D3.9.2-blue)
![License](https://img.shields.io/badge/license-Private-red)

## 🎯 Features

### ✅ Real-Time Order Management
- Live order updates via Socket.IO
- Instant notifications for new orders
- Auto-sync across all connected clients

### ✅ Split-Screen Dashboard
- **Left Panel (30%)**: Incoming pending orders with yellow accent
- **Right Panel (70%)**: Active kitchen orders in grid layout with green accent
- Color-coded for quick visual scanning

### ✅ Comprehensive Order Display
- Order ID, type, and status
- Complete item list with quantities and prices
- Customer information (name, table, address)
- Time elapsed with color-coded urgency
- Total amount prominently displayed

### ✅ Order Actions
- **Accept/Reject** pending orders
- **Print** orders to thermal printer
- **Cancel** active orders with confirmation
- Optimistic UI updates for instant feedback

### ✅ Connection Monitoring
- Real-time connection status indicator
- Automatic reconnection on network issues
- Order count badges in header

### ✅ Professional Dark Theme
- Optimized for kitchen environments
- High contrast for readability
- Orange (#FF6B35) and red (#E63946) accents
- Material 3 design language

## 🏗️ Architecture

```
lib/
├── main.dart                      # App entry point, window config, theme
├── models/                        # Data models
│   ├── order.dart                 # Order model with business logic
│   ├── order_item.dart            # Order item model
│   ├── order_status.dart          # Status enum (Pending, Accepted, Cancelled)
│   ├── order_type.dart            # Type enum (DineIn, Takeaway, Delivery)
│   ├── product.dart               # Product model
│   └── models.dart                # Barrel export
├── services/                      # Backend integration
│   ├── api_service.dart           # REST API with Dio
│   ├── socket_service.dart        # Real-time updates with Socket.IO
│   ├── services.dart              # Barrel export
│   └── USAGE.md                   # Service documentation
├── providers/                     # State management
│   ├── order_provider.dart        # Order state with ChangeNotifier
│   ├── providers.dart             # Barrel export
│   └── USAGE.md                   # Provider documentation
├── screens/                       # UI screens
│   ├── dashboard_screen.dart      # Main KDS dashboard
│   └── screens.dart               # Barrel export
└── widgets/                       # Reusable components
    ├── order_card.dart            # Order card widget
    └── widgets.dart               # Barrel export
```

## 🚀 Getting Started

### Prerequisites

- Flutter SDK 3.9.2 or higher
- macOS or Windows desktop environment
- Backend API running on `http://localhost:3000`

### Installation

1. **Clone and navigate to the project:**
   ```bash
   cd baytown_admin
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Ensure backend is running:**
   ```bash
   # Your NestJS backend should be running on http://localhost:3000
   ```

4. **Run the application:**
   ```bash
   # For macOS
   flutter run -d macos

   # For Windows
   flutter run -d windows
   ```

## 🔌 Backend Integration

### Required Endpoints

```
GET    /orders              # Fetch all orders
GET    /orders/:id          # Fetch single order
POST   /orders              # Create new order
PATCH  /orders/:id/status   # Update order status
DELETE /orders/:id          # Delete order

GET    /products            # Fetch menu products
POST   /products            # Create product
PUT    /products/:id        # Update product
PATCH  /products/:id        # Partial update
DELETE /products/:id        # Delete product
```

### Socket.IO Events

**Incoming Events (Backend → Admin):**
- `new_order` - New order created
- `order_status_updated` - Order status changed
- `order_accepted` - Order accepted
- `order_cancelled` - Order cancelled

**Outgoing Events (Admin → Backend):**
- `join_room` - Join a room (if using multi-location)
- Custom events via `socketService.emit()`

## 📦 Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  provider: ^6.1.5+1              # State management
  dio: ^5.9.0                     # HTTP client
  socket_io_client: ^3.1.3        # Real-time updates
  window_manager: ^0.5.1          # Desktop window control
  intl: ^0.20.2                   # Date/time formatting
  thermal_printer: ^1.0.5         # Printer support
  flutter_thermal_printer: ^2.0.0
  flutter_esc_pos_utils: ^1.0.1
```

## 💻 Usage

### Accessing Orders

```dart
import 'package:provider/provider.dart';
import 'package:baytown_admin/providers/providers.dart';

// In your widget
final orderProvider = context.watch<OrderProvider>();

// Get filtered orders
final pendingOrders = orderProvider.pendingOrders;
final acceptedOrders = orderProvider.acceptedOrders;
final activeOrders = orderProvider.activeOrders;
```

### Order Actions

```dart
// Accept an order
await context.read<OrderProvider>().acceptOrder(orderId);

// Cancel an order
await context.read<OrderProvider>().cancelOrder(orderId);

// Create manual order
final newOrder = Order(...);
await context.read<OrderProvider>().createOrder(newOrder);

// Refresh orders
await context.read<OrderProvider>().refreshOrders();
```

### Using Order Card

```dart
import 'package:baytown_admin/widgets/widgets.dart';

OrderCard(
  order: myOrder,
  accentColor: Colors.yellow.shade700,  // or Colors.green
)
```

## 🎨 Customization

### Changing Colors

Edit `main.dart` theme:

```dart
const primaryOrange = Color(0xFFFF6B35);  // Main accent
const accentRed = Color(0xFFE63946);      // Secondary accent
const darkBackground = Color(0xFF1A1A1A); // Background
```

### Adjusting Layout

Edit `dashboard_screen.dart`:

```dart
// Column widths
Expanded(flex: 3, ...)  // Left: 30%
Expanded(flex: 7, ...)  // Right: 70%

// Grid columns
crossAxisCount: 2,      // Number of columns
```

### Window Configuration

Edit `main.dart`:

```dart
const windowOptions = WindowOptions(
  size: Size(1024, 768),        // Initial size
  minimumSize: Size(1024, 768), // Minimum size
  center: true,
  title: 'BayTown Admin',
);
```

## 📚 Documentation

- **[PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md)** - Complete project overview
- **[DASHBOARD_GUIDE.md](DASHBOARD_GUIDE.md)** - Dashboard UI documentation
- **[lib/services/USAGE.md](lib/services/USAGE.md)** - API & Socket service usage
- **[lib/providers/USAGE.md](lib/providers/USAGE.md)** - Provider usage examples

## 🧪 Testing

### Manual Testing

1. Start backend server
2. Run admin app
3. Create orders via POS/API
4. Verify orders appear in dashboard
5. Test accept/reject actions
6. Verify real-time updates

### Mock Data

For testing without backend:

```dart
// In OrderProvider constructor
final mockOrder = Order(
  id: 1,
  type: OrderType.dineIn,
  status: OrderStatus.pending,
  items: [...],
  totalAmount: 19.98,
  createdAt: DateTime.now(),
);
_orders.add(mockOrder);
```

## 🐛 Troubleshooting

### Connection Issues

**Problem**: Socket not connecting

**Solution**:
- Verify backend is running on `http://localhost:3000`
- Check firewall settings
- Look for connection errors in console
- Monitor "Online/Offline" indicator

### Orders Not Appearing

**Problem**: No orders showing in dashboard

**Solution**:
- Click refresh button
- Check backend API is responding
- Verify orders exist in database
- Check console for API errors

### Action Failures

**Problem**: Accept/reject buttons not working

**Solution**:
- Check network connection
- Verify backend endpoints
- Look for error in snackbar notifications
- Check console logs for detailed errors

## 🔒 Security Notes

- This app is designed for internal use only
- No authentication currently implemented
- Backend should be secured with proper auth
- Use HTTPS in production
- Implement role-based access control

## 🚀 Production Deployment

### Building for Production

**macOS:**
```bash
flutter build macos --release
```

**Windows:**
```bash
flutter build windows --release
```

### Configuration Changes

1. Update `api_service.dart` base URL:
   ```dart
   static const String baseUrl = 'https://api.yourdomain.com';
   ```

2. Update `socket_service.dart` URL:
   ```dart
   static const String defaultUrl = 'https://api.yourdomain.com';
   ```

3. Enable production mode in main.dart
4. Add error reporting (e.g., Sentry)
5. Implement authentication if needed

## 📈 Future Enhancements

- [ ] Sound notifications for new orders
- [ ] Multi-station support (filter by kitchen station)
- [ ] Order preparation timers
- [ ] Staff login and tracking
- [ ] Order history and analytics
- [ ] Multiple printer support
- [ ] Keyboard shortcuts
- [ ] Search and filter functionality
- [ ] Drag-and-drop order priority
- [ ] Customer-facing display mode

## 🤝 Contributing

This is a private project. For internal development:

1. Create a feature branch
2. Make your changes
3. Test thoroughly
4. Submit pull request
5. Update documentation

## 📝 License

Private - All rights reserved

## 👨‍💻 Development Team

Built for BayTown Restaurant Management System

## 📞 Support

For issues or questions:
1. Check documentation files
2. Review console logs
3. Verify backend connectivity
4. Contact development team

---

**Version**: 1.0.0  
**Last Updated**: December 2025  
**Flutter Version**: 3.9.2+

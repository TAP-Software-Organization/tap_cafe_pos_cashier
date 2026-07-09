# Dashboard UI Guide

## Overview

The BayTown Admin Dashboard is a Kitchen Display System (KDS) designed for fast-food and restaurant environments. It features a split-screen layout for managing incoming and active orders in real-time.

## Layout Structure

### Two-Column Design

```
┌─────────────────────────────────────────────────────────────┐
│  BayTown Kitchen Display    [Online] [Pending:3] [Active:5] │
├──────────────────┬──────────────────────────────────────────┤
│                  │                                           │
│  INCOMING ORDERS │      KITCHEN - ACTIVE ORDERS             │
│  (30% width)     │      (70% width)                         │
│  Yellow Accent   │      Green Accent                        │
│                  │                                           │
│  ┌────────────┐  │  ┌──────────┐  ┌──────────┐             │
│  │ Order #123 │  │  │Order #120│  │Order #119│             │
│  │ Pending    │  │  │ Active   │  │ Active   │             │
│  │  [Accept]  │  │  │  [Print] │  │  [Print] │             │
│  │  [Reject]  │  │  │ [Cancel] │  │ [Cancel] │             │
│  └────────────┘  │  └──────────┘  └──────────┘             │
│                  │                                           │
│  ┌────────────┐  │  ┌──────────┐  ┌──────────┐             │
│  │ Order #124 │  │  │Order #118│  │Order #117│             │
│  └────────────┘  │  └──────────┘  └──────────┘             │
│                  │                                           │
└──────────────────┴──────────────────────────────────────────┘
```

## Features

### 🎨 Visual Design

- **Dark Theme**: Optimized for kitchen environments with reduced eye strain
- **Color-Coded Sections**:
  - Yellow accent for pending orders (requires attention)
  - Green accent for active orders (being prepared)
- **Bold Typography**: Large, readable fonts for quick scanning
- **Card-Based Layout**: Each order is contained in a clear, bordered card

### 📊 Header Bar

The app bar displays:
- **App Title**: "BayTown Kitchen Display"
- **Connection Status**: Real-time indicator (Online/Offline)
- **Order Counts**: Badge showing pending and active order counts
- **Refresh Button**: Manual refresh option

### 📋 Order Cards

Each order card displays:

1. **Header**
   - Order ID (large, bold, colored)
   - Order type badge with icon:
     - 🍽️ Restaurant icon = Dine In
     - 🛍️ Shopping bag icon = Takeaway
     - 🚗 Delivery icon = Delivery

2. **Items List**
   - Quantity badge (e.g., "2x")
   - Item name
   - Item price
   - Total amount (bold, colored)

3. **Customer Information** (if available)
   - Customer name with person icon
   - Table number with table icon (for dine-in)
   - Delivery address with location icon (for delivery)
   - Order notes with note icon

4. **Time Elapsed**
   - Color-coded based on age:
     - 🟢 Green: 0-15 minutes (fresh)
     - 🟡 Yellow: 15-30 minutes (attention needed)
     - 🟠 Orange: 30-60 minutes (urgent)
     - 🔴 Red: 1+ hours (critical)

5. **Action Buttons**

   **For Pending Orders:**
   - ✅ **Accept** (Green button): Moves order to kitchen/active
   - ❌ **Reject** (Red button): Cancels the order

   **For Accepted Orders:**
   - 🖨️ **Print** (Blue button): Sends to thermal printer
   - ⛔ **Cancel** (Grey button): Cancels order (with confirmation)

## User Workflows

### Accepting a New Order

1. New order appears in left column (Incoming Orders)
2. Staff reviews order details
3. Click "Accept" button
4. Order automatically moves to right column (Kitchen)
5. Green success notification appears

### Cancelling an Order

1. Click "Cancel" button on an active order
2. Confirmation dialog appears
3. Confirm cancellation
4. Order is removed from display
5. Orange notification appears

### Printing an Order

1. Click "Print" button on an accepted order
2. Order is sent to thermal printer (placeholder)
3. Blue notification confirms print action
4. Order remains in active list

## Real-Time Updates

The dashboard automatically updates when:

- ✅ New orders arrive from the backend
- ✅ Order status changes via socket events
- ✅ Orders are accepted/rejected by staff
- ✅ Connection status changes

No manual refresh needed! The socket integration keeps everything synchronized.

## Empty States

**No Pending Orders:**
- Shows inbox icon
- Message: "No pending orders"

**No Active Orders:**
- Shows kitchen icon
- Message: "No active orders"

## Responsive Behavior

The layout uses a fixed ratio:
- Left column: 30% (flex: 3)
- Right column: 70% (flex: 7)

Accepted orders display in a 2-column grid for efficient space usage.

## Error Handling

**Connection Lost:**
- Red "Offline" indicator in header
- Orders remain visible
- Actions queued until connection restored

**Load Error:**
- Error icon and message displayed
- "Retry" button to reload orders

**Action Errors:**
- Red snackbar with error message
- Order state automatically reverted

## Keyboard Shortcuts (Future Enhancement)

Suggested shortcuts for faster operation:
- `A` - Accept selected order
- `R` - Reject selected order
- `P` - Print selected order
- `F5` - Refresh orders
- `Esc` - Cancel dialog

## Accessibility Features

- ✅ High contrast colors
- ✅ Large touch targets (buttons)
- ✅ Clear visual hierarchy
- ✅ Icon + text labels
- ✅ Screen reader compatible

## Performance Optimizations

- **Consumer Widgets**: Only rebuild what changes
- **ListView/GridView**: Efficient scrolling
- **Optimistic Updates**: Instant UI feedback
- **Stream Subscriptions**: Minimal rebuilds

## Customization Options

### Colors

To change accent colors, edit `dashboard_screen.dart`:

```dart
// Yellow accent for pending
Colors.yellow.shade700

// Green accent for active
Colors.green
```

### Layout Ratios

To adjust column widths, edit the `flex` values:

```dart
// Left column width
Expanded(flex: 3, ...)  // 30%

// Right column width
Expanded(flex: 7, ...)  // 70%
```

### Grid Columns

To change accepted orders grid:

```dart
SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: 2,  // Change to 3 or 4
  childAspectRatio: 0.85,
  crossAxisSpacing: 16,
  mainAxisSpacing: 16,
)
```

## Testing the Dashboard

### Mock Data (For Development)

If you need to test without a backend, you can add mock orders:

```dart
// In OrderProvider initialization
final mockOrder = Order(
  id: 1,
  type: OrderType.dineIn,
  status: OrderStatus.pending,
  items: [
    OrderItem(
      productId: 1,
      product: Product(id: 1, name: 'Burger', price: 9.99),
      quantity: 2,
      price: 9.99,
    ),
  ],
  totalAmount: 19.98,
  tableNumber: '5',
  createdAt: DateTime.now(),
);
_orders.add(mockOrder);
```

### Testing Real-Time Updates

1. Start the backend server
2. Run the admin app
3. Create orders from POS or API
4. Watch them appear in dashboard automatically
5. Accept/reject orders and verify updates

## Troubleshooting

**Orders not appearing:**
- Check backend is running on `http://localhost:3000`
- Verify connection status shows "Online"
- Check console for API/socket errors
- Try clicking refresh button

**Action buttons not working:**
- Check network connection
- Verify backend endpoints are responding
- Look for error messages in console
- Check snackbar notifications for error details

**Layout issues:**
- Verify minimum window size (1024x768)
- Check theme configuration in `main.dart`
- Ensure all imports are correct

## Future Enhancements

Potential improvements to consider:

1. **Sound Alerts**: Play notification sound on new orders
2. **Order Filtering**: Filter by order type or time range
3. **Search Function**: Find orders by ID or customer name
4. **Order Details Modal**: Popup with full order information
5. **Preparation Timer**: Track time spent on each order
6. **Multi-Station Support**: Filter orders by kitchen station
7. **Order History**: View completed/cancelled orders
8. **Analytics Dashboard**: Daily sales, average time, etc.
9. **Staff Login**: Track who processed each order
10. **Printer Management**: Configure multiple printers
11. **Order Notes**: Add internal notes to orders
12. **Drag & Drop**: Reorder priority by dragging cards

## Files Structure

```
lib/
├── screens/
│   ├── dashboard_screen.dart    # Main dashboard layout
│   └── screens.dart             # Barrel export
├── widgets/
│   ├── order_card.dart          # Reusable order card
│   └── widgets.dart             # Barrel export
├── providers/
│   └── order_provider.dart      # State management
├── models/
│   └── order.dart, etc.         # Data models
└── main.dart                     # App entry point
```

## Code Examples

### Using the Dashboard

```dart
// In main.dart
MaterialApp(
  home: const DashboardScreen(),
)
```

### Customizing Order Card

```dart
OrderCard(
  order: myOrder,
  accentColor: Colors.yellow.shade700,  // or Colors.green
)
```

### Accessing Order Provider

```dart
// Watch for changes
final provider = context.watch<OrderProvider>();

// Get pending orders
final pending = provider.pendingOrders;

// Get accepted orders
final accepted = provider.acceptedOrders;
```

## Best Practices

1. **Keep Backend Running**: Dashboard requires active backend connection
2. **Monitor Connection**: Watch the Online/Offline indicator
3. **Handle Errors Gracefully**: All actions have try-catch blocks
4. **Use Optimistic Updates**: UI responds immediately
5. **Test with Real Data**: Use actual order flow to validate
6. **Regular Refreshes**: Occasional manual refresh ensures sync
7. **Proper Disposal**: Provider cleans up on app close

## Support

For issues or questions:
1. Check console logs for error messages
2. Verify backend is running and accessible
3. Review `PROJECT_STRUCTURE.md` for architecture
4. Check `lib/providers/USAGE.md` for provider details
5. Review `lib/services/USAGE.md` for API/socket info


# Quick Start Guide - BayTown Admin

Get up and running in 5 minutes! 🚀

## Step 1: Verify Prerequisites ✅

```bash
# Check Flutter version (should be 3.9.2+)
flutter --version

# Check if desktop is enabled
flutter config --list
```

If desktop is not enabled:
```bash
flutter config --enable-macos-desktop  # macOS
flutter config --enable-windows-desktop  # Windows
```

## Step 2: Install Dependencies 📦

```bash
cd baytown_admin
flutter pub get
```

Expected output:
```
Running "flutter pub get"...
Resolving dependencies...
Got dependencies!
```

## Step 3: Start Your Backend 🔌

Make sure your NestJS backend is running:

```bash
# In your backend directory
npm run start:dev
# or
yarn start:dev
```

Verify it's running at: `http://localhost:3000`

## Step 4: Run the App 🎯

```bash
# macOS
flutter run -d macos

# Windows
flutter run -d windows
```

The app will:
1. Open a window (1024x768)
2. Connect to `http://localhost:3000`
3. Fetch initial orders
4. Start listening for real-time updates

## Step 5: Test the Dashboard 🧪

### Create a Test Order

Use your backend API or POS to create an order:

```bash
curl -X POST http://localhost:3000/orders \
  -H "Content-Type: application/json" \
  -d '{
    "type": "DineIn",
    "status": "Pending",
    "items": [
      {
        "productId": 1,
        "quantity": 2,
        "price": 9.99
      }
    ],
    "totalAmount": 19.98,
    "tableNumber": "5",
    "customerName": "John Doe"
  }'
```

### Expected Behavior

1. Order appears in left column (Pending Orders)
2. Yellow border and accent color
3. Shows order details
4. "Accept" and "Reject" buttons visible

### Accept the Order

1. Click the green "Accept" button
2. Order moves to right column (Active Orders)
3. Green border and accent color
4. "Print" and "Cancel" buttons now visible

### Print the Order

1. Click the blue "Print" button
2. See print notification (printer integration coming)
3. Order remains in active list

## Common Issues & Solutions 🔧

### ❌ "Connection failed"

**Problem**: Red "Offline" indicator

**Solution**:
```bash
# Check if backend is running
curl http://localhost:3000/orders

# If not responding, start backend:
npm run start:dev
```

### ❌ "No orders appearing"

**Problem**: Empty dashboard

**Solution**:
1. Click refresh button (top-right)
2. Check backend has orders:
   ```bash
   curl http://localhost:3000/orders
   ```
3. Create a test order (see above)

### ❌ "Socket not connecting"

**Problem**: Real-time updates not working

**Solution**:
1. Verify Socket.IO is enabled in backend
2. Check backend logs for socket connections
3. Restart the app
4. Check console for connection errors

### ❌ Build errors

**Problem**: Flutter build fails

**Solution**:
```bash
# Clean and rebuild
flutter clean
flutter pub get
flutter run -d macos  # or windows
```

## Understanding the UI 📱

### Header Bar
```
┌─────────────────────────────────────────────────────────────┐
│ BayTown Kitchen Display  [🟢 Online] [Pending:3] [Active:5] │
└─────────────────────────────────────────────────────────────┘
```

- 🟢 **Green Dot**: Connected to backend
- 🔴 **Red Dot**: Disconnected
- **Pending Badge**: Number of orders awaiting action
- **Active Badge**: Number of orders in kitchen

### Left Column - Pending Orders (30%)
```
┌────────────────────┐
│ 📋 INCOMING ORDERS │
├────────────────────┤
│ Order #123        🍽│
│ Table 5            │
│ 2x Burger     $9.99│
│ 1x Fries      $3.99│
│ Total:       $23.97│
│ ⏱️ 5m ago          │
│ [✅ Accept] [❌ Reject]│
└────────────────────┘
```

### Right Column - Active Orders (70%)
```
┌────────────────────────────────────────┐
│ 🍳 KITCHEN - ACTIVE ORDERS            │
├──────────────┬──────────────┬──────────┤
│ Order #120   │ Order #119   │ ...      │
│ Delivery 🚗  │ Takeaway 🛍️  │          │
│ Items: 3     │ Items: 2     │          │
│ $35.50      │ $18.99       │          │
│ ⏱️ 12m ago   │ ⏱️ 8m ago    │          │
│ [🖨️ Print]   │ [🖨️ Print]   │          │
│ [⛔ Cancel]  │ [⛔ Cancel]  │          │
└──────────────┴──────────────┴──────────┘
```

## Workflow Example 🔄

### Typical Order Flow

1. **Order Created** (via POS/Website)
   - Appears in Pending column
   - Yellow border, shows timer

2. **Staff Reviews Order**
   - Reads items and details
   - Checks customer info

3. **Accept Order**
   - Click green "Accept" button
   - Order moves to Active column
   - Green border indicates in-progress

4. **Kitchen Prepares Food**
   - Order visible in Active grid
   - Timer shows elapsed time
   - Print if needed

5. **Complete/Cancel**
   - Click "Cancel" to remove
   - Or mark complete (future feature)

## Keyboard Tips ⌨️

While buttons work well, future keyboard shortcuts:

- `F5` - Refresh orders
- `Cmd+R` / `Ctrl+R` - Refresh
- `Esc` - Close dialogs

## Next Steps 📚

Now that you're running:

1. **Read Documentation**
   - [README.md](README.md) - Full overview
   - [DASHBOARD_GUIDE.md](DASHBOARD_GUIDE.md) - UI details
   - [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md) - Architecture

2. **Explore Provider**
   - [lib/providers/USAGE.md](lib/providers/USAGE.md)
   - Learn about state management
   - See advanced usage examples

3. **Customize**
   - Change colors in `main.dart`
   - Adjust layout ratios
   - Add new features

4. **Test Real Scenarios**
   - Multiple concurrent orders
   - Network disconnections
   - Error handling

## Development Mode 🛠️

### Hot Reload

While app is running:
```bash
# Press 'r' in terminal to hot reload
# Press 'R' for hot restart
# Press 'q' to quit
```

### Debug Console

Watch the console for helpful logs:
```
✅ Socket connected successfully
📥 New order received: {...}
🔄 OrderProvider: Fetching orders...
✅ OrderProvider: Fetched 5 orders
```

### Adding Test Data

Quickly add orders for testing:

```dart
// In lib/providers/order_provider.dart _initialize()
if (kDebugMode) {
  // Add mock orders for testing
  _orders.addAll([
    Order(...),
    Order(...),
  ]);
  notifyListeners();
}
```

## Production Checklist ✅

Before deploying to production:

- [ ] Update API base URL to production server
- [ ] Enable HTTPS connections
- [ ] Remove debug logs
- [ ] Test on actual hardware
- [ ] Configure printer settings
- [ ] Set up error monitoring
- [ ] Create installer/package
- [ ] Document deployment process

## Getting Help 🆘

If you're stuck:

1. **Check Console Logs**
   - Look for error messages
   - Socket connection status
   - API response codes

2. **Review Documentation**
   - README.md for overview
   - USAGE.md files for specific topics
   - Code comments

3. **Common Fixes**
   ```bash
   # Nuclear option - clean everything
   flutter clean
   flutter pub get
   rm -rf build/
   flutter run -d macos
   ```

4. **Verify Backend**
   ```bash
   # Test endpoints
   curl http://localhost:3000/orders
   curl http://localhost:3000/products
   ```

## Performance Tips 🚀

For smooth operation:

1. **Keep window size reasonable** (1024x768 minimum)
2. **Don't leave thousands of old orders** in database
3. **Use archived orders table** for history
4. **Monitor memory usage** for long-running sessions
5. **Restart app daily** to clear any memory leaks

## Success! 🎉

You should now see:
- ✅ Window open and sized correctly
- ✅ "Online" status in header
- ✅ Orders loading (or empty states)
- ✅ Responsive buttons
- ✅ Real-time updates working

**Ready to manage orders efficiently!** 👨‍🍳

---

**Questions?** Check the documentation or console logs for more details.


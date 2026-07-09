# Thermal Printer Integration Guide

Complete guide for printing orders using the BayTown Admin printer service.

## Overview

The `PrinterService` handles printing orders to thermal printers with two distinct formats:
- **Kitchen Tickets**: Large text, no prices, shows only quantities and items
- **Admin Receipts**: Complete receipt with prices, totals, and customer information

## Features

✅ Automatic printer scanning  
✅ Kitchen ticket format (no prices)  
✅ Admin receipt format (with prices)  
✅ Order notes and special instructions  
✅ Customer information display  
✅ Time-stamped receipts  
✅ Test print functionality  
✅ Connection status monitoring  

## Quick Start

### 1. Create Printer Service

```dart
import 'package:baytown_admin/services/services.dart';

final printerService = PrinterService();
```

### 2. Scan for Printers

```dart
try {
  final printers = await printerService.scanForPrinters();
  
  if (printers.isEmpty) {
    print('No printers found');
  } else {
    print('Found ${printers.length} printer(s)');
    // First printer is auto-selected
  }
} catch (e) {
  print('Error scanning: $e');
}
```

### 3. Print an Order

```dart
// Print kitchen ticket (no prices)
await printerService.printOrder(order, isKitchen: true);

// Print admin receipt (with prices)
await printerService.printOrder(order, isKitchen: false);
```

## Receipt Formats

### Kitchen Ticket Format

```
           BayTown FastFood

        *** KITCHEN TICKET ***

================================================
Date: Dec 27, 2025 14:30
Order #123
Type: Dine In

TABLE: 5

Customer: John Doe
================================================

ITEMS:

2x  Cheeseburger
   * No onions

1x  French Fries
   * Extra crispy

1x  Cola

================================================
SPECIAL INSTRUCTIONS:
Please prepare quickly, customer is in a hurry
================================================
        Printed: 14:30:45

```

**Features:**
- ✅ Large, bold text
- ✅ Quantities prominently displayed
- ✅ Item modifiers/notes
- ✅ NO prices shown
- ✅ Special instructions highlighted
- ✅ Table number (for dine-in)

### Admin Receipt Format

```
           BayTown FastFood

                RECEIPT

================================================
Date: Dec 27, 2025 14:30
Order #123
Type: Dine In
Table: 5
Customer: John Doe
Phone: (555) 123-4567
================================================

Item                    Qty       Price
------------------------------------------------
Cheeseburger            2         $19.98
  * No onions
  @ $9.99 each
French Fries            1         $3.99
Cola                    1         $2.50
================================================
TOTAL                             $26.47
================================================

Notes: Please prepare quickly

        Thank you for your order!

            BayTown FastFood
         Printed: 14:30:45

```

**Features:**
- ✅ Complete pricing information
- ✅ Unit prices for multiple quantities
- ✅ Item subtotals
- ✅ Bold total
- ✅ Customer contact info
- ✅ Professional layout

## API Reference

### PrinterService Class

#### Properties

```dart
String? get selectedPrinterName  // Currently selected printer
bool get isConnected            // Connection status
bool get hasPrinter             // Whether a printer is selected
```

#### Methods

##### scanForPrinters()

Scan for available thermal printers (USB and Network).

```dart
Future<List<String>> scanForPrinters()
```

**Returns**: List of printer names  
**Throws**: `Exception` on scan failure  
**Auto-selects**: First printer found

**Example:**
```dart
final printers = await printerService.scanForPrinters();
print('Found: ${printers.join(', ')}');
```

##### selectPrinter(String)

Manually select a printer by name.

```dart
void selectPrinter(String printerName)
```

**Parameters**:
- `printerName`: Name from `scanForPrinters()`

**Example:**
```dart
printerService.selectPrinter('USB Thermal Printer');
```

##### connectToPrinter()

Connect to the selected printer.

```dart
Future<bool> connectToPrinter()
```

**Returns**: `true` if connected  
**Throws**: `PrinterException` if no printer selected or connection fails

**Example:**
```dart
try {
  await printerService.connectToPrinter();
  print('Connected!');
} on PrinterException catch (e) {
  print('Connection failed: $e');
}
```

##### disconnect()

Disconnect from the printer.

```dart
Future<void> disconnect()
```

**Example:**
```dart
await printerService.disconnect();
```

##### printOrder(Order, {bool isKitchen})

Print an order to the thermal printer.

```dart
Future<void> printOrder(
  Order order, 
  {bool isKitchen = false}
)
```

**Parameters**:
- `order`: The order to print
- `isKitchen`: 
  - `true` = Kitchen ticket (no prices, large text)
  - `false` = Admin receipt (with prices and total)

**Throws**: `PrinterException` on print failure

**Example:**
```dart
// Kitchen ticket
await printerService.printOrder(order, isKitchen: true);

// Admin receipt
await printerService.printOrder(order, isKitchen: false);
```

##### testPrint()

Send a test print to verify connection.

```dart
Future<void> testPrint()
```

**Throws**: `PrinterException` if no printer or test fails

**Example:**
```dart
try {
  await printerService.testPrint();
  print('Printer working!');
} catch (e) {
  print('Test failed: $e');
}
```

##### getPrinterStatus()

Get current printer status.

```dart
PrinterStatus getPrinterStatus()
```

**Returns**: `PrinterStatus` object with connection info

**Example:**
```dart
final status = printerService.getPrinterStatus();
print('Printer: ${status.printerName}');
print('Connected: ${status.isConnected}');
```

### PrinterStatus Class

```dart
class PrinterStatus {
  final bool isConnected;
  final String printerName;
  final String? printerAddress;
  final String? error;
}
```

### PrinterException Class

Custom exception for printer errors.

```dart
class PrinterException implements Exception {
  final String message;
}
```

## Integration Examples

### Basic Usage in Widget

```dart
class OrderActionsWidget extends StatelessWidget {
  final Order order;
  
  const OrderActionsWidget({required this.order});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () => _printOrder(context),
      icon: const Icon(Icons.print),
      label: const Text('Print'),
    );
  }

  Future<void> _printOrder(BuildContext context) async {
    try {
      final printer = PrinterService();
      
      // Scan if no printer
      if (!printer.hasPrinter) {
        await printer.scanForPrinters();
      }
      
      // Print kitchen ticket
      await printer.printOrder(order, isKitchen: true);
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Printed successfully!')),
        );
      }
    } on PrinterException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Print error: ${e.message}')),
        );
      }
    }
  }
}
```

### With Provider

Create a `PrinterProvider` to manage printer state globally:

```dart
class PrinterProvider extends ChangeNotifier {
  final PrinterService _service = PrinterService();
  
  bool get isConnected => _service.isConnected;
  String? get printerName => _service.selectedPrinterName;
  
  Future<void> initialize() async {
    await _service.scanForPrinters();
    notifyListeners();
  }
  
  Future<void> printKitchenTicket(Order order) async {
    await _service.printOrder(order, isKitchen: true);
  }
  
  Future<void> printReceipt(Order order) async {
    await _service.printOrder(order, isKitchen: false);
  }
}
```

### Print Both Kitchen & Customer Receipt

```dart
Future<void> printBothReceipts(Order order) async {
  final printer = PrinterService();
  
  if (!printer.hasPrinter) {
    await printer.scanForPrinters();
  }
  
  // Print kitchen ticket for staff
  await printer.printOrder(order, isKitchen: true);
  
  // Wait a moment between prints
  await Future.delayed(const Duration(milliseconds: 500));
  
  // Print customer receipt
  await printer.printOrder(order, isKitchen: false);
  
  print('✓ Both receipts printed');
}
```

### Error Handling

```dart
Future<void> safePrint(Order order) async {
  final printer = PrinterService();
  
  try {
    // Scan for printers
    final printers = await printer.scanForPrinters();
    
    if (printers.isEmpty) {
      throw PrinterException('No printers found');
    }
    
    // Connect
    await printer.connectToPrinter();
    
    // Print
    await printer.printOrder(order, isKitchen: true);
    
    print('✓ Print successful');
    
  } on PrinterException catch (e) {
    print('❌ Printer error: ${e.message}');
    // Show user-friendly error
    _showErrorDialog('Printer Error', e.message);
    
  } catch (e) {
    print('❌ Unexpected error: $e');
    _showErrorDialog('Error', 'Failed to print: $e');
    
  } finally {
    // Clean up
    await printer.disconnect();
  }
}
```

## Troubleshooting

### No Printers Found

**Problem**: `scanForPrinters()` returns empty list

**Solutions**:
1. Check USB cable is connected
2. Verify printer is powered on
3. Check network connection (for network printers)
4. Restart printer
5. Check printer drivers are installed

### Connection Failed

**Problem**: `connectToPrinter()` throws exception

**Solutions**:
1. Verify printer is turned on
2. Check USB port/cable
3. Try different USB port
4. Restart printer
5. Check printer is not being used by another app

### Print Quality Issues

**Problem**: Receipt prints but looks wrong

**Solutions**:
1. Check paper is loaded correctly
2. Clean printer head
3. Replace thermal paper
4. Check paper width (should be 80mm)
5. Adjust printer settings

### Partial Prints

**Problem**: Receipt cuts off or only prints partially

**Solutions**:
1. Check paper roll isn't empty
2. Verify paper feed mechanism
3. Check for paper jams
4. Ensure proper paper alignment
5. Test with `testPrint()` first

## Current Implementation Status

### ✅ Implemented
- Receipt formatting (kitchen & admin)
- Printer service structure
- Error handling
- Console output for testing

### 🚧 In Development
- Actual USB printer connection
- Network printer support
- ESC/POS command generation
- Platform-specific implementations

### 📝 Implementation Notes

The current version prints to console for demonstration. To integrate with actual thermal printers:

1. **For USB Printers:**
   - Use platform channels (native code)
   - Implement ESC/POS commands
   - Handle printer status events

2. **For Network Printers:**
   - Use socket connections
   - Send raw ESC/POS data
   - Handle network errors

3. **For Bluetooth Printers:**
   - Use flutter_blue plugin
   - Implement Bluetooth connection
   - Handle pairing

## Best Practices

### 1. Always Scan Before First Print

```dart
final printer = PrinterService();
if (!printer.hasPrinter) {
  await printer.scanForPrinters();
}
```

### 2. Handle Errors Gracefully

```dart
try {
  await printer.printOrder(order, isKitchen: true);
} on PrinterException catch (e) {
  // Show user-friendly message
  showErrorDialog(e.message);
} catch (e) {
  // Log unexpected errors
  print('Unexpected: $e');
}
```

### 3. Test Connection First

```dart
// Before printing orders
await printer.testPrint();
```

### 4. Don't Block UI

```dart
// Use async/await properly
ElevatedButton(
  onPressed: () async {
    // Show loading indicator
    showDialog(...);
    await printer.printOrder(order, isKitchen: true);
    Navigator.pop(context); // Hide loading
  },
  child: const Text('Print'),
)
```

### 5. Manage Printer State

```dart
// Create once, reuse
class MyApp extends StatelessWidget {
  static final printer = PrinterService();
  
  @override
  Widget build(BuildContext context) {
    return MaterialApp(...);
  }
}
```

## Future Enhancements

- [ ] Auto-reconnect on disconnect
- [ ] Print queue for multiple orders
- [ ] Print preview before sending
- [ ] Multiple printer support
- [ ] Custom receipt templates
- [ ] Logo/image printing
- [ ] Barcode/QR code generation
- [ ] Receipt archiving
- [ ] Print statistics
- [ ] Remote printing

## Support

For printer integration issues:
1. Check console logs for error details
2. Verify printer compatibility (ESC/POS)
3. Test with `testPrint()` method
4. Check printer manufacturer documentation
5. Review platform-specific requirements

---

**Version**: 1.0.0  
**Last Updated**: December 2025  
**Status**: Console output implemented, hardware integration pending


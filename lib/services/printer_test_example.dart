// Example: How to test the Printer Service
// This file demonstrates how to use the printer service

import 'printer_service.dart';
import '../models/models.dart';

/// Example function showing complete printer workflow
Future<void> examplePrinterUsage() async {
  // 1. Create printer service
  final printer = PrinterService();
  
  print('\n=== Printer Service Example ===\n');
  
  // 2. Scan for available printers
  print('Step 1: Scanning for printers...');
  try {
    final printers = await printer.scanForPrinters();
    print('Found ${printers.length} printer(s)');
    for (var p in printers) {
      print('  - $p');
    }
  } catch (e) {
    print('Error scanning: $e');
    return;
  }
  
  print('\n');
  
  // 3. Check printer status
  print('Step 2: Checking printer status...');
  final status = printer.getPrinterStatus();
  print('Selected: ${status.printerName}');
  print('Connected: ${status.isConnected}');
  
  print('\n');
  
  // 4. Create a sample order
  print('Step 3: Creating sample order...');
  final sampleOrder = Order(
    id: 123,
    orderNumber: 123,
    type: OrderType.dineIn,
    status: OrderStatus.accepted,
    items: [
      OrderItem(
        product: Product(
          id: 1,
          name: 'Cheeseburger',
          price: 9.99,
        ),
        quantity: 2,
      ),
      OrderItem(
        product: Product(
          id: 2,
          name: 'French Fries',
          price: 3.99,
        ),
        quantity: 1,
      ),
      OrderItem(

        product: Product(
          id: 3,
          name: 'Cola',
          price: 2.50,
        ),
        quantity: 1,

      ),
    ],
    notes: 'Please prepare quickly, customer is in a hurry',
    createdAt: DateTime.now(),
  );
  
  print('\n');
  
  // 5. Print kitchen ticket (no prices)
  print('Step 4: Printing KITCHEN TICKET...');
  try {
    await printer.printOrder(sampleOrder, isKitchen: true);
  } catch (e) {
    print('Error printing kitchen ticket: $e');
  }
  
  print('\n');
  
  // 6. Wait a moment
  await Future.delayed(const Duration(seconds: 1));
  
  // 7. Print admin receipt (with prices)
  print('Step 5: Printing ADMIN RECEIPT...');
  try {
    await printer.printOrder(sampleOrder, isKitchen: false);
  } catch (e) {
    print('Error printing receipt: $e');
  }
  
  print('\n');
  
  // 8. Test print
  print('Step 6: Sending test print...');
  try {
    await printer.testPrint();
  } catch (e) {
    print('Error test printing: $e');
  }
  
  print('\n');
  print('=== Example Complete ===\n');
  
  // 9. Disconnect
  await printer.disconnect();
}

/// Run this to test the printer service
void main() async {
  await examplePrinterUsage();
}


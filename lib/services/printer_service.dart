import 'package:intl/intl.dart';
import '../models/models.dart';

/// Thermal Printer Service for Tap Console
///
/// This service handles printing orders to thermal printers.
/// It supports both kitchen tickets (no prices) and admin receipts (with prices).
///
/// Note: Actual printer integration requires platform-specific implementation.
/// This service provides the structure and ESC/POS command generation.
/// Шапка чека — то, что гость читает первой строкой.
/// Заглушка: настоящее название кафе должно приходить из настроек.
const String _receiptHeader = 'Tap Cafe';

class PrinterService {
  String? _selectedPrinterName;
  bool _isConnected = false;

  // Getters
  String? get selectedPrinterName => _selectedPrinterName;
  bool get isConnected => _isConnected;
  bool get hasPrinter => _selectedPrinterName != null;

  /// Scan for available thermal printers
  ///
  /// Returns a list of available printer names.
  /// In production, this would scan USB and network printers.
  Future<List<String>> scanForPrinters() async {
    try {
      print('🔍 Scanning for thermal printers...');

      // TODO: Implement actual printer scanning
      // This is a placeholder that simulates finding printers
      await Future.delayed(const Duration(milliseconds: 500));

      // Simulated printer list
      final printers = <String>[
        'USB Thermal Printer',
        'Network Printer (192.168.1.100)',
      ];

      print('✅ Found ${printers.length} printer(s)');
      for (var printer in printers) {
        print('   - $printer');
      }

      // Auto-select first printer if available
      if (printers.isNotEmpty && _selectedPrinterName == null) {
        _selectedPrinterName = printers.first;
        print('✅ Auto-selected: $_selectedPrinterName');
      }

      return printers;
    } catch (e) {
      print('❌ Error scanning for printers: $e');
      rethrow;
    }
  }

  /// Select a specific printer by name
  void selectPrinter(String printerName) {
    _selectedPrinterName = printerName;
    print('🖨️ Selected printer: $printerName');
  }

  /// Connect to the selected printer
  Future<bool> connectToPrinter() async {
    if (_selectedPrinterName == null) {
      throw PrinterException('No printer selected');
    }

    try {
      print('🔌 Connecting to $_selectedPrinterName...');

      // TODO: Implement actual printer connection
      await Future.delayed(const Duration(milliseconds: 300));

      _isConnected = true;
      print('✅ Connected to printer');
      return true;
    } catch (e) {
      print('❌ Error connecting to printer: $e');
      _isConnected = false;
      throw PrinterException('Failed to connect: $e');
    }
  }

  /// Disconnect from the printer
  Future<void> disconnect() async {
    try {
      _isConnected = false;
      print('🔌 Disconnected from printer');
    } catch (e) {
      print('❌ Error disconnecting: $e');
    }
  }

  /// Print an order
  ///
  /// [order] - The order to print
  /// [isKitchen] - If true, prints kitchen ticket (no prices, large text)
  ///               If false, prints admin receipt (with prices and total)
  Future<void> printOrder(Order order, {bool isKitchen = false}) async {
    if (_selectedPrinterName == null) {
      throw PrinterException(
        'No printer selected. Please scan and select a printer first.',
      );
    }

    try {
      print(
        '🖨️ Printing order #${order.id} (${isKitchen ? 'Kitchen' : 'Admin'})...',
      );

      // Generate receipt data
      final receiptData = _generateReceipt(order, isKitchen: isKitchen);

      // Connect if not already connected
      if (!_isConnected) {
        await connectToPrinter();
      }

      // TODO: Send to actual printer
      // In production, this would send the ESC/POS commands to the printer
      await Future.delayed(const Duration(milliseconds: 500));

      // For now, print to console for demonstration
      print('─' * 48);
      print(receiptData);
      print('─' * 48);

      print('✅ Order #${order.id} printed successfully');
    } catch (e) {
      print('❌ Error printing order: $e');
      throw PrinterException('Failed to print: $e');
    }
  }

  /// Generate receipt text
  String _generateReceipt(Order order, {required bool isKitchen}) {
    final buffer = StringBuffer();

    if (isKitchen) {
      buffer.write(_generateKitchenTicket(order));
    } else {
      buffer.write(_generateAdminReceipt(order));
    }

    return buffer.toString();
  }

  /// Generate kitchen ticket (no prices, large text)
  String _generateKitchenTicket(Order order) {
    final buffer = StringBuffer();
    final dateFormat = DateFormat('MMM dd, yyyy HH:mm');
    final orderDate = order.createdAt ?? DateTime.now();

    // Header
    buffer.writeln();
    buffer.writeln(_center(_receiptHeader));
    buffer.writeln();
    buffer.writeln(_center('*** KITCHEN TICKET ***'));
    buffer.writeln();
    buffer.writeln('=' * 48);

    // Order Info
    buffer.writeln('Date: ${dateFormat.format(orderDate)}');
    buffer.writeln();
    buffer.writeln('Order #${order.id}');
    buffer.writeln();
    buffer.writeln('Type: ${_getOrderTypeDisplay(order.type)}');

    buffer.writeln('=' * 48);
    buffer.writeln();

    // Items
    buffer.writeln('ITEMS:');
    buffer.writeln();

    for (final item in order.items) {
      final itemName = item.product?.name ?? 'Item #${item.product?.id}';
      buffer.writeln('${item.quantity}x  $itemName');
      buffer.writeln();
    }

    // Order notes
    if (order.notes != null && order.notes!.isNotEmpty) {
      buffer.writeln('=' * 48);
      buffer.writeln('SPECIAL INSTRUCTIONS:');
      buffer.writeln(order.notes);
    }

    buffer.writeln();
    buffer.writeln('=' * 48);
    buffer.writeln(
      _center('Printed: ${DateFormat('HH:mm:ss').format(DateTime.now())}'),
    );
    buffer.writeln();

    return buffer.toString();
  }

  /// Generate admin receipt (with prices and total)
  String _generateAdminReceipt(Order order) {
    final buffer = StringBuffer();
    final dateFormat = DateFormat('MMM dd, yyyy HH:mm');
    final orderDate = order.createdAt ?? DateTime.now();

    // Header
    buffer.writeln();
    buffer.writeln(_center(_receiptHeader));
    buffer.writeln();
    buffer.writeln(_center('RECEIPT'));
    buffer.writeln();
    buffer.writeln('=' * 48);

    // Order Info
    buffer.writeln('Date: ${dateFormat.format(orderDate)}');
    buffer.writeln('Order #${order.id}');
    buffer.writeln('Type: ${_getOrderTypeDisplay(order.type)}');

    buffer.writeln('=' * 48);
    buffer.writeln();

    // Items header
    buffer.writeln(_formatRow('Item', 'Qty', 'Price'));
    buffer.writeln('-' * 48);

    // Items
    for (final item in order.items) {
      final itemName = item.product?.name ?? 'Item #${item.product?.id}';
      final totalPrice = (item.product?.price ?? 0) * item.quantity;

      buffer.writeln(
        _formatRow(
          itemName,
          '${item.quantity}',
          '\$${totalPrice.toStringAsFixed(2)}',
        ),
      );

      // Show unit price if quantity > 1
      if (item.quantity > 1) {
        buffer.writeln('  @ \$${item.product?.price.toStringAsFixed(2)} each');
      }
    }

    buffer.writeln('=' * 48);

    // Total
    buffer.writeln(
      _formatRow(
        'TOTAL',
        '',
        '\$${order.items.length.toStringAsFixed(2)}',
        bold: true,
      ),
    );

    buffer.writeln('=' * 48);
    buffer.writeln();

    // Order notes
    if (order.notes != null && order.notes!.isNotEmpty) {
      buffer.writeln('Notes: ${order.notes}');
      buffer.writeln();
    }

    // Footer
    buffer.writeln(_center('Thank you for your order!'));
    buffer.writeln();
    buffer.writeln(_center(_receiptHeader));
    buffer.writeln(
      _center('Printed: ${DateFormat('HH:mm:ss').format(DateTime.now())}'),
    );
    buffer.writeln();

    return buffer.toString();
  }

  /// Test print to verify printer connection
  Future<void> testPrint() async {
    if (_selectedPrinterName == null) {
      throw PrinterException('No printer selected');
    }

    try {
      print('🖨️ Sending test print...');

      final buffer = StringBuffer();
      buffer.writeln();
      buffer.writeln(_center(_receiptHeader));
      buffer.writeln();
      buffer.writeln(_center('Test Print'));
      buffer.writeln();
      buffer.writeln('=' * 48);
      buffer.writeln(
        _center(
          'Date: ${DateFormat('MMM dd, yyyy HH:mm:ss').format(DateTime.now())}',
        ),
      );
      buffer.writeln('=' * 48);
      buffer.writeln();
      buffer.writeln(_center('Printer: $_selectedPrinterName'));
      buffer.writeln(_center('Status: Connected'));
      buffer.writeln();
      buffer.writeln(_center('✓ Test Successful'));
      buffer.writeln();

      // Connect if not already connected
      if (!_isConnected) {
        await connectToPrinter();
      }

      // TODO: Send to actual printer
      await Future.delayed(const Duration(milliseconds: 300));

      print('─' * 48);
      print(buffer.toString());
      print('─' * 48);

      print('✅ Test print successful');
    } catch (e) {
      print('❌ Test print failed: $e');
      throw PrinterException('Test print failed: $e');
    }
  }

  /// Get printer status
  PrinterStatus getPrinterStatus() {
    if (_selectedPrinterName == null) {
      return PrinterStatus(
        isConnected: false,
        printerName: 'No printer selected',
      );
    }

    return PrinterStatus(
      isConnected: _isConnected,
      printerName: _selectedPrinterName!,
    );
  }

  /// Helper methods for formatting

  String _center(String text, {int width = 48}) {
    if (text.length >= width) return text;
    final padding = (width - text.length) ~/ 2;
    return ' ' * padding + text;
  }

  String _formatRow(
    String col1,
    String col2,
    String col3, {
    bool bold = false,
  }) {
    final c1 = col1.padRight(24);
    final c2 = col2.padRight(6);
    final c3 = col3.padLeft(14);
    final row = '$c1$c2$c3';
    return bold ? row.toUpperCase() : row;
  }

  String _getOrderTypeDisplay(OrderType type) {
    switch (type) {
      case OrderType.dineIn:
        return 'Dine In';
      case OrderType.takeaway:
        return 'Takeaway';
      case OrderType.delivery:
        return 'Delivery';
    }
  }
}

/// Printer status model
class PrinterStatus {
  final bool isConnected;
  final String printerName;
  final String? printerAddress;
  final String? error;

  PrinterStatus({
    required this.isConnected,
    required this.printerName,
    this.printerAddress,
    this.error,
  });
}

/// Custom printer exception
class PrinterException implements Exception {
  final String message;

  PrinterException(this.message);

  @override
  String toString() => 'PrinterException: $message';
}

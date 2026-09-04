import 'package:dio/dio.dart';

import '../models/printer_status.dart';
import 'auth_service.dart';

/// Branch-level knobs the manager owns. The service charge was already wired
/// into every total on the backend and had no way to be set — this is it.
class BranchSettings {
  const BranchSettings({
    required this.serviceTaxPercent,
    required this.maxOrderDiscountPercent,
    this.receiptPrinterIp,
    required this.receiptPrinterPort,
    this.receiptPrinterLanguage = 'en',
  });

  /// Added on top of the order, after any discount: 200 at 10% is charged 220.
  final double serviceTaxPercent;
  final int maxOrderDiscountPercent;
  final String? receiptPrinterIp;
  final int receiptPrinterPort;

  /// What the guest's bill prints in — the counter's language, which need not
  /// be whatever the console is set to.
  final String receiptPrinterLanguage;

  factory BranchSettings.fromJson(Map<String, dynamic> json) => BranchSettings(
    serviceTaxPercent: (json['serviceTaxPercent'] as num?)?.toDouble() ?? 0,
    maxOrderDiscountPercent:
        (json['maxOrderDiscountPercent'] as num?)?.toInt() ?? 100,
    receiptPrinterIp: json['receiptPrinterIp'] as String?,
    receiptPrinterPort: (json['receiptPrinterPort'] as num?)?.toInt() ?? 9100,
    receiptPrinterLanguage:
        (json['receiptPrinterLanguage'] as String?) ?? 'en',
  );
}

class SettingsApiService {
  SettingsApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// Asks the branch's receipt printer how it is, right now.
  Future<PrinterStatus> testReceiptPrinter() async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/settings/receipt-printer/test',
      );
      return PrinterStatus.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Could not reach the printer: ${_message(error)}');
    }
  }

  Future<BranchSettings> fetch() async {
    try {
      final response = await _authService.authenticatedDio.get('/settings');
      return BranchSettings.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to load settings: ${_message(error)}');
    }
  }

  /// [setReceiptPrinter] toggles whether the receipt printer is touched at
  /// all, so editing the service charge cannot blank the printer and setting
  /// the printer cannot blank the charge. An empty [receiptPrinterIp] clears
  /// the printer — the backend reads "" as "no receipt printer".
  Future<BranchSettings> update({
    double? serviceTaxPercent,
    int? maxOrderDiscountPercent,
    bool setReceiptPrinter = false,
    String? receiptPrinterIp,
    int? receiptPrinterPort,
    String? receiptPrinterLanguage,
  }) async {
    try {
      final response = await _authService.authenticatedDio.patch(
        '/settings',
        data: {
          if (serviceTaxPercent != null) 'serviceTaxPercent': serviceTaxPercent,
          if (maxOrderDiscountPercent != null)
            'maxOrderDiscountPercent': maxOrderDiscountPercent,
          if (setReceiptPrinter) 'receiptPrinterIp': receiptPrinterIp ?? '',
          if (setReceiptPrinter && receiptPrinterPort != null)
            'receiptPrinterPort': receiptPrinterPort,
          if (receiptPrinterLanguage != null)
            'receiptPrinterLanguage': receiptPrinterLanguage,
        },
      );
      return BranchSettings.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to save settings: ${_message(error)}');
    }
  }

  String _message(DioException error) {
    final data = error.response?.data;
    if (data is Map && data['message'] != null) {
      final m = data['message'];
      return m is List ? m.join(', ') : m.toString();
    }
    return error.message ?? 'Unknown error';
  }
}

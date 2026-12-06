import 'package:dio/dio.dart';

import '../models/printer_status.dart';
import '../models/receipt_printer.dart';
import 'auth_service.dart';

/// Принтеры чеков у касс филиала, `/settings/receipt-printers`.
class ReceiptPrintersApiService {
  ReceiptPrintersApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Dio get _dio {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    return _authService.authenticatedDio;
  }

  /// Список принтеров касс. Null — бокс старше этого списка (404): тогда
  /// касса его не показывает и `printerId` к счёту не прикладывает.
  Future<List<ReceiptPrinter>?> fetchAll() async {
    try {
      final response = await _dio.get('/settings/receipt-printers');
      final data = response.data;
      final list = data is List
          ? data
          : (data is Map ? (data['items'] as List? ?? const []) : const []);
      return list
          .whereType<Map>()
          .map((row) => ReceiptPrinter.fromJson(Map<String, dynamic>.from(row)))
          .toList();
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      throw Exception('Failed to load receipt printers: ${_message(error)}');
    }
  }

  Future<ReceiptPrinter> create(ReceiptPrinter printer) async {
    try {
      final response = await _dio.post(
        '/settings/receipt-printers',
        data: printer.toJson(),
      );
      return ReceiptPrinter.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to create the printer: ${_message(error)}');
    }
  }

  Future<ReceiptPrinter> update(String id, ReceiptPrinter printer) async {
    try {
      final response = await _dio.patch(
        '/settings/receipt-printers/$id',
        data: printer.toJson(),
      );
      return ReceiptPrinter.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to save the printer: ${_message(error)}');
    }
  }

  Future<void> delete(String id) async {
    try {
      await _dio.delete('/settings/receipt-printers/$id');
    } on DioException catch (error) {
      throw Exception('Failed to delete the printer: ${_message(error)}');
    }
  }

  /// Как у принтера чеков филиала: статус прямо сейчас, а с [print] — ещё и
  /// тестовая страница.
  Future<PrinterStatus> test(String id, {bool print = false}) async {
    try {
      final response = await _dio.post(
        '/settings/receipt-printers/$id/test',
        data: print ? const {'print': true} : null,
      );
      return PrinterStatus.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Could not reach the printer: ${_message(error)}');
    }
  }

  String _message(DioException error) {
    final message = error.response?.data is Map
        ? (error.response!.data as Map)['message']
        : null;
    if (message is List) return message.join('. ');
    if (message != null) return '$message';
    return error.message ?? 'unknown error';
  }
}

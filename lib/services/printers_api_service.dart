import 'package:dio/dio.dart';

import '../models/printer.dart';
import '../models/printer_status.dart';
import 'auth_service.dart';

/// Kitchen stations and their printers, from `/kitchen/stations`.
class PrintersApiService {
  PrintersApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Dio get _dio {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    return _authService.authenticatedDio;
  }

  Future<List<Printer>> fetchAll() async {
    try {
      final response = await _dio.get('/kitchen/stations');
      final data = response.data;
      final list = data is List
          ? data
          : (data is Map ? (data['items'] as List? ?? const []) : const []);
      return list
          .whereType<Map<String, dynamic>>()
          .map(Printer.fromJson)
          .toList();
    } on DioException catch (error) {
      throw Exception('Failed to load printers: ${_message(error)}');
    }
  }

  Future<Printer> create(Printer printer) async {
    try {
      final response = await _dio.post(
        '/kitchen/stations',
        data: printer.toCreateJson(),
      );
      return Printer.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to create the printer: ${_message(error)}');
    }
  }

  Future<Printer> update(String id, Printer printer) async {
    try {
      final response = await _dio.patch(
        '/kitchen/stations/$id',
        data: printer.toUpdateJson(),
      );
      return Printer.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to save the printer: ${_message(error)}');
    }
  }

  /// Asks the station's printer how it is, right now. With [print] the box
  /// also prints a test page laid out for the station's paper width.
  Future<PrinterStatus> test(String id, {bool print = false}) async {
    try {
      final response = await _dio.post(
        '/kitchen/stations/$id/test',
        data: print ? const {'print': true} : null,
      );
      return PrinterStatus.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Could not reach the printer: ${_message(error)}');
    }
  }

  Future<void> delete(String id) async {
    try {
      await _dio.delete('/kitchen/stations/$id');
    } on DioException catch (error) {
      throw Exception('Failed to delete the printer: ${_message(error)}');
    }
  }

  /// Validation failures come back as a list of strings; printing the list
  /// verbatim puts brackets in front of the user, so join it.
  String _message(DioException error) {
    final message = error.response?.data is Map
        ? (error.response!.data as Map)['message']
        : null;
    if (message is List) return message.join('. ');
    if (message != null) return '$message';
    return error.message ?? 'unknown error';
  }
}

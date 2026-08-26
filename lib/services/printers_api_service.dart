import 'package:dio/dio.dart';

import '../models/printer.dart';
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

  Future<void> delete(String id) async {
    try {
      await _dio.delete('/kitchen/stations/$id');
    } on DioException catch (error) {
      throw Exception('Failed to delete the printer: ${_message(error)}');
    }
  }

  String _message(DioException error) {
    final data = error.response?.data;
    if (data is Map && data['message'] != null) return '${data['message']}';
    return error.message ?? 'unknown error';
  }
}

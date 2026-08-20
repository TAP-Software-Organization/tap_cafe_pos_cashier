import 'package:dio/dio.dart';

import '../models/promotion.dart';
import 'auth_service.dart';

/// Authenticated promotions management API (`/promotions`).
class PromotionsApiService {
  PromotionsApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Future<List<Promotion>> list() async {
    _requireAuth();
    try {
      final response = await _authService.authenticatedDio.get('/promotions');
      final data = response.data;
      if (data is! List)
        throw Exception('Unexpected promotions response format');
      return data
          .map((e) => Promotion.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw Exception('Failed to load promotions: ${_message(error)}');
    }
  }

  Future<Promotion> create(Map<String, dynamic> payload) async {
    _requireAuth();
    try {
      final response = await _authService.authenticatedDio.post(
        '/promotions',
        data: payload,
      );
      return Promotion.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to create promotion: ${_message(error)}');
    }
  }

  Future<Promotion> update(String id, Map<String, dynamic> payload) async {
    _requireAuth();
    try {
      final response = await _authService.authenticatedDio.patch(
        '/promotions/$id',
        data: payload,
      );
      return Promotion.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to update promotion: ${_message(error)}');
    }
  }

  Future<void> delete(String id) async {
    _requireAuth();
    try {
      await _authService.authenticatedDio.delete('/promotions/$id');
    } on DioException catch (error) {
      throw Exception('Failed to delete promotion: ${_message(error)}');
    }
  }

  Future<Promotion> setActive(String id, bool isActive) =>
      update(id, {'isActive': isActive});

  void _requireAuth() {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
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

import 'package:dio/dio.dart';

import '../models/pos_order.dart';
import 'auth_service.dart';

class OrdersApiService {
  OrdersApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Future<List<PosOrder>> fetchOrders() async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.get('/orders');

      final data = response.data;
      if (data is! List) {
        throw Exception('Unexpected orders response format');
      }

      return data
          .map((item) => PosOrder.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to fetch orders: $message');
    }
  }

  Future<void> cancelOrder({
    required String orderId,
    required String reason,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      await _authService.authenticatedDio.post(
        '/orders/$orderId/cancel',
        data: {'reason': reason},
      );
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to cancel order: $message');
    }
  }

  Future<void> closeOrder({required String orderId}) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      await _authService.authenticatedDio.post('/orders/$orderId/close');
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to close order: $message');
    }
  }
}

import 'package:dio/dio.dart';

import '../models/paginated_orders.dart';
import 'auth_service.dart';

class OrdersApiService {
  OrdersApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// One page of orders. Status, date range and free text are all applied by
  /// the API — searching only the page in hand would quietly miss matches on
  /// every other page.
  Future<PaginatedOrders> fetchOrders({
    int page = 1,
    int limit = 25,
    String? status,
    String? search,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      final response = await _authService.authenticatedDio.get(
        '/orders',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (status != null && status.isNotEmpty) 'status': status,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          if (dateFrom != null)
            'dateFrom': _startOfDay(dateFrom).toIso8601String(),
          if (dateTo != null) 'dateTo': _endOfDay(dateTo).toIso8601String(),
        },
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw Exception('Unexpected orders response format');
      }
      return PaginatedOrders.fromJson(data);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to fetch orders: $message');
    }
  }

  /// The picker hands back bare dates; the API compares instants, so the range
  /// is widened to cover the whole of both days.
  static DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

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

  /// Prints the guest's bill and records that it was asked for — the step
  /// before payment.
  Future<void> requestBill({required String orderId}) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post('/orders/$orderId/bill');
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to print the bill: $message');
    }
  }

  /// Takes the money and finishes the order in one step: capturing a payment
  /// that covers the total closes the order and frees the table. There is no
  /// separate "paid" state to close afterwards.
  Future<void> payOrder({
    required String orderId,
    required double amount,
    String type = 'CASH',
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post(
        '/orders/$orderId/payments',
        data: {'type': type, 'amount': amount},
      );
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to pay order: $message');
    }
  }
}

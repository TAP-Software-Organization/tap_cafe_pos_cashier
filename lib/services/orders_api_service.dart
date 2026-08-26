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
    String? tableId,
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
          if (tableId != null && tableId.isNotEmpty) 'tableId': tableId,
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

  /// Opens an order from the counter. The server rejects an empty one, so the
  /// caller must have at least one line.
  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> body) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      final response = await _authService.authenticatedDio.post(
        '/orders',
        data: body,
      );
      return (response.data as Map).cast<String, dynamic>();
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map
          ? (data['message'] ?? error.message)
          : error.message;
      throw Exception(message is List ? message.join(', ') : '$message');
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
  /// Changes one line of a live order.
  ///
  /// Per-item, not a batch save: the server prices and re-tickets each line on
  /// its own, and a batch would hide which one failed.
  Future<void> updateItem({
    required String orderId,
    required String itemId,
    int? quantity,
    List<String>? extraIds,
    List<Map<String, dynamic>>? comboSlotSelections,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.patch(
        '/orders/$orderId/items/$itemId',
        data: {
          if (quantity != null) 'quantity': quantity,
          if (extraIds != null) 'extraIds': extraIds,
          if (comboSlotSelections != null)
            'comboSlotSelections': comboSlotSelections,
        },
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to change the item'));
    }
  }

  /// Takes a refused line off the order. [chargeGuest] is the cashier's call:
  /// a dish that was made and then refused is not automatically free.
  Future<void> settleItemCancel({
    required String orderId,
    required String itemId,
    required bool chargeGuest,
    String? reason,
    String? note,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post(
        '/orders/$orderId/items/$itemId/cancel',
        data: {
          'chargeGuest': chargeGuest,
          if (reason != null) 'reason': reason,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to cancel the item'));
    }
  }

  /// Turns down a waiter's request — the dish stands and stays billed.
  Future<void> rejectItemCancel({
    required String orderId,
    required String itemId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.delete(
        '/orders/$orderId/items/$itemId/cancel-request',
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to reject the request'));
    }
  }

  String _errorMessage(DioException error, String fallback) {
    final data = error.response?.data;
    final message = data is Map
        ? (data['message'] ?? error.message)
        : error.message;
    return '$fallback: ${message is List ? message.join(', ') : message}';
  }

  /// Releases the lines a guest added to an already-accepted order so the
  /// kitchen can have them.
  Future<void> acceptPendingItems({required String orderId}) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post('/orders/$orderId/accept-items');
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to accept the new items: $message');
    }
  }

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

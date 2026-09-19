import 'package:dio/dio.dart';

import '../models/courier.dart';
import '../models/courier_delivery.dart';
import 'auth_service.dart';

/// The courier leg, as the till is allowed to touch it: read who rides for
/// this branch, name one on a delivery order, take them off it again.
///
/// Everything after that — accepting, setting off, arriving — the courier does
/// in their own app against the cloud, and it reaches us by sync.
class CouriersApiService {
  CouriersApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Future<List<Courier>> fetchCouriers() async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.get('/couriers');
      final data = response.data;
      if (data is! List) throw Exception('Unexpected couriers response format');
      return data
          .map((item) => Courier.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw _wrapError('Failed to fetch couriers', error);
    }
  }

  Future<CourierDelivery> fetchForOrder(String orderId) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.get(
        '/couriers/order/$orderId',
      );
      return CourierDelivery.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to read the delivery', error);
    }
  }

  Future<CourierDelivery> assign({
    required String orderId,
    required String courierId,
  }) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.post(
        '/couriers/assign',
        data: {'orderId': orderId, 'courierId': courierId},
      );
      return CourierDelivery.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to assign the courier', error);
    }
  }

  Future<void> unassign(String orderId) async {
    _ensureAuthenticated();
    try {
      await _authService.authenticatedDio.post('/couriers/unassign/$orderId');
    } on DioException catch (error) {
      throw _wrapError('Failed to take the courier off', error);
    }
  }

  void _ensureAuthenticated() {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
  }

  Exception _wrapError(String prefix, DioException error) {
    final message = error.response?.data is Map
        ? ((error.response?.data as Map)['message'] ?? error.message)
        : error.message;
    return Exception('$prefix: $message');
  }
}

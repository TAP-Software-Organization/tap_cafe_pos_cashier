import 'package:dio/dio.dart';

import '../models/courier.dart';
import '../models/courier_delivery.dart';
import 'auth_service.dart';

/// The courier leg, as the till is allowed to touch it: keep the roster, name
/// a courier on a delivery order, take them off it again.
///
/// Everything after that — accepting, setting off, arriving — the courier does
/// in their own app against the cloud, and it reaches us by sync.
class CouriersApiService {
  CouriersApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// [includeInactive] returns the ones stood down too — the roster in the
  /// staff list. The assignment picker wants the default, active-only.
  Future<List<Courier>> fetchCouriers({bool includeInactive = false}) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.get(
        '/couriers',
        queryParameters: {if (includeInactive) 'includeInactive': 'true'},
      );
      final data = response.data;
      if (data is! List) throw Exception('Unexpected couriers response format');
      return data
          .map((item) => Courier.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw _wrapError('Failed to fetch couriers', error);
    }
  }

  /// Takes a courier on: a login they sign in to the courier app with, plus
  /// the profile. Both rows sync up, so the account works on the cloud too.
  Future<Courier> createCourier({
    required String name,
    required String phone,
    required String password,
    required CourierVehicle vehicle,
  }) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.post(
        '/couriers',
        data: {
          'name': name.trim(),
          // Sent as typed: the backend normalises it the same way the remote
          // does, so the courier signs in under the number it settles on.
          'phone': phone.trim(),
          'password': password,
          'vehicle': vehicle.wire,
        },
      );
      return Courier.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to create the courier', error);
    }
  }

  Future<Courier> updateCourier(
    String courierId, {
    String? name,
    CourierVehicle? vehicle,
    bool? isActive,
    String? password,
  }) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.patch(
        '/couriers/$courierId',
        data: {
          if (name != null) 'name': name.trim(),
          if (vehicle != null) 'vehicle': vehicle.wire,
          if (isActive != null) 'isActive': isActive,
          if (password != null && password.isNotEmpty) 'password': password,
        },
      );
      return Courier.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to update the courier', error);
    }
  }

  /// Stands a courier down. Never deletes — the runs they carried point at
  /// them, so the backend only clears the active flag.
  Future<void> deactivateCourier(String courierId) async {
    _ensureAuthenticated();
    try {
      await _authService.authenticatedDio.delete('/couriers/$courierId');
    } on DioException catch (error) {
      throw _wrapError('Failed to stand the courier down', error);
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

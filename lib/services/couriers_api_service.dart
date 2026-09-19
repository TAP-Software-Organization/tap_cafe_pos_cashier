import 'package:dio/dio.dart';

import '../models/courier.dart';
import '../models/courier_delivery.dart';
import 'auth_service.dart';

class CouriersApiService {
  CouriersApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Future<List<Courier>> fetchCouriers({bool includeInactive = true}) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.get(
        '/couriers',
        queryParameters: {if (includeInactive) 'includeInactive': 'true'},
      );
      return _list(response.data, Courier.fromJson, 'couriers');
    } on DioException catch (error) {
      throw _wrapError('Failed to fetch couriers', error);
    }
  }

  Future<Courier> createCourier({
    required String phone,
    required CourierVehicle vehicleType,
    String? username,
  }) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.post(
        '/couriers',
        data: {
          'phone': phone,
          'vehicleType': vehicleType.wire,
          if (username != null && username.trim().isNotEmpty)
            'username': username.trim(),
        },
      );
      return Courier.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to create courier', error);
    }
  }

  Future<Courier> updateCourier(
    String courierId, {
    String? username,
    CourierVehicle? vehicleType,
    bool? isActive,
  }) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.patch(
        '/couriers/$courierId',
        data: {
          if (username != null) 'username': username.trim(),
          if (vehicleType != null) 'vehicleType': vehicleType.wire,
          if (isActive != null) 'isActive': isActive,
        },
      );
      return Courier.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to update courier', error);
    }
  }

  Future<void> deleteCourier(String courierId) async {
    _ensureAuthenticated();
    try {
      await _authService.authenticatedDio.delete('/couriers/$courierId');
    } on DioException catch (error) {
      throw _wrapError('Failed to delete courier', error);
    }
  }

  Future<List<CourierDelivery>> fetchDeliveries() async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.get('/deliveries');
      return _list(response.data, CourierDelivery.fromJson, 'deliveries');
    } on DioException catch (error) {
      throw _wrapError('Failed to fetch deliveries', error);
    }
  }

  Future<List<DeliveryOrderBrief>> fetchUnassigned() async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.get(
        '/deliveries/unassigned',
      );
      return _list(response.data, DeliveryOrderBrief.fromJson, 'orders');
    } on DioException catch (error) {
      throw _wrapError('Failed to fetch orders waiting for a courier', error);
    }
  }

  Future<CourierDelivery> assign({
    required String orderId,
    required String courierId,
  }) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.post(
        '/deliveries/assign',
        data: {'orderId': orderId, 'courierId': courierId},
      );
      return CourierDelivery.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to assign the courier', error);
    }
  }

  Future<CourierDelivery> setStatus(
    String deliveryId, {
    required DeliveryRunStatus status,
    String? failReason,
  }) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.patch(
        '/deliveries/$deliveryId/status',
        data: {
          'status': status.wire,
          if (failReason != null && failReason.trim().isNotEmpty)
            'failReason': failReason.trim(),
        },
      );
      return CourierDelivery.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to move the delivery along', error);
    }
  }

  List<T> _list<T>(
    Object? data,
    T Function(Map<String, dynamic>) parse,
    String what,
  ) {
    if (data is! List) throw Exception('Unexpected $what response format');
    return data.map((item) => parse(item as Map<String, dynamic>)).toList();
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

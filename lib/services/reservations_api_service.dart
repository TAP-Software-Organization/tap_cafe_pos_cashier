import 'package:dio/dio.dart';

import '../models/reservation.dart';
import 'auth_service.dart';

/// The booking book.
class ReservationsApiService {
  ReservationsApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Dio get _dio => _authService.authenticatedDio;

  Future<List<Reservation>> fetch({DateTime? from, DateTime? to}) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/reservations',
        queryParameters: {
          'from': ?from?.toUtc().toIso8601String(),
          'to': ?to?.toUtc().toIso8601String(),
        },
      );
      return (response.data ?? const [])
          .map((e) => Reservation.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on DioException catch (error) {
      throw Exception(_message('Failed to load the bookings', error));
    }
  }

  Future<ReservationCounts> fetchCounts() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/reservations/counts',
      );
      return ReservationCounts.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      throw Exception(_message('Failed to count the bookings', error));
    }
  }

  Future<void> create({
    required String customerName,
    required String customerPhone,
    required DateTime reservedFor,
    required int guestsCount,

    /// Сколько стол держат. Бокс сам ставит полтора часа, когда не сказано,
    /// но кассир теперь называет конец брони сам.
    int? durationMinutes,
    String? tableId,
    String? notes,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/reservations',
        data: {
          'customerName': customerName,
          'customerPhone': customerPhone,
          'reservedFor': reservedFor.toUtc().toIso8601String(),
          'guestsCount': guestsCount,
          'durationMinutes': ?durationMinutes,
          'tableId': ?tableId,
          'notes': ?notes,
        },
      );
    } on DioException catch (error) {
      throw Exception(_message('Failed to take the booking', error));
    }
  }

  Future<void> setTable(String id, String tableId) async {
    try {
      await _dio.patch<Map<String, dynamic>>(
        '/reservations/$id',
        data: {'tableId': tableId},
      );
    } on DioException catch (error) {
      throw Exception(_message('Failed to give the booking a table', error));
    }
  }

  /// Предзаказ к брони: дописать блюда, снять строки. Кухня получит их,
  /// когда гостей посадят. Нужен бокс 1.1.31+.
  Future<void> changePreorder(
    String id, {
    List<Map<String, dynamic>> add = const [],
    List<String> remove = const [],
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/reservations/$id/preorder',
        data: {'add': add, 'remove': remove},
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        throw Exception(
          'Обновите бокс до 1.1.31, чтобы брать предзаказ на кассе',
        );
      }
      throw Exception(_message('Failed to save the preorder', error));
    }
  }

  Future<void> confirm(String id) => _act(id, 'confirm');

  Future<void> seat(String id) => _act(id, 'seat');

  Future<void> noShow(String id) => _act(id, 'no-show');

  Future<void> cancel(String id, {String? reason}) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/reservations/$id/cancel',
        data: {'reason': ?reason},
      );
    } on DioException catch (error) {
      throw Exception(_message('Failed to cancel the booking', error));
    }
  }

  Future<void> _act(String id, String action) async {
    try {
      await _dio.post<Map<String, dynamic>>('/reservations/$id/$action');
    } on DioException catch (error) {
      throw Exception(_message('Failed to update the booking', error));
    }
  }

  /// The server's own words when it has any — "полная посадка" beats
  /// "Request failed with status code 400".
  String _message(String fallback, DioException error) {
    final data = error.response?.data;
    if (data is Map && data['message'] != null) return '${data['message']}';
    return '$fallback: ${error.message}';
  }
}

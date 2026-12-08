import 'package:dio/dio.dart';

import '../models/shift.dart';
import 'auth_service.dart';

class ShiftsApiService {
  ShiftsApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Future<Shift?> fetchCurrentShift() async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.get(
        '/shifts/current',
      );
      if (response.data == null) return null;
      if (response.data is! Map<String, dynamic>) return null;
      return Shift.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to fetch current shift', error);
    }
  }

  Future<Shift> openShift({required double openingCash}) async {
    _ensureAuthenticated();
    try {
      final response = await _authService.authenticatedDio.post(
        '/shifts/open',
        data: {'openingCash': openingCash},
      );
      return Shift.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to open shift', error);
    }
  }

  /// [countedCard] — the card terminal's total, sent only when the cashier
  /// entered it (the box asks for it from 1.1.20; an older box never sees it).
  Future<Shift> closeShift({
    required double closingCash,
    String? notes,
    double? countedCard,
  }) async {
    _ensureAuthenticated();
    try {
      final data = <String, dynamic>{'closingCash': closingCash};
      if (countedCard != null) data['countedCard'] = countedCard;
      final trimmedNotes = notes?.trim();
      if (trimmedNotes != null && trimmedNotes.isNotEmpty) {
        data['notes'] = trimmedNotes;
      }

      final response = await _authService.authenticatedDio.post(
        '/shifts/close',
        data: data,
      );
      return Shift.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to close shift', error);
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

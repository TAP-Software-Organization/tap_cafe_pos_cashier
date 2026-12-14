import '../models/table_time.dart';
import 'auth_service.dart';

/// Время стола — то, что касса спрашивает у бокса.
///
/// Считает бокс: он рядом со столом, и когда интернет пропадает, время не
/// должно останавливаться вместе с ним. Касса показывает и нажимает.
class TableTimeApiService {
  TableTimeApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// Поле, а не `new` на месте: экран времени проверяется виджет-тестом, а
  /// он в сеть не ходит.
  static TableTimeApiService instance = TableTimeApiService();

  /// Живая доска: столы, их сеансы, цена часа и счёт.
  Future<List<TableTimeTile>> board() async {
    final response = await _authService.authenticatedDio.get(
      '/table-time/board',
    );
    final data = response.data as Map<String, dynamic>;
    return ((data['items'] as List?) ?? const [])
        .map((item) => TableTimeTile.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<TableTariff>> tariffs() async {
    final response = await _authService.authenticatedDio.get(
      '/table-time/tariffs',
    );
    final data = response.data;
    if (data is! List) return const [];
    return data
        .map((item) => TableTariff.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<TableTariff> saveTariff({
    String? id,
    required String name,
    String? hallId,
    String? tableId,
    required int daysMask,
    required int fromMinute,
    required int toMinute,
    required double pricePerHour,
    required int minMinutes,
    required int roundingMinutes,
    bool? isActive,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'hallId': hallId,
      'tableId': tableId,
      'daysMask': daysMask,
      'fromMinute': fromMinute,
      'toMinute': toMinute,
      'pricePerHour': pricePerHour,
      'minMinutes': minMinutes,
      'roundingMinutes': roundingMinutes,
      if (isActive != null) 'isActive': isActive,
    };
    final response = id == null
        ? await _authService.authenticatedDio.post(
            '/table-time/tariffs',
            data: body,
          )
        : await _authService.authenticatedDio.patch(
            '/table-time/tariffs/$id',
            data: body,
          );
    return TableTariff.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteTariff(String id) async {
    await _authService.authenticatedDio.delete('/table-time/tariffs/$id');
  }

  Future<TableSessionView> start({
    required String tableId,
    int? prepaidMinutes,
    int? guestsCount,
    bool overrideBookingHold = false,
    bool joinOpenBill = false,
    String? note,
  }) async {
    final response = await _authService.authenticatedDio.post(
      '/table-time/sessions',
      data: {
        'tableId': tableId,
        if (prepaidMinutes != null) 'prepaidMinutes': prepaidMinutes,
        if (guestsCount != null) 'guestsCount': guestsCount,
        if (overrideBookingHold) 'overrideBookingHold': true,
        if (joinOpenBill) 'joinOpenBill': true,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    return TableSessionView.fromJson(response.data as Map<String, dynamic>);
  }

  Future<TableSessionView> pause(String id, {String? reason}) async {
    final response = await _authService.authenticatedDio.post(
      '/table-time/sessions/$id/pause',
      data: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    return TableSessionView.fromJson(response.data as Map<String, dynamic>);
  }

  Future<TableSessionView> resume(String id) async {
    final response = await _authService.authenticatedDio.post(
      '/table-time/sessions/$id/resume',
    );
    return TableSessionView.fromJson(response.data as Map<String, dynamic>);
  }

  Future<TableSessionView> extend(String id, int minutes) async {
    final response = await _authService.authenticatedDio.post(
      '/table-time/sessions/$id/extend',
      data: {'minutes': minutes},
    );
    return TableSessionView.fromJson(response.data as Map<String, dynamic>);
  }

  Future<TableSessionView> move(
    String id,
    String tableId, {
    String? reason,
  }) async {
    final response = await _authService.authenticatedDio.post(
      '/table-time/sessions/$id/move',
      data: {
        'tableId': tableId,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    return TableSessionView.fromJson(response.data as Map<String, dynamic>);
  }

  Future<TableSessionView> stop(String id) async {
    final response = await _authService.authenticatedDio.post(
      '/table-time/sessions/$id/stop',
    );
    return TableSessionView.fromJson(response.data as Map<String, dynamic>);
  }

  /// Сеансы стола, новые сверху. Бокс хранит и отрезки по тарифам.
  Future<List<TablePastSession>> history(
    String tableId, {
    int limit = 20,
  }) async {
    final response = await _authService.authenticatedDio.get(
      '/table-time/sessions',
      queryParameters: {'tableId': tableId, 'limit': limit},
    );
    final data = response.data;
    if (data is! List) return const [];
    return data
        .map((item) => TablePastSession.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<TableTimeReport> report({DateTime? from, DateTime? to}) async {
    final response = await _authService.authenticatedDio.get(
      '/table-time/report',
      queryParameters: {
        if (from != null) 'from': from.toUtc().toIso8601String(),
        if (to != null) 'to': to.toUtc().toIso8601String(),
      },
    );
    return TableTimeReport.fromJson(response.data as Map<String, dynamic>);
  }
}

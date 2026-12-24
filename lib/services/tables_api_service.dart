import 'package:dio/dio.dart';

import '../models/restaurant_hall.dart';
import '../models/restaurant_table.dart';
import 'auth_service.dart';

/// Бокс отказал и сказал почему («На столе «5» открыт заказ…»). Кассиру нужны
/// эти слова, а не «Exception: Failed to delete table: …».
class TablesRefusedException implements Exception {
  const TablesRefusedException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Бокс ещё не знает порядка залов и столов: его надо обновить.
class TablesOrderUnsupportedException implements Exception {
  const TablesOrderUnsupportedException();
}

class TablesApiService {
  TablesApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Future<List<RestaurantHall>> fetchHalls() async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.get('/tables/halls');
      final data = response.data;
      if (data is! List) {
        throw Exception('Unexpected halls response format');
      }
      return data
          .map((item) => RestaurantHall.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw _wrapError('Failed to fetch halls', error);
    }
  }

  Future<RestaurantHall> createHall({required String name}) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.post(
        '/tables/halls',
        data: {'name': name},
      );
      return RestaurantHall.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to create hall', error);
    }
  }

  Future<RestaurantHall> updateHall({
    required String id,
    String? name,
    bool? isActive,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (isActive != null) data['isActive'] = isActive;

    try {
      final response = await _authService.authenticatedDio.patch(
        '/tables/halls/$id',
        data: data,
      );
      return RestaurantHall.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to update hall', error);
    }
  }

  Future<void> deleteHall(String id) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      await _authService.authenticatedDio.delete('/tables/halls/$id');
    } on DioException catch (error) {
      _throwIfRefused(error);
      throw _wrapError('Failed to delete hall', error);
    }
  }

  /// Порядок залов: все id, как их расставили.
  Future<void> reorderHalls(List<String> ids) =>
      _putOrder('/tables/halls/order', ids);

  /// Порядок столов внутри одного зала.
  Future<void> reorderTables(String hallId, List<String> ids) =>
      _putOrder('/tables/halls/$hallId/tables/order', ids);

  Future<void> _putOrder(String path, List<String> ids) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      await _authService.authenticatedDio.put(path, data: {'ids': ids});
    } on DioException catch (error) {
      // Прежний бокс такого адреса не знает и отвечает «Cannot PUT …»; «Hall
      // not found» — это другое: зал удалили на соседней кассе.
      if (error.response?.statusCode == 404 &&
          _messageOf(error).startsWith('Cannot PUT')) {
        throw const TablesOrderUnsupportedException();
      }
      throw _wrapError('Failed to save the order', error);
    }
  }

  Future<List<RestaurantTable>> fetchTables({String? hallId}) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.get(
        '/tables/tables',
        queryParameters: hallId == null ? null : {'hallId': hallId},
      );
      final data = response.data;
      if (data is! List) {
        throw Exception('Unexpected tables response format');
      }
      return data
          .map((item) => RestaurantTable.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw _wrapError('Failed to fetch tables', error);
    }
  }

  Future<RestaurantTable> createTable({
    required String hallId,
    required String name,
    int? maxPeople,
    bool? timeOnly,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    final data = <String, dynamic>{'hallId': hallId, 'name': name};
    if (maxPeople != null) data['maxPeople'] = maxPeople;
    if (timeOnly != null) data['timeOnly'] = timeOnly;

    try {
      final response = await _authService.authenticatedDio.post(
        '/tables/tables',
        data: data,
      );
      return RestaurantTable.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to create table', error);
    }
  }

  Future<RestaurantTable> updateTable({
    required String id,
    String? name,
    int? maxPeople,
    bool? timeOnly,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (maxPeople != null) data['maxPeople'] = maxPeople;
    if (timeOnly != null) data['timeOnly'] = timeOnly;

    try {
      final response = await _authService.authenticatedDio.patch(
        '/tables/tables/$id',
        data: data,
      );
      return RestaurantTable.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to update table', error);
    }
  }

  Future<void> deleteTable(String id) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      await _authService.authenticatedDio.delete('/tables/tables/$id');
    } on DioException catch (error) {
      _throwIfRefused(error);
      throw _wrapError('Failed to delete table', error);
    }
  }

  Future<RestaurantTable> assignWaiters({
    required String tableId,
    required List<String> waiterIds,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.post(
        '/tables/tables/$tableId/waiters',
        data: {'waiterIds': waiterIds},
      );
      return RestaurantTable.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to assign waiters', error);
    }
  }

  Future<List<RestaurantTable>> assignTablesToWaiter({
    required String waiterId,
    required List<String> tableIds,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.post(
        '/tables/waiters/$waiterId/tables',
        data: {'tableIds': tableIds},
      );
      final data = response.data;
      if (data is! List) {
        return const [];
      }
      return data
          .map((item) => RestaurantTable.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw _wrapError('Failed to assign tables to waiter', error);
    }
  }

  /// Push tables together for one party. The head keeps the bill; the rest
  /// are served through it.
  Future<RestaurantTable> joinTables({
    required String headTableId,
    required List<String> tableIds,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.post(
        '/tables/tables/$headTableId/join',
        data: {'tableIds': tableIds},
      );
      return RestaurantTable.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to join tables', error);
    }
  }

  /// Take the party apart — all of it, or just the tables named.
  Future<RestaurantTable> splitTables({
    required String headTableId,
    List<String>? tableIds,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.post(
        '/tables/tables/$headTableId/split',
        data: {if (tableIds != null) 'tableIds': tableIds},
      );
      return RestaurantTable.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw _wrapError('Failed to split tables', error);
    }
  }

  Future<void> unassignWaiter({
    required String tableId,
    required String waiterId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      await _authService.authenticatedDio.delete(
        '/tables/tables/$tableId/waiters/$waiterId',
      );
    } on DioException catch (error) {
      throw _wrapError('Failed to unassign waiter', error);
    }
  }

  void _throwIfRefused(DioException error) {
    if (error.response?.statusCode == 409) {
      throw TablesRefusedException(_messageOf(error));
    }
  }

  String _messageOf(DioException error) {
    final data = error.response?.data;
    return '${data is Map ? (data['message'] ?? error.message) : error.message}';
  }

  Exception _wrapError(String prefix, DioException error) =>
      Exception('$prefix: ${_messageOf(error)}');
}

import 'package:dio/dio.dart';

import '../models/delivery_region.dart';
import 'auth_service.dart';

/// Районы курьерской службы, которые отдаёт бокс.
///
/// Пустой список — ресторан к службе не подключён или бокс старше 1.1.61:
/// выбора района тогда просто нет, и касса работает как раньше.
class DeliveryRegionsService {
  DeliveryRegionsService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// Поле, а не `new` на месте: выбор района проверяется виджет-тестом, а он
  /// не ходит в сеть.
  static DeliveryRegionsService instance = DeliveryRegionsService();

  /// Последний ответ бокса. По нему выбор открывается сразу, а подсказка
  /// гостя узнаёт район его прошлого заказа.
  List<DeliveryRegion> regions = const [];

  DeliveryRegion? byId(int? id) {
    for (final region in regions) {
      if (region.id == id) return region;
    }
    return null;
  }

  Future<List<DeliveryRegion>> load() async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/orders/delivery-regions',
      );
      final data = response.data;
      final list = data is Map ? data['regions'] : null;
      regions = [
        if (list is List)
          for (final item in list) ?DeliveryRegion.tryParse(item),
      ];
    } on DioException catch (error) {
      // Старый бокс такой ручки не знает и отвечает отказом. Пропала связь —
      // остаёмся с тем списком, что уже есть.
      final status = error.response?.statusCode;
      if (status == 400 || status == 404) regions = const [];
    } catch (_) {
      // Нет входа или адреса бокса — и выбирать пока нечего.
    }
    return regions;
  }
}

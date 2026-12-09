import 'package:dio/dio.dart';

import '../models/guest_hit.dart';
import 'auth_service.dart';

/// Кого филиал знает по телефону.
///
/// Спрашивается на каждый набранный символ, пока гость стоит у стойки, —
/// поэтому ошибку сети здесь не показывают: подсказок просто не будет, а
/// номер кассир введёт руками, как и раньше.
class CustomersApiService {
  CustomersApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// Тот, кого спрашивает корзина. Поле, а не `new` на месте: подсказки
  /// гостя проверяются виджет-тестом, а он не ходит в сеть.
  static CustomersApiService instance = CustomersApiService();

  Future<List<GuestHit>> lookup(String phone) async {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 3) return const [];
    try {
      final response = await _authService.authenticatedDio.get(
        '/customers/lookup',
        queryParameters: {'phone': digits},
      );
      final data = response.data;
      if (data is! List) return const [];
      return data
          .map((item) => GuestHit.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException {
      return const [];
    }
  }
}

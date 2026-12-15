import 'package:dio/dio.dart';

import '../models/guest.dart';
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

  /// Справочник гостей филиала — раздел «Гости».
  ///
  /// В отличие от подсказок, ошибку здесь прячем нельзя: человек пришёл
  /// именно за списком и должен увидеть, что список не загрузился.
  Future<GuestPage> list({
    String query = '',
    int page = 1,
    int pageSize = 50,
  }) async {
    final response = await _authService.authenticatedDio.get(
      '/customers',
      queryParameters: {
        if (query.trim().isNotEmpty) 'q': query.trim(),
        'page': page,
        'pageSize': pageSize,
      },
    );
    return GuestPage.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> create({
    required String fullName,
    String? phone,
    String? address,
    String? birthday,
    String? notes,
  }) async {
    await _authService.authenticatedDio.post(
      '/customers',
      data: {
        'fullName': fullName,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
        if (birthday != null && birthday.isNotEmpty) 'birthday': birthday,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
  }

  Future<void> update(
    String id, {
    required String fullName,
    String? phone,
    String? address,
    String? birthday,
    String? notes,
  }) async {
    await _authService.authenticatedDio.patch(
      '/customers/$id',
      data: {
        'fullName': fullName,
        'phone': phone?.trim() ?? '',
        'address': address?.trim() ?? '',
        // Пустая строка снимает дату: кассир стёр поле — значит, не знаем.
        'birthday': birthday ?? '',
        'notes': notes?.trim() ?? '',
      },
    );
  }
}

import 'package:dio/dio.dart';
import '../config/api_config.dart';
import '../models/menu_catalog.dart';
import '../utils/api_logging_interceptor.dart';
import 'api_rebase.dart';
import 'staff_client.dart';

/// Client for the public menu catalog
/// (`GET /public/menu/catalog`). No authentication, no parameters.
///
/// Returns the active catalog: categories, dishes,
/// and combos with nested slots/options.
/// extras, and combos.
class MenuApiService {
  static String get baseUrl => ApiConfig.baseUrl;

  late final Dio _dio;

  MenuApiService({String? customBaseUrl}) {
    _dio = Dio(
      BaseOptions(
        baseUrl: customBaseUrl ?? baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          // #170: «я касса, не гость». Бокс без него отдаёт время блюд с
          // запасом «не успеваем на N%» — для планшета; касса правит блюда
          // по прочитанному и сохранила бы раздутое время обратно.
          staffClientHeader: staffClientName,
        },
      ),
    );

    _dio.interceptors.add(buildApiLoggingInterceptor(tag: '[Menu]'));
    if (customBaseUrl == null) {
      _dio.interceptors.add(rebaseOn(() => baseUrl));
    }
  }

  /// Fetch the full public menu catalog (categories with nested dishes
  /// and combos, plus top-level combos).
  Future<MenuCatalog> getCatalog() async {
    try {
      final response = await _dio.get('/public/menu/catalog');

      if (response.statusCode == 200) {
        return MenuCatalog.fromJson(response.data as Map<String, dynamic>);
      }
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        error: 'Failed to fetch menu catalog',
      );
    } on DioException catch (e) {
      final message = e.response?.data is Map
          ? ((e.response?.data as Map)['message'] ?? e.message)
          : e.message;
      throw Exception('Failed to fetch menu catalog: $message');
    }
  }
}

import 'package:dio/dio.dart';
import '../models/menu_catalog.dart';
import '../utils/api_logging_interceptor.dart';

/// Client for the public, branch-scoped menu catalog
/// (`GET /public/menu/catalog`). No authentication required.
///
/// This is a separate backend/base URL from [ApiService], kept isolated
/// so it doesn't affect the existing orders/products/categories flows.
class MenuApiService {
  // static const String baseUrl = 'http://localhost:3000';
  static const String baseUrl = 'http://192.168.1.248:3000';

  /// Branch this tablet is currently configured for.
  static const String defaultBranchId =
      '80f5e858-c861-5d86-8b80-32f29f91e3bd';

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
        },
      ),
    );

    // Log every outgoing request and every incoming response/error in full.
    _dio.interceptors.add(buildApiLoggingInterceptor(tag: '[Menu]'));
  }

  /// Fetch the full menu catalog (categories with nested dishes, and
  /// combos) for a branch.
  ///
  /// [branchId] defaults to [defaultBranchId] when not provided.
  /// [includeInactive] also includes soft-disabled (isActive=false) rows.
  Future<MenuCatalog> getCatalog({
    String branchId = defaultBranchId,
    bool includeInactive = false,
  }) async {
    try {
      final response = await _dio.get(
        '/public/menu/catalog',
        queryParameters: {
          'branchId': branchId,
          if (includeInactive) 'includeInactive': includeInactive,
        },
      );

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

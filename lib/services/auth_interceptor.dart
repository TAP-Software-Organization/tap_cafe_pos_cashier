import 'package:dio/dio.dart';

import 'auth_service.dart';
import 'socket_service.dart';

/// Attaches the access token and retries once after refreshing on 401.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._dio, this._authService);

  final Dio _dio;
  final AuthService _authService;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _authService.accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final shouldRefresh =
        err.response?.statusCode == 401 && _canRefresh(err.requestOptions);

    if (!shouldRefresh) {
      handler.next(err);
      return;
    }

    try {
      await _authService.refreshTokens();

      final newToken = _authService.accessToken;
      if (newToken != null && newToken.isNotEmpty) {
        SocketService.instance.reconnectWithToken(newToken);
      }

      final response = await _dio.fetch(
        err.requestOptions.copyWith(
          headers: {
            ...err.requestOptions.headers,
            'Authorization': 'Bearer ${_authService.accessToken}',
          },
        ),
      );
      handler.resolve(response);
    } catch (_) {
      await _authService.clearSession();
      handler.next(err);
    }
  }

  bool _canRefresh(RequestOptions options) {
    final path = options.path;
    return !path.contains('/auth/pin-login') &&
        !path.contains('/auth/login') &&
        !path.contains('/auth/refresh');
  }
}

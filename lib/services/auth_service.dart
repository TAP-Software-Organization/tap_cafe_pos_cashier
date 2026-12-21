import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/auth_user.dart';
import '../utils/api_logging_interceptor.dart';
import 'auth_interceptor.dart';
import 'api_rebase.dart';
import 'staff_client.dart';

class AuthService {
  AuthService._internal();

  /// A second way in, for tests that need to stand in for the real service.
  /// The app itself always goes through [instance]; a private constructor
  /// made the class impossible to subclass, and the session-restore rules
  /// below are worth a test.
  @visibleForTesting
  AuthService.forTesting();

  static final AuthService instance = AuthService._internal();

  static const _accessTokenKey = 'auth_access_token';
  static const _refreshTokenKey = 'auth_refresh_token';

  late final Dio _dio =
      Dio(
          BaseOptions(
            baseUrl: ApiConfig.baseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        )
        ..interceptors.add(buildApiLoggingInterceptor(tag: '[Auth]'))
        // The address can move while a development build is running.
        ..interceptors.add(rebaseOn(() => ApiConfig.baseUrl));

  Dio? _authenticatedDio;
  Future<void>? _refreshInFlight;

  String? _accessToken;
  String? _refreshToken;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  Dio get authenticatedDio {
    return _authenticatedDio ??= _createAuthenticatedDio();
  }

  Dio _createAuthenticatedDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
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

    dio.interceptors.add(AuthInterceptor(dio, this));
    dio.interceptors.add(buildApiLoggingInterceptor(tag: '[API]'));
    dio.interceptors.add(rebaseOn(() => ApiConfig.baseUrl));
    return dio;
  }

  Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    _accessToken = prefs.getString(_accessTokenKey);
    _refreshToken = prefs.getString(_refreshTokenKey);
  }

  Future<AuthUser> pinLogin({
    required String phone,
    required String pin,
  }) async {
    final response = await _dio.post(
      '/auth/pin-login',
      data: {'phone': phone, 'pin': pin},
    );

    final loginResponse = PinLoginResponse.fromJson(
      response.data as Map<String, dynamic>,
    );

    await _persistTokens(
      accessToken: loginResponse.accessToken,
      refreshToken: loginResponse.refreshToken,
    );

    return fetchCurrentUser();
  }

  Future<AuthUser> passwordLogin({
    required String phone,
    required String password,
  }) async {
    final response = await _dio.post(
      '/auth/login',
      data: {'phone': phone, 'password': password},
    );

    final loginResponse = PinLoginResponse.fromJson(
      response.data as Map<String, dynamic>,
    );

    await _persistTokens(
      accessToken: loginResponse.accessToken,
      refreshToken: loginResponse.refreshToken,
    );

    return fetchCurrentUser();
  }

  /// Rotates the refresh token for a new access + refresh pair.
  Future<void> refreshTokens() {
    return _refreshInFlight ??= _doRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
  }

  Future<void> _doRefresh() async {
    final refreshToken = _refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      throw StateError('No refresh token available');
    }

    final response = await _dio.post(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
    );

    final tokenPair = PinLoginResponse.fromJson(
      response.data as Map<String, dynamic>,
    );

    await _persistTokens(
      accessToken: tokenPair.accessToken,
      refreshToken: tokenPair.refreshToken,
    );
  }

  Future<AuthUser> fetchCurrentUser() async {
    final response = await authenticatedDio.get('/auth/me');
    return AuthUser.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    _authenticatedDio = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
  }

  Future<void> _persistTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessTokenKey, accessToken);
    await prefs.setString(_refreshTokenKey, refreshToken);
  }
}

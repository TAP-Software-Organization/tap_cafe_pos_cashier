import 'package:dio/dio.dart';
import '../utils/api_logging_interceptor.dart';

/// Handles authentication against the branch-scoped API
/// (`POST /api/auth/pin-login`).
///
/// This tablet uses a single shared account (phone + PIN) for the branch,
/// so credentials are hardcoded here rather than collected from a UI.
///
/// Not currently used by any request (the menu screen now reads from the
/// public, unauthenticated catalog endpoint) — kept ready for future
/// authenticated actions (e.g. placing orders, admin menu edits).
class AuthService {
  AuthService._internal();

  static final AuthService instance = AuthService._internal();

  // static const String baseUrl = 'http://localhost:3000/api';
  static const String baseUrl = 'http://192.168.1.248:3000/api';

  static const String _phone = '+99371130001';
  static const String _pin = '2222';

  late final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  )..interceptors.add(buildApiLoggingInterceptor(tag: '[Auth]'));

  String? _accessToken;
  String? _refreshToken;
  Future<String>? _loginInFlight;

  /// Cached refresh token from the last login, if any. Not used yet (we
  /// currently just re-run pin-login on 401), kept for a future proper
  /// refresh-token flow.
  String? get refreshToken => _refreshToken;

  /// Returns a cached access token, logging in first if there is none yet.
  Future<String> getAccessToken() async {
    final token = _accessToken;
    if (token != null) return token;
    return login();
  }

  /// Forces a fresh login (e.g. after the token expired / a 401), caching
  /// and returning the new access token. Concurrent callers share the same
  /// in-flight login instead of each firing their own request.
  Future<String> login() {
    return _loginInFlight ??= _doLogin().whenComplete(() {
      _loginInFlight = null;
    });
  }

  Future<String> _doLogin() async {
    final response = await _dio.post(
      '/auth/pin-login',
      data: {'phone': _phone, 'pin': _pin},
    );
    final data = response.data as Map<String, dynamic>;
    final accessToken = data['accessToken'] as String;
    _accessToken = accessToken;
    _refreshToken = data['refreshToken'] as String?;
    return accessToken;
  }

  /// Clears the cached token, forcing the next request to log in again.
  void clear() {
    _accessToken = null;
    _refreshToken = null;
  }
}

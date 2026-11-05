import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../models/setup_status.dart';
import '../utils/api_logging_interceptor.dart';
import 'api_rebase.dart';
import 'auth_service.dart';

/// Binding this box to a branch.
///
/// Its own Dio, not the authenticated one. An unprovisioned box has no users
/// to hold a token, and the shared interceptor would be wrong here anyway: it
/// answers a 401 by refreshing and sending the request again, and a 401 on
/// this route is usually a mistyped password, which the box counts.
///
/// A box already bound asks for a signed-in user with `settings.manage`, so
/// [provision] carries the session's token when there is one.
class SetupApiService {
  SetupApiService({Dio? dio, Future<String?> Function()? sessionToken})
    : _dio = dio ?? _plainDio(),
      _sessionToken = sessionToken ?? _freshSessionToken;

  final Dio _dio;
  final Future<String?> Function() _sessionToken;

  /// A token good for the next few minutes, or null with nobody signed in.
  ///
  /// Refreshed first because this request has no way to recover from an
  /// expired one: the box's 401 would reach the owner as a wrong password.
  static Future<String?> _freshSessionToken() async {
    final auth = AuthService.instance;
    if ((auth.refreshToken ?? '').isEmpty) return null;
    try {
      await auth.refreshTokens();
      return auth.accessToken;
    } catch (_) {
      return null;
    }
  }

  static Dio _plainDio() => Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      // Provisioning wipes the box and pulls a branch from zero, which is not
      // a ten-second job on a full menu.
      receiveTimeout: const Duration(minutes: 3),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  )
    ..interceptors.add(buildApiLoggingInterceptor(tag: '[Setup]'))
    ..interceptors.add(rebaseOn(() => ApiConfig.baseUrl));

  Future<SetupStatus> status() async {
    final response = await _dio.get<Map<String, dynamic>>('/setup/status');
    return SetupStatus.fromJson(response.data ?? const {});
  }

  /// Sign the owner in against the remote and bind this box to their branch.
  ///
  /// [branchId] is only given on the second pass, once the owner has picked
  /// from the branches the first answer came back with.
  Future<ProvisionResult> provision({
    required String username,
    required String password,
    String? branchId,
  }) async {
    final token = await _sessionToken();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/setup/provision',
        data: {
          'username': username,
          'password': password,
          if (branchId != null) 'branchId': branchId,
        },
        options: token == null
            ? null
            : Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return ProvisionResult.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      throw SetupFailure.from(error);
    }
  }
}

/// Why the box could not be bound, in a shape the screen can tell apart.
class SetupFailure implements Exception {
  const SetupFailure({
    required this.message,
    required this.wrongCredentials,
    this.needsManager = false,
  });

  final String message;

  /// The owner's username or password was refused — worth retyping, unlike a
  /// server that cannot be reached.
  final bool wrongCredentials;

  /// The box is bound and this person may not bind it again. Retyping will
  /// not help; somebody with `settings.manage` has to do it.
  final bool needsManager;

  factory SetupFailure.from(DioException error) {
    final data = error.response?.data;
    final message = data is Map && data['message'] != null
        ? '${data['message']}'
        : (error.message ?? '');
    return SetupFailure(
      message: message,
      wrongCredentials: error.response?.statusCode == 401,
      needsManager: error.response?.statusCode == 403,
    );
  }

  @override
  String toString() => message;
}

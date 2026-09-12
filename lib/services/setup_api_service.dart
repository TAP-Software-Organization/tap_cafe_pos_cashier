import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../models/setup_status.dart';
import '../utils/api_logging_interceptor.dart';
import 'api_rebase.dart';

/// Binding this box to a branch.
///
/// Its own Dio, deliberately unauthenticated: an unprovisioned box has no
/// users to hold a token, which is exactly the state this screen exists for.
class SetupApiService {
  SetupApiService({Dio? dio}) : _dio = dio ?? _plainDio();

  final Dio _dio;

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
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/setup/provision',
        data: {
          'username': username,
          'password': password,
          if (branchId != null) 'branchId': branchId,
        },
      );
      return ProvisionResult.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      throw SetupFailure.from(error);
    }
  }
}

/// Why the box could not be bound, in a shape the screen can tell apart.
class SetupFailure implements Exception {
  const SetupFailure({required this.message, required this.wrongCredentials});

  final String message;

  /// The owner's username or password was refused — worth retyping, unlike a
  /// server that cannot be reached.
  final bool wrongCredentials;

  factory SetupFailure.from(DioException error) {
    final data = error.response?.data;
    final message = data is Map && data['message'] != null
        ? '${data['message']}'
        : (error.message ?? '');
    return SetupFailure(
      message: message,
      wrongCredentials: error.response?.statusCode == 401,
    );
  }

  @override
  String toString() => message;
}

import 'package:dio/dio.dart';

import '../config/api_config.dart';

/// How the box is getting on with the server it syncs to.
///
/// The till had no way to say. A cafe whose link had been down since
/// lunchtime went on taking orders — which is the point of a box — but
/// nobody knew the website had stopped hearing about any of them.
class SyncStatus {
  const SyncStatus({
    required this.enabled,
    required this.online,
    required this.pending,
    this.lastOnlineAt,
    this.lastError,
  });

  /// False on a box that was never pointed at a server at all.
  final bool enabled;
  final bool online;

  /// Changes made here that the server has not been told about yet.
  final int pending;
  final DateTime? lastOnlineAt;
  final String? lastError;

  factory SyncStatus.fromJson(Map<String, dynamic> json) => SyncStatus(
    enabled: json['enabled'] as bool? ?? false,
    online: json['online'] as bool? ?? false,
    pending: (json['pendingOutbox'] as num?)?.toInt() ?? 0,
    lastOnlineAt: json['lastOnlineAt'] == null
        ? null
        : DateTime.tryParse('${json['lastOnlineAt']}'),
    lastError: json['lastError'] as String?,
  );
}

class SyncApiService {
  SyncApiService({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  /// Null when the box itself cannot be reached — which the console already
  /// says in its own way, and which is not the same as the link being down.
  Future<SyncStatus?> fetchStatus() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '${ApiConfig.baseUrl}/sync/status',
        options: Options(
          receiveTimeout: const Duration(seconds: 5),
          sendTimeout: const Duration(seconds: 5),
        ),
      );
      final data = response.data;
      return data == null ? null : SyncStatus.fromJson(data);
    } on DioException {
      return null;
    }
  }
}

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

class ApiConfig {
  /// Cafe LAN IP (physical tablet / desktop on the same Wi‑Fi).
  static const String lanBaseUrl = 'http://192.168.1.131:3000';

  /// Android emulator → host machine loopback.
  /// WebSocket to a LAN IP often times out on the emulator even when Dio/HTTP works.
  static const String androidEmulatorBaseUrl = 'http://10.0.2.2:3000';

  /// Override: `flutter run --dart-define=API_BASE_URL=http://192.168.1.131:3000`
  static const String _fromEnv = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_fromEnv.isNotEmpty) return _fromEnv;
    if (!kIsWeb && Platform.isAndroid) return androidEmulatorBaseUrl;
    return lanBaseUrl;
  }
}

import 'package:flutter/foundation.dart';

/// Which backend this build is meant to talk to.
enum AppEnvironment { dev, prod }

/// The environment, chosen at build time:
///
///   flutter run   --dart-define=APP_ENV=dev
///   flutter build --dart-define=APP_ENV=prod
///
/// Forgetting the flag gives the cautious answer either way: a release build
/// is production, a debug build is development. Only a development build lets
/// the server address be changed from inside the app.
class AppEnv {
  const AppEnv._();

  static const String _fromEnv = String.fromEnvironment('APP_ENV');

  static final AppEnvironment current = switch (_fromEnv.toLowerCase()) {
    'prod' || 'production' => AppEnvironment.prod,
    'dev' || 'development' => AppEnvironment.dev,
    _ => kReleaseMode ? AppEnvironment.prod : AppEnvironment.dev,
  };

  static bool get isDev => current == AppEnvironment.dev;
  static bool get isProd => current == AppEnvironment.prod;

  /// What the badge in the corner of a development build says.
  static String get label => isDev ? 'DEV' : 'PROD';
}

import 'package:flutter/foundation.dart';

/// Which backend this build is meant to talk to.
enum AppEnvironment { dev, prod }

/// The environment, chosen at build time:
///
///   flutter run   --dart-define=APP_ENV=dev
///   flutter build --dart-define=APP_ENV=prod
///
/// Forgetting the flag gives the cautious answer either way: a release build
/// is production, a debug build is development.
///
/// It decides what the build starts on and whether the DEV badge is in the
/// header. It no longer decides whether the address can be changed at all —
/// a cafe whose machine moved needs that in production most of all, and it
/// lives in System settings behind `settings.manage`.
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

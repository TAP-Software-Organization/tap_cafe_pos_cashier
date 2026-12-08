import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../dev/dev_server_panel.dart' show normalizeBaseUrl;
import 'app_env.dart';

/// Where the backend is, for every service in the console.
///
/// A build starts on the address it was made with and can be pointed
/// elsewhere: a developer does it from the DEV badge in the header, and a
/// cafe does it in System settings, where it takes `settings.manage`.
///
/// It used to be a development-only thing, on the reasoning that a till's
/// address is decided once when it is installed. That is true right up until
/// the box's machine changes IP, and then the whole floor is dead and the
/// only cure is a rebuild and a reinstall on every device — which is exactly
/// what happened, and cost an evening.
class ApiConfig {
  const ApiConfig._();

  /// What a development build starts on: the Android emulator's route to the
  /// machine it runs on. A console on a desktop or a physical tablet is
  /// pointed at the LAN address from the DEV badge.
  static const String _devDefault = 'http://10.0.2.2:3000';

  static const String _prefsKey = 'dev_api_base_url';

  /// The production backend, baked in when the build is made:
  ///
  ///   flutter build apk --dart-define=APP_ENV=prod \
  ///                     --dart-define=PROD_API_BASE_URL=http://10.0.0.5:3000
  ///
  /// The default below is a placeholder for the cafe's own machine — put the
  /// real one here, or pass it at build time. It is only where a build starts:
  /// a production build can be pointed elsewhere from inside the app, same as
  /// any other, in System settings under `settings.manage`. (It could not once,
  /// and this comment said so long after that stopped being true — the cafe
  /// whose router moved is the reason it changed.)
  static const String prodBaseUrl = String.fromEnvironment(
    'PROD_API_BASE_URL',
    defaultValue: 'http://192.168.1.245:3000',
  );

  /// Passed on the command line, in either environment:
  ///   flutter run --dart-define=API_BASE_URL=http://192.168.1.50:3000
  static const String _fromEnv = String.fromEnvironment('API_BASE_URL');

  /// Typed into the app and kept on the device. Null until someone changes
  /// it, in which case the build's own address stands.
  static String? _override;

  /// So the badge in the corner redraws when the address moves.
  static final ValueNotifier<String> changes = ValueNotifier<String>(
    _resolve(),
  );

  static String _resolve() {
    final saved = _override;
    if (saved != null && saved.isNotEmpty) return saved;
    if (_fromEnv.isNotEmpty) return _fromEnv;
    return AppEnv.isProd ? prodBaseUrl : _devDefault;
  }

  /// Where the address in use came from — the panel says this out loud so a
  /// forgotten override is not mistaken for a broken build.
  static String get source {
    final saved = _override;
    if (saved != null && saved.isNotEmpty) {
      return 'сохранён на устройстве';
    }
    if (_fromEnv.isNotEmpty) return 'ключ сборки --dart-define=API_BASE_URL';
    return AppEnv.isProd
        ? 'продакшен-адрес сборки'
        : 'адрес разработки по умолчанию';
  }

  /// Reads the saved address. Call before the first request — from `main()`.
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _override = prefs.getString(_prefsKey);
    changes.value = _resolve();
  }

  /// Points the app at [url], or back at the build's own address when null.
  ///
  /// Whoever calls this is responsible for what happens next: the session
  /// belongs to the machine that issued it, so a till that moves has to sign
  /// in again.
  static Future<void> setBaseUrl(String? url) async {
    final prefs = await SharedPreferences.getInstance();
    final clean = (url ?? '').trim();

    if (clean.isEmpty) {
      _override = null;
      await prefs.remove(_prefsKey);
    } else {
      _override = normalizeBaseUrl(clean);
      await prefs.setString(_prefsKey, _override!);
    }
    changes.value = _resolve();
  }

  /// For tests, which have no shared preferences to talk to.
  @visibleForTesting
  static void setOverrideForTest(String? url) {
    _override = url;
    changes.value = _resolve();
  }

  static String get baseUrl => _resolve();
}

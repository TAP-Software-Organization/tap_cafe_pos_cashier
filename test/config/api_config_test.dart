import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tap_console/config/app_env.dart';
import 'package:tap_console/config/api_config.dart';

/// Where the app looks for the backend, and in what order.
///
/// Tests run in debug, so [AppEnv.current] is development here. A production
/// build resolves the same way — a saved address wins there too, which is the
/// point of letting a cafe type one in at all; the environment only decides
/// what the build starts on.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ApiConfig.setOverrideForTest(null);
  });

  test('a development build starts on the address it was built with', () {
    expect(ApiConfig.baseUrl, isNotEmpty);
    expect(ApiConfig.source, contains(AppEnv.isProd ? 'сборки' : 'умолчанию'));
  });

  test('a saved address wins', () async {
    // What the DEV badge writes when the laptop lands on a new Wi-Fi.
    await ApiConfig.setBaseUrl('http://192.168.9.9:3000');

    expect(ApiConfig.baseUrl, startsWith('http://192.168.9.9:3000'));
    expect(ApiConfig.source, contains('сохранён'));
  });

  test('typed without a scheme, it still works', () async {
    // Nobody types "http://" on a phone.
    await ApiConfig.setBaseUrl('192.168.9.9:3000/');

    expect(ApiConfig.baseUrl, startsWith('http://192.168.9.9:3000'));
  });

  test('clearing it goes back to the build\'s own address', () async {
    await ApiConfig.setBaseUrl('http://192.168.9.9:3000');
    await ApiConfig.setBaseUrl(null);

    expect(ApiConfig.baseUrl, isNot(contains('192.168.9.9')));
    expect(ApiConfig.source, contains(AppEnv.isProd ? 'сборки' : 'умолчанию'));
  });

  test('the saved address survives a restart', () async {
    await ApiConfig.setBaseUrl('http://192.168.9.9:3000');
    // A fresh start reads it back off the device.
    ApiConfig.setOverrideForTest(null);
    await ApiConfig.load();

    expect(ApiConfig.baseUrl, startsWith('http://192.168.9.9:3000'));
  });

  test('the badge redraws when the address moves', () async {
    final seen = <String>[];
    void listener() => seen.add(ApiConfig.changes.value);
    ApiConfig.changes.addListener(listener);
    addTearDown(() => ApiConfig.changes.removeListener(listener));

    await ApiConfig.setBaseUrl('http://10.1.1.1:3000');

    expect(seen.single, 'http://10.1.1.1:3000');
  });
}

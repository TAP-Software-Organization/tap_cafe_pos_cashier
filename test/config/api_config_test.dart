import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:baytown_admin/config/app_env.dart';
import 'package:baytown_admin/config/api_config.dart';

/// Where the app looks for the backend, and in what order.
///
/// Tests run in debug, so [AppEnv.current] is development here — which is the
/// half that has behaviour worth checking. A production build is the same
/// resolution with the saved address left out.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ApiConfig.setOverrideForTest(null);
  });

  test('a development build starts on the address it was built with', () {
    expect(ApiConfig.baseUrl, isNotEmpty);
    expect(ApiConfig.source, contains('умолчанию'));
  });

  test('a saved address wins', () async {
    // What the DEV badge writes when the laptop lands on a new Wi-Fi.
    await ApiConfig.setDevBaseUrl('http://192.168.9.9:3000');

    expect(ApiConfig.baseUrl, startsWith('http://192.168.9.9:3000'));
    expect(ApiConfig.source, contains('сохранён'));
  });

  test('typed without a scheme, it still works', () async {
    // Nobody types "http://" on a phone.
    await ApiConfig.setDevBaseUrl('192.168.9.9:3000/');

    expect(ApiConfig.baseUrl, startsWith('http://192.168.9.9:3000'));
  });

  test('clearing it goes back to the build\'s own address', () async {
    await ApiConfig.setDevBaseUrl('http://192.168.9.9:3000');
    await ApiConfig.setDevBaseUrl(null);

    expect(ApiConfig.baseUrl, isNot(contains('192.168.9.9')));
    expect(ApiConfig.source, contains('умолчанию'));
  });

  test('the saved address survives a restart', () async {
    await ApiConfig.setDevBaseUrl('http://192.168.9.9:3000');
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

    await ApiConfig.setDevBaseUrl('http://10.1.1.1:3000');

    expect(seen.single, 'http://10.1.1.1:3000');
  });
}

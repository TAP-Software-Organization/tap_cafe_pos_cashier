import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/models/setup_status.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/setup_provider.dart';
import 'package:tap_console/screens/first_run_screen.dart';
import 'package:tap_console/screens/login_screen.dart';
import 'package:tap_console/services/setup_api_service.dart';

import 'pay_glass_support.dart';

// Экран входа на подставных данных — для теста и снимка.

/// Запоминает, с чем пытались войти, и отвечает «нет».
class RecordingAuth extends AuthProvider {
  String? phone;
  String? credential;
  LoginMethod? method;
  int attempts = 0;

  @override
  Future<bool> login({
    required String phone,
    required String credential,
    required LoginMethod method,
  }) async {
    attempts++;
    this.phone = phone;
    this.credential = credential;
    this.method = method;
    return false;
  }
}

class _SetupApi extends SetupApiService {
  _SetupApi(this._status);

  final SetupStatus _status;

  @override
  Future<SetupStatus> status() async => _status;
}

Future<RecordingAuth> pumpLogin(
  WidgetTester tester,
  Size size, {
  SetupStatus status = const SetupStatus(
    provisioned: true,
    branchName: 'Main Branch',
  ),
  bool softShadows = false,
}) async {
  await setGlassSize(tester, size, softShadows: softShadows);
  final auth = RecordingAuth();
  final setup = SetupProvider(api: _SetupApi(status));
  await setup.check();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<SetupProvider>.value(value: setup),
      ],
      child: glassApp(home: const LoginScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

/// Первый запуск (бокс ещё ничей) — для снимка и теста раскладки.
Future<void> pumpFirstRun(
  WidgetTester tester,
  Size size, {
  bool softShadows = false,
}) async {
  await setGlassSize(tester, size, softShadows: softShadows);
  final setup = SetupProvider(
    api: _SetupApi(const SetupStatus(provisioned: false, pendingOutbox: 12)),
  );
  await setup.check();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: RecordingAuth()),
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<SetupProvider>.value(value: setup),
      ],
      child: glassApp(home: const FirstRunScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

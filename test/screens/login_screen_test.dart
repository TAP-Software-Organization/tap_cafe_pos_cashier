import 'package:baytown_admin/l10n/app_localizations.dart';
import 'package:baytown_admin/providers/auth_provider.dart';
import 'package:baytown_admin/providers/language_provider.dart';
import 'package:baytown_admin/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Records what the screen tried to sign in with, and answers "no".
class _RecordingAuthProvider extends AuthProvider {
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

Future<void> _pump(WidgetTester tester, _RecordingAuthProvider auth) async {
  // The console is a 1280×800 landscape tablet app. At the test default of
  // 800×600 the keypad pushes the sign-in button out of the viewport and taps
  // land on nothing.
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  LanguageProvider.instance.setLanguage('ru');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
      ],
      child: const MaterialApp(
        locale: Locale('ru'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: LoginScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _typePin(WidgetTester tester, String digits) async {
  for (final digit in digits.split('')) {
    await tester.tap(find.widgetWithText(InkWell, digit).first);
    await tester.pump();
  }
}

void main() {
  testWidgets('the keypad sends the digits that were tapped', (tester) async {
    final auth = _RecordingAuthProvider();
    await _pump(tester, auth);

    await tester.enterText(find.byType(TextField).first, '12000002');
    await _typePin(tester, '1234');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(auth.attempts, 1);
    expect(auth.credential, '1234');
    expect(auth.method, LoginMethod.pin);
    expect(auth.phone, '+99312000002');
  });

  testWidgets('a PIN shorter than four digits never reaches the server', (
    tester,
  ) async {
    final auth = _RecordingAuthProvider();
    await _pump(tester, auth);

    await tester.enterText(find.byType(TextField).first, '12000002');
    await _typePin(tester, '12');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(auth.attempts, 0);
    expect(find.textContaining('от 4 до 6'), findsOneWidget);
  });

  testWidgets('a six-digit PIN is accepted, not truncated to four', (
    tester,
  ) async {
    // The mock draws exactly four dots; the server takes 4–6. Truncating here
    // would lock out anyone whose PIN is longer.
    final auth = _RecordingAuthProvider();
    await _pump(tester, auth);

    await tester.enterText(find.byType(TextField).first, '12000002');
    await _typePin(tester, '123456');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(auth.credential, '123456');
  });

  testWidgets('a seventh digit is ignored', (tester) async {
    final auth = _RecordingAuthProvider();
    await _pump(tester, auth);

    await tester.enterText(find.byType(TextField).first, '12000002');
    await _typePin(tester, '1234567');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(auth.credential, '123456');
  });

  testWidgets('a rejected PIN is cleared so the next attempt starts empty', (
    tester,
  ) async {
    final auth = _RecordingAuthProvider();
    await _pump(tester, auth);

    await tester.enterText(find.byType(TextField).first, '12000002');
    await _typePin(tester, '1234');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    // Second press finds an empty PIN and stops before calling login again.
    expect(auth.attempts, 1);
  });

  testWidgets('a malformed phone never reaches the server', (tester) async {
    final auth = _RecordingAuthProvider();
    await _pump(tester, auth);

    await tester.enterText(find.byType(TextField).first, '123');
    await _typePin(tester, '1234');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(auth.attempts, 0);
  });

  testWidgets('password sign-in stays reachable', (tester) async {
    final auth = _RecordingAuthProvider();
    await _pump(tester, auth);

    await tester.tap(find.text('Войти по паролю'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '12000002');
    await tester.enterText(find.byType(TextField).last, 'hunter2');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(auth.method, LoginMethod.password);
    expect(auth.credential, 'hunter2');
  });
}

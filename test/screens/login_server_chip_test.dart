import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/setup_provider.dart';
import 'package:tap_console/screens/login_screen.dart';
import 'package:tap_console/dev/dev_server_panel.dart';

/// The one screen where a wrong address actually bites: a till pointed at a
/// box that moved fails here, and the chip that moves it used to be compiled
/// out of the build the cafe runs. Reaching the one in the header meant
/// getting past this screen, which is the thing that could not be done.
Future<void> _pumpLogin(WidgetTester tester) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider<SetupProvider>(create: (_) => SetupProvider()),
      ],
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const LoginScreen(),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('the box this till is on can be changed from the login screen', (
    tester,
  ) async {
    await _pumpLogin(tester);

    expect(find.byType(DevServerChip), findsOneWidget);
  });
}

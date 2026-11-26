import 'package:tap_console/config/api_config.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/dashboard_tab.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/widgets/console_sidebar.dart';
import 'package:tap_console/widgets/server_address_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which box this till is on, and who may move it.
///
/// It used to be a developer's badge that a production build did not show at
/// all. Then the cafe's machine changed IP and every device on the floor went
/// dead with no way back except a rebuild and a reinstall on each one.
Future<void> _pump(
  WidgetTester tester, {
  required bool canManage,
  Future<void> Function()? onChanged,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(900, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ChangeNotifierProvider<LanguageProvider>.value(
      value: LanguageProvider.instance,
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ServerAddressPanel(
              canManage: canManage,
              onChanged: onChanged ?? () async {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    ApiConfig.setOverrideForTest(null);
  });

  testWidgets('says which box this till is on', (tester) async {
    ApiConfig.setOverrideForTest('http://192.168.2.110:3000');
    await _pump(tester, canManage: false);

    expect(find.text('http://192.168.2.110:3000'), findsOneWidget);
    // Where it came from, so a forgotten override is not mistaken for a
    // broken build.
    expect(find.textContaining('сохранён'), findsOneWidget);
  });

  testWidgets('only someone who manages settings can move it', (tester) async {
    await _pump(tester, canManage: false);
    expect(find.text('Изменить'), findsNothing);

    await _pump(tester, canManage: true);
    expect(find.text('Изменить'), findsOneWidget);
  });

  testWidgets('warns that the till will be signed out', (tester) async {
    // The session belongs to the machine that issued it. Saying so before the
    // button rather than after is the difference between a decision and a
    // surprise.
    await _pump(tester, canManage: true);

    await tester.tap(find.text('Изменить'));
    await tester.pumpAndSettle();

    expect(find.textContaining('выйдет из учётной записи'), findsOneWidget);
  });

  testWidgets('moves the till and hands back to the screen', (tester) async {
    var signedOut = false;
    await _pump(
      tester,
      canManage: true,
      onChanged: () async => signedOut = true,
    );

    await tester.tap(find.text('Изменить'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '192.168.2.55:3000');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    // Typed without a scheme, stored with one.
    expect(ApiConfig.baseUrl, 'http://192.168.2.55:3000');
    expect(signedOut, isTrue);
  });

  testWidgets('puts the build back where it was', (tester) async {
    ApiConfig.setOverrideForTest('http://192.168.9.9:3000');
    final was = ApiConfig.baseUrl;
    await _pump(tester, canManage: true);

    await tester.tap(find.text('Изменить'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Вернуть адрес сборки'));
    await tester.pumpAndSettle();

    expect(ApiConfig.baseUrl, isNot(was));
    expect(ApiConfig.source, isNot(contains('сохранён')));
  });

  testWidgets('the two tabs are told apart by name', (tester) async {
    // "Настройки" used to mean the menu and the halls, while the hardware sat
    // under "Принтеры" — so a cashier looking for the server address opened
    // the wrong one every time.
    LanguageProvider.instance.setLanguage('ru');
    await tester.pumpWidget(
      ChangeNotifierProvider<LanguageProvider>.value(
        value: LanguageProvider.instance,
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Column(
              children: [
                Text(ConsoleTabInfo.labelFor(context, DashboardTab.settings)),
                Text(ConsoleTabInfo.labelFor(context, DashboardTab.printers)),
                Text(
                  ConsoleTabInfo.subtitleFor(context, DashboardTab.printers),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Управление'), findsOneWidget);
    expect(find.text('Настройки системы'), findsOneWidget);
    // The subtitle stopped naming the printers and the address: both are
    // sections of this tab now, next to the cafe's own settings.
    expect(find.text('Настройки кафе и техника'), findsOneWidget);
    expect(find.text('Настройки'), findsNothing);
  });
}

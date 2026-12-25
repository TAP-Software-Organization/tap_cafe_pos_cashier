import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/receipt_printer.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/system_settings/till_printers_panel.dart';
import 'package:tap_console/services/receipt_printers_api_service.dart';
import 'package:tap_console/services/till_printer_choice.dart';

class _Api implements ReceiptPrintersApiService {
  _Api(this.list);
  final List<ReceiptPrinter>? list;

  @override
  Future<List<ReceiptPrinter>?> fetchAll() async => list;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<bool?> _pump(
  WidgetTester tester,
  List<ReceiptPrinter>? list, {
  bool canManage = false,
}) async {
  bool? known;
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final choice = TillPrinterChoice(fetch: () async => list);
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
        home: Scaffold(
          body: SingleChildScrollView(
            child: TillPrintersPanel(
              canManage: canManage,
              api: _Api(list),
              choice: choice,
              onSupportKnown: (v) => known = v,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return known;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('старый бокс — раздела нет', (tester) async {
    final known = await _pump(tester, null);
    expect(find.text('Принтеры касс'), findsNothing);
    expect(known, isFalse);
  });

  testWidgets('новый бокс — список и выбор этой кассы', (tester) async {
    final known = await _pump(tester, const [
      ReceiptPrinter(id: 'p1', name: 'Касса 2', printerIp: '10.0.0.2'),
      ReceiptPrinter(id: 'p2', name: 'Бар', isCourier: true),
    ]);
    expect(known, isTrue);
    expect(find.text('Принтеры касс'), findsOneWidget);
    expect(find.text('Принтер этой кассы'), findsWidgets);
    // Название стоит дважды: таблеткой выбора «принтер этой кассы» и
    // строкой списка.
    expect(find.text('Касса 2'), findsNWidgets(2));
    expect(find.text('Курьер'), findsOneWidget);
    // Без права на настройки править нельзя, но выбрать — можно.
    expect(find.text('Добавить принтер кассы'), findsNothing);
  });

  testWidgets('принтер этой кассы меняют в два шага: вопрос, после смены — '
      'снэкбар; «Отмена» ничего не меняет', (tester) async {
    await _pump(tester, const [
      ReceiptPrinter(id: 'p1', name: 'Касса 2', printerIp: '10.0.0.2'),
      ReceiptPrinter(id: 'p2', name: 'Бар'),
    ]);
    Future<String?> saved() async => (await SharedPreferences.getInstance())
        .getString(TillPrinterChoice.prefsKey);
    final pill = find.descendant(
      of: find.byKey(const ValueKey('this-till-printer')),
      matching: find.text('Бар'),
    );

    await tester.tap(pill);
    await tester.pumpAndSettle();
    expect(find.text('Печатать чеки этой кассы на «Бар»?'), findsOneWidget);
    expect(await saved(), isNull);

    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(await saved(), isNull);
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(pill);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Выбрать'));
    await tester.pumpAndSettle();
    expect(await saved(), 'p2');
    expect(find.text('Чеки этой кассы печатаются на «Бар»'), findsOneWidget);
  });

  // Своей кнопки у панели больше нет: добавляет плитка «Принтер кассы» в
  // правой колонке раздела (есть только с правом на настройки — это держит
  // system_settings_glass_test). Она зовёт `startCreating`.
  testWidgets('с правом на настройки можно добавить', (tester) async {
    await _pump(tester, const [], canManage: true);
    tester
        .state<TillPrintersPanelState>(find.byType(TillPrintersPanel))
        .startCreating();
    await tester.pumpAndSettle();
    expect(find.text('Добавить принтер кассы'), findsOneWidget);
    expect(find.text('Чек для курьеров'), findsOneWidget);
  });
}

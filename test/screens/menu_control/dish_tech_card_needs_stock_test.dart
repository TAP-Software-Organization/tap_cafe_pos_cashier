// Техкарта обязательна только там, где филиал ведёт склад.
//
// Правило сделали условным миграцией `stock_is_optional`: оба бэкенда
// спрашивают `branches.stock_enabled`, прежде чем требовать карту. Экран
// блюда об этом не знал и требовал её у всех подряд — а у филиала без склада
// каталог ингредиентов пуст, кнопка «Техкарта» серая, и новое блюдо нельзя
// было завести вообще никак: сохранение отказывало, а описать карту было не
// из чего.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/menu_control/menu_control_bloc.dart';
import 'package:tap_console/blocs/menu_control/menu_control_event.dart';
import 'package:tap_console/blocs/menu_control/menu_control_state.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/menu_control/dish_edit_screen.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';

/// Настройки филиала, какими их отдаёт бокс.
class _Settings extends SettingsApiService {
  _Settings({required this.stockEnabled});

  final bool stockEnabled;

  @override
  Future<BranchSettings> fetch() async => BranchSettings(
    serviceTaxPercent: 0,
    maxOrderDiscountPercent: 100,
    receiptPrinterPort: 9100,
    stockEnabled: stockEnabled,
  );
}

/// Бокс, который не отвечает: экран не должен запрещать того, чего не знает.
class _SettingsDown extends SettingsApiService {
  @override
  Future<BranchSettings> fetch() async => throw Exception('box is down');
}

/// Ловит событие вместо того, чтобы идти в сеть.
class _Menu extends MenuControlBloc {
  _Menu() {
    emit(const MenuControlState());
  }

  final List<MenuControlEvent> events = [];

  @override
  void add(MenuControlEvent event) => events.add(event);
}

final AppLocalizations _ru = lookupAppLocalizations(const Locale('ru'));

Future<_Menu> _open(
  WidgetTester tester, {
  required SettingsApiService settings,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1600, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final menu = _Menu();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        BlocProvider<MenuControlBloc>.value(value: menu),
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
        home: DishEditScreen(categoryId: 1, settings: settings),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return menu;
}

/// Поле ввода под такой подписью.
Finder _field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(DsField)),
  matching: find.byType(TextField),
);

Future<void> _nameAndSave(WidgetTester tester) async {
  await tester.enterText(_field(_ru.russianName), 'Шурпа');
  await tester.pump();
  await tester.tap(find.text(_ru.addDish));
  await tester.pump();
}

void main() {
  testWidgets('филиал без склада заводит блюдо без техкарты', (tester) async {
    final menu = await _open(
      tester,
      settings: _Settings(stockEnabled: false),
    );

    // Панели техкарты нет: писать её не из чего и незачем.
    expect(find.text(_ru.dishTechCard), findsNothing);

    await _nameAndSave(tester);

    expect(find.text(_ru.dishNeedsTechCard), findsNothing);
    expect(
      menu.events.whereType<MenuControlCreateProduct>(),
      isNotEmpty,
      reason: 'блюдо так и не ушло на сохранение',
    );
  });

  testWidgets('филиал со складом по-прежнему требует техкарту', (
    tester,
  ) async {
    final menu = await _open(tester, settings: _Settings(stockEnabled: true));

    expect(find.text(_ru.dishTechCard), findsWidgets);

    await _nameAndSave(tester);

    expect(find.text(_ru.dishNeedsTechCard), findsOneWidget);
    expect(
      menu.events.whereType<MenuControlCreateProduct>(),
      isEmpty,
      reason: 'блюдо без карты ушло на сохранение',
    );
  });

  testWidgets('бокс не ответил — экран не запрещает, решает бокс', (
    tester,
  ) async {
    final menu = await _open(tester, settings: _SettingsDown());

    await _nameAndSave(tester);

    expect(find.text(_ru.dishNeedsTechCard), findsNothing);
    expect(menu.events.whereType<MenuControlCreateProduct>(), isNotEmpty);
  });
}

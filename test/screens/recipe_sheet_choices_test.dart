import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/stock_catalog.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/stock/catalog_sheet.dart';
import 'package:tap_console/services/stock_api_service.dart';

/// Выбор ингредиента для техкарты показывает весь склад (Расул, 15 дек 2026).
///
/// Список резался восемью строками, и позицию из второй сотни нельзя было
/// положить в карту, не угадав её название в поиске.
class _FakeStock extends StockApiService {
  @override
  Future<CatalogRecipe> recipe(String ownerKind, String ownerId) async =>
      const CatalogRecipe(lines: [], cost: 0);
}

CatalogProduct _product(int i) => CatalogProduct(
  id: 'p-$i',
  nameEn: 'Item $i',
  nameRu: 'Позиция $i',
  baseUnit: 'G',
  isActive: true,
  isSemiFinished: false,
  avgCost: 1,
  onHand: 1000,
);

Future<void> _pump(WidgetTester tester, int howMany) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1600, 1200);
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
          body: RecipeSheet(
            api: _FakeStock(),
            ownerKind: 'DISH',
            ownerId: 'd-1',
            title: 'Плов',
            choices: [for (var i = 1; i <= howMany; i++) _product(i)],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Раскрыть выбор позиции — кнопка «Добавить ингредиент».
Future<void> _openPicker(WidgetTester tester) async {
  await tester.tap(find.text('Добавить ингредиент'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('в выборе ингредиента виден весь склад, а не первые восемь', (
    tester,
  ) async {
    await _pump(tester, 20);
    await _openPicker(tester);

    // Девятой строки и всего, что ниже, раньше не существовало вовсе:
    // список обрывался на восьмой. Теперь он крутится в своём окне.
    await tester.dragUntilVisible(
      find.text('Позиция 9'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    expect(find.text('Позиция 9'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Позиция 20'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    expect(find.text('Позиция 20'), findsOneWidget);
  });

  testWidgets('кнопка сохранения остаётся на месте при длинном списке', (
    tester,
  ) async {
    // Список стоит посреди формы: без своего окна полторы сотни строк увели
    // бы «Сохранить» за край панели.
    await _pump(tester, 150);
    await _openPicker(tester);

    expect(find.text('Сохранить'), findsOneWidget);
  });
}

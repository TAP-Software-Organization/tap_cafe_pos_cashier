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
  _FakeStock({this.lines = const []});

  final List<CatalogRecipeLine> lines;

  @override
  Future<CatalogRecipe> recipe(String ownerKind, String ownerId) async =>
      CatalogRecipe(
        lines: lines,
        cost: lines.fold(0, (sum, l) => sum + l.cost),
      );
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

Future<void> _pump(
  WidgetTester tester,
  int howMany, {
  List<CatalogRecipeLine> card = const [],
}) async {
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
            api: _FakeStock(lines: card),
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

  testWidgets('себестоимость карты видна в кассе и считается на лету', (
    tester,
  ) async {
    // «Где я могу увидеть себестоимость одного блюда?» (Расул, 16 дек 2026).
    // Бокс отдавал её и раньше, но касса не показывала.
    await _pump(
      tester,
      3,
      card: const [
        CatalogRecipeLine(
          productId: 'p-1',
          grossQty: 100,
          cost: 100,
          nameEn: 'Item 1',
        ),
      ],
    );

    // Позиция стоит 1 за грамм, в карте сто граммов.
    expect(find.textContaining('себестоимость: 100.00'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '250');
    await tester.pumpAndSettle();

    // Правишь граммовку — цена меняется, ждать сохранения незачем.
    expect(find.textContaining('себестоимость: 250.00'), findsOneWidget);
  });
}

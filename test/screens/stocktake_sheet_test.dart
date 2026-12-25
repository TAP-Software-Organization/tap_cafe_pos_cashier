import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/models/stock_catalog.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/stock/stocktake_sheet.dart';
import 'package:tap_console/services/stock_api_service.dart';
import 'package:tap_console/widgets/glass_form_screen.dart';

import '../support/sections_stock_forms.dart';

/// Walking round with a sheet (card #115).
///
/// The sheet shows what the books expect, and the counted number wins. A line
/// that disagrees cannot be posted without saying why — otherwise a count
/// just overwrites a number and the cafe learns nothing from having walked
/// round.
class _FakeStock extends StockApiService {
  _FakeStock({this.failWith, this.lines, this.categories, this.products});

  final String? failWith;

  /// Группы склада и позиции каталога — пересчёт тянет их, чтобы показать
  /// фильтр по группам. Пусто: кафе групп не завело.
  final List<CatalogCategory>? categories;
  final List<CatalogProduct>? products;

  /// Override the two-line sheet with a longer one.
  final List<CountLine>? lines;
  final List<Map<String, dynamic>> saved = [];
  final List<String> posted = [];
  String? startedPlace;

  StockCount _sheet() => StockCount(
    id: 'c-1',
    status: 'DRAFT',
    storagePlaceId: startedPlace,
    lines:
        lines ??
        const [
          CountLine(
            productId: 'p-rice',
            nameEn: 'Rice',
            nameRu: 'Рис',
            unit: 'G',
            expectedQty: 50000,
          ),
          CountLine(
            productId: 'p-oil',
            nameEn: 'Oil',
            nameRu: 'Масло',
            unit: 'ML',
            expectedQty: 3000,
          ),
        ],
  );

  @override
  Future<List<StockCountSummary>> counts({
    String? storagePlaceId,
    DateTime? from,
    DateTime? to,
    int? take,
    int? skip,
  }) async => const [];

  @override
  Future<List<CatalogCategory>> catalogCategories({
    bool includeInactive = false,
  }) async => categories ?? const [];

  @override
  Future<List<CatalogProduct>> catalogProducts({
    bool includeInactive = false,
  }) async => products ?? const [];

  @override
  Future<StockCount> startCount({String? storagePlaceId}) async {
    startedPlace = storagePlaceId;
    return _sheet();
  }

  @override
  Future<StockCount> saveCount(
    String id,
    List<Map<String, dynamic>> lines,
  ) async {
    if (failWith != null) throw Exception(failWith);
    saved.add({'id': id, 'lines': lines});
    return _sheet();
  }

  @override
  Future<StockCount> postCount(String id) async {
    if (failWith != null) throw Exception(failWith);
    posted.add(id);
    return _sheet();
  }
}

const _places = [
  StoragePlaceOption(
    id: 'pl-store',
    nameEn: 'Store',
    nameRu: 'Склад',
    isDefault: true,
  ),
  StoragePlaceOption(
    id: 'pl-kitchen',
    nameEn: 'Kitchen',
    nameRu: 'Кухня',
    isDefault: false,
  ),
];

Future<void> _pump(
  WidgetTester tester,
  _FakeStock api, {
  List<StoragePlaceOption> places = _places,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1600, 1400);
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
          body: StocktakeSheet(key: ValueKey(api), api: api, places: places),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// A branch with enough on its shelves that the sheet runs off the screen.
List<CountLine> _longSheet() => [
  for (var i = 0; i < 60; i++)
    CountLine(
      productId: 'p-$i',
      nameEn: 'Product $i',
      nameRu: 'Товар $i',
      unit: 'G',
      expectedQty: 100,
    ),
];

void main() {
  testWidgets(
    'keeps the count and its button on screen however long the sheet',
    (tester) async {
      // A stocktake lists everything the branch holds. If the button sat at
      // the end of that, posting it would mean walking back down the whole
      // catalogue — and the running count of lines that differ is what the
      // counter is watching while they go.
      await _pump(tester, _FakeStock(lines: _longSheet()));

      final screen =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;

      expect(
        tester.getRect(find.text('Провести')).bottom,
        lessThanOrEqualTo(screen),
      );
      expect(
        tester.getRect(find.text('Строк с расхождением')).bottom,
        lessThanOrEqualTo(screen),
      );
      // И пересчёт длиннее панели: дальние строки не построены вовсе —
      // список ленивый.
      expect(find.text('Товар 0'), findsOneWidget);
      expect(find.text('Товар 59'), findsNothing);
    },
  );

  testWidgets('shows every product with what the books say', (tester) async {
    await _pump(tester, _FakeStock());

    expect(find.text('Рис'), findsOneWidget);
    // A counter with no idea what to expect writes down what they hope.
    expect(find.text('50000 г'), findsOneWidget);
    expect(find.text('3000 мл'), findsOneWidget);
  });

  testWidgets('sends only the lines somebody counted', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api);

    await typeCount(tester, 'Рис', '50000');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Провести'));
    await tester.pumpAndSettle();

    // Oil was not counted; a product nobody looked at is not a difference.
    expect((api.saved.single['lines'] as List).length, 1);
    expect(api.posted, ['c-1']);
  });

  testWidgets('will not post a difference nobody explained', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api);

    await typeCount(tester, 'Рис', '48000');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Провести'));
    await tester.pumpAndSettle();

    expect(api.posted, isEmpty);
    // В строке таблицы и словами рядом с цифровой панелью.
    expect(find.textContaining('Укажите причину'), findsWidgets);
    expect(find.text('Укажите причину расхождения: Рис'), findsOneWidget);
  });

  testWidgets('asks for a reason only where the two disagree', (tester) async {
    await _pump(tester, _FakeStock());

    expect(find.text('Усушка'), findsNothing);

    await typeCount(tester, 'Рис', '48000');
    await tester.pumpAndSettle();

    // The reasons appear on the line that needs one, not on all of them.
    expect(find.text('Усушка'), findsOneWidget);
    expect(find.text('Ошибка проводки'), findsOneWidget);
  });

  testWidgets('carries the reason the counter picked', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api);

    await typeCount(tester, 'Рис', '48000');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Усушка'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Провести'));
    await tester.pumpAndSettle();

    final line = (api.saved.single['lines'] as List).single as Map;
    expect(line['countedQty'], 48000.0);
    expect(line['reason'], 'SHRINKAGE');
  });

  testWidgets('shows the difference as it is typed', (tester) async {
    await _pump(tester, _FakeStock());

    await typeCount(tester, 'Рис', '48000');
    await tester.pumpAndSettle();

    // The number the counter checks before pressing anything.
    expect(find.text('-2000'), findsOneWidget);
    expect(find.textContaining('Строк с расхождением'), findsOneWidget);
  });

  testWidgets('counts one place when the cafe has more than one', (
    tester,
  ) async {
    final api = _FakeStock();
    await _pump(tester, api);

    // Места — вкладками над списком групп.
    expect(find.text('Везде'), findsOneWidget);
    // Место, не вошедшее в ряд, лежит под «Ещё».
    if (find.text('Кухня').evaluate().isEmpty) {
      await tester.tap(find.text('Ещё'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Кухня').last);
    await tester.pumpAndSettle();

    // The bar at midnight, the store room on Monday.
    expect(api.startedPlace, 'pl-kitchen');
  });

  testWidgets('does not ask where when there is only one place', (
    tester,
  ) async {
    await _pump(tester, _FakeStock(), places: const []);

    expect(find.text('Везде'), findsNothing);
  });

  testWidgets('shows what the box said when it refuses', (tester) async {
    final api = _FakeStock(failWith: 'Every correction needs a reason');
    await _pump(tester, api);

    await typeCount(tester, 'Рис', '50000');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Провести'));
    await tester.pumpAndSettle();

    expect(find.textContaining('needs a reason'), findsOneWidget);
  });

  group('фильтр по группам', () {
    CatalogProduct product(String id, String? categoryId) => CatalogProduct(
      id: id,
      nameEn: id,
      baseUnit: 'G',
      isActive: true,
      isSemiFinished: false,
      avgCost: 1,
      onHand: 0,
      categoryId: categoryId,
    );

    _FakeStock withGroups() => _FakeStock(
      categories: const [
        CatalogCategory(
          id: 'c-grain',
          nameEn: 'Grain',
          nameRu: 'Крупы',
          sortOrder: 1,
          isActive: true,
        ),
      ],
      products: [product('p-rice', 'c-grain'), product('p-oil', null)],
    );

    testWidgets('группа оставляет свои позиции и прячет чужие', (tester) async {
      final api = withGroups();
      await _pump(tester, api);

      await tester.tap(find.text('Крупы'));
      await tester.pumpAndSettle();

      expect(find.text('Рис'), findsOneWidget);
      expect(find.text('Масло'), findsNothing);
    });

    testWidgets('«Остальные» показывает позиции без группы', (tester) async {
      final api = withGroups();
      await _pump(tester, api);

      await tester.tap(find.text('Остальные'));
      await tester.pumpAndSettle();

      expect(find.text('Масло'), findsOneWidget);
      expect(find.text('Рис'), findsNothing);
    });

    testWidgets('«Все» возвращает весь лист', (tester) async {
      final api = withGroups();
      await _pump(tester, api);

      await tester.tap(find.text('Крупы'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Все'));
      await tester.pumpAndSettle();

      expect(find.text('Рис'), findsOneWidget);
      expect(find.text('Масло'), findsOneWidget);
    });

    testWidgets('групп нет — ни одной кнопки фильтра, список плоский', (
      tester,
    ) async {
      // Кафе, которое склад на группы не делило: лишний ряд кнопок ему незачем.
      await _pump(tester, _FakeStock());

      expect(find.text('Остальные'), findsNothing);
      expect(find.text('Рис'), findsOneWidget);
      expect(find.text('Масло'), findsOneWidget);
    });
  });

  testWidgets('прошлые пересчёты открываются из шапки листа', (tester) async {
    // Спрашивают «когда последний раз считали бар», уже стоя над листом,
    // поэтому кнопка живёт здесь, а не на странице склада.
    await _pump(tester, _FakeStock());

    expect(find.text('Прошлые пересчёты'), findsOneWidget);

    await tester.tap(find.text('Прошлые пересчёты'));
    await tester.pumpAndSettle();

    // Открылась панель истории: у неё свой заголовок и свой пустой ответ.
    expect(find.text('Пока никто не считал'), findsOneWidget);
  });

  testWidgets('вписанное раньше возвращается в поля', (tester) async {
    // Считают ночью, полторы сотни позиций руками. Если касса закрылась,
    // бокс отдаёт незаконченный лист обратно — человек продолжает, а не
    // переписывает свою же работу (Расул, 16 дек 2026).
    await _pump(
      tester,
      _FakeStock(
        lines: const [
          CountLine(
            productId: 'p-rice',
            nameEn: 'Rice',
            nameRu: 'Рис',
            unit: 'G',
            expectedQty: 50000,
            countedQty: 49000,
            reason: 'SHRINKAGE',
          ),
          CountLine(
            productId: 'p-oil',
            nameEn: 'Oil',
            nameRu: 'Масло',
            unit: 'ML',
            expectedQty: 3000,
          ),
        ],
      ),
    );

    expect(find.text('49000'), findsOneWidget);
    // Причина тоже вернулась: она подписана в строке, и повторно её не
    // спросят.
    expect(find.text('Причина: усушка'), findsOneWidget);
    // Непосчитанное осталось пустым.
    expect(find.text('3000'), findsNothing);

    // В карточке строки — то же число в поле и выбранная причина.
    await tester.tap(find.text('Рис'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '49000'), findsOneWidget);
    expect(
      tester
          .widget<GlassChoicePill>(
            find.widgetWithText(GlassChoicePill, 'Усушка'),
          )
          .selected,
      isTrue,
    );
  });
}

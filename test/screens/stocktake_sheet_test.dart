import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/stock/stocktake_sheet.dart';
import 'package:tap_console/services/stock_api_service.dart';

/// Walking round with a sheet (card #115).
///
/// The sheet shows what the books expect, and the counted number wins. A line
/// that disagrees cannot be posted without saying why — otherwise a count
/// just overwrites a number and the cafe learns nothing from having walked
/// round.
class _FakeStock extends StockApiService {
  _FakeStock({this.failWith});

  final String? failWith;
  final List<Map<String, dynamic>> saved = [];
  final List<String> posted = [];
  String? startedPlace;

  StockCount _sheet() => StockCount(
    id: 'c-1',
    status: 'DRAFT',
    storagePlaceId: startedPlace,
    lines: const [
      CountLine(productId: 'p-rice', nameEn: 'Rice', nameRu: 'Рис', unit: 'G', expectedQty: 50000),
      CountLine(productId: 'p-oil', nameEn: 'Oil', nameRu: 'Масло', unit: 'ML', expectedQty: 3000),
    ],
  );

  @override
  Future<StockCount> startCount({String? storagePlaceId}) async {
    startedPlace = storagePlaceId;
    return _sheet();
  }

  @override
  Future<StockCount> saveCount(String id, List<Map<String, dynamic>> lines) async {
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
  StoragePlaceOption(id: 'pl-store', nameEn: 'Store', nameRu: 'Склад', isDefault: true),
  StoragePlaceOption(id: 'pl-kitchen', nameEn: 'Kitchen', nameRu: 'Кухня', isDefault: false),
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
        home: Scaffold(body: StocktakeSheet(key: ValueKey(api), api: api, places: places)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The "found" box of one product's row.
Finder _foundOf(String product) => find.descendant(
  of: find.ancestor(of: find.text(product), matching: find.byType(Row)).first,
  matching: find.byType(TextField),
);

void main() {
  testWidgets('shows every product with what the books say', (tester) async {
    await _pump(tester, _FakeStock());

    expect(find.text('Рис'), findsOneWidget);
    // A counter with no idea what to expect writes down what they hope.
    expect(find.textContaining('По учёту: 50000 г'), findsOneWidget);
    expect(find.textContaining('По учёту: 3000 мл'), findsOneWidget);
  });

  testWidgets('sends only the lines somebody counted', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api);

    await tester.enterText(_foundOf('Рис'), '50000');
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

    await tester.enterText(_foundOf('Рис'), '48000');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Провести'));
    await tester.pumpAndSettle();

    expect(api.posted, isEmpty);
    expect(find.textContaining('Укажите причину'), findsOneWidget);
  });

  testWidgets('asks for a reason only where the two disagree', (tester) async {
    await _pump(tester, _FakeStock());

    expect(find.text('Усушка'), findsNothing);

    await tester.enterText(_foundOf('Рис'), '48000');
    await tester.pumpAndSettle();

    // The reasons appear on the line that needs one, not on all of them.
    expect(find.text('Усушка'), findsOneWidget);
    expect(find.text('Ошибка проводки'), findsOneWidget);
  });

  testWidgets('carries the reason the counter picked', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api);

    await tester.enterText(_foundOf('Рис'), '48000');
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

    await tester.enterText(_foundOf('Рис'), '48000');
    await tester.pumpAndSettle();

    // The number the counter checks before pressing anything.
    expect(find.text('-2000'), findsOneWidget);
    expect(find.textContaining('Строк с расхождением'), findsOneWidget);
  });

  testWidgets('counts one place when the cafe has more than one', (tester) async {
    final api = _FakeStock();
    await _pump(tester, api);

    await tester.tap(find.text('Кухня'));
    await tester.pumpAndSettle();

    // The bar at midnight, the store room on Monday.
    expect(api.startedPlace, 'pl-kitchen');
  });

  testWidgets('does not ask where when there is only one place', (tester) async {
    await _pump(tester, _FakeStock(), places: const []);

    expect(find.text('Везде'), findsNothing);
  });

  testWidgets('shows what the box said when it refuses', (tester) async {
    final api = _FakeStock(failWith: 'Every correction needs a reason');
    await _pump(tester, api);

    await tester.enterText(_foundOf('Рис'), '50000');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Провести'));
    await tester.pumpAndSettle();

    expect(find.textContaining('needs a reason'), findsOneWidget);
  });
}

@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/models/stock_catalog.dart';
import 'package:tap_console/screens/stock/receiving_sheet.dart';
import 'package:tap_console/screens/stock/stocktake_sheet.dart';
import 'package:tap_console/services/stock_api_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';

import '../support/preview_fonts.dart';
import '../support/sections_preview.dart';

/// Формы склада во весь экран в облике «Стекло»: приход (макет
/// `GlassReceiving.png`) и пересчёт (`GlassStocktake.png`). Лист в карточке,
/// действия — плитками справа, возврат — слева вверху и внизу справа.
///
/// Снимки — чтобы посмотреть глазами; раскладку в трёх окнах проверяют
/// обычные тесты ниже (они идут и без `--tags preview`? нет: файл помечен
/// preview целиком, поэтому раскладка продублирована в
/// test/screens/stock_forms_layout_test.dart).
///
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens

const _names = [
  ('Говядина вырезка', 14300.0, 0.1),
  ('Баранина корейка', 6200.0, 0.15),
  ('Куриное филе', 18000.0, 0.034),
  ('Куриные крылья', 0.0, 0.028),
  ('Фарш говяжий', 9000.0, 0.06),
  ('Индейка бедро', 5500.0, 0.07),
  ('Язык говяжий', 3000.0, 0.14),
  ('Утка тушка', 4000.0, 0.09),
];

class FormsStock extends StockApiService {
  @override
  Future<ReceivingOptions> receivingOptions() async => ReceivingOptions(
    products: [
      for (final (i, (name, onHand, price)) in _names.indexed)
        StockProductOption(
          id: 'p$i',
          nameEn: name,
          nameRu: name,
          baseUnit: 'G',
          onHand: onHand,
          lastPricePerBase: price,
          units: const [
            PurchaseUnit(
              id: 'kg',
              code: 'кг',
              factorToBase: 1000,
              isDefault: true,
            ),
          ],
        ),
    ],
    suppliers: const [
      SupplierOption(id: 's1', name: 'Мясной двор'),
      SupplierOption(id: 's2', name: 'Овощная база'),
      SupplierOption(id: 's3', name: 'Бакалея'),
      SupplierOption(id: 's4', name: 'Напитки-опт'),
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
  }) async => const [
    CatalogCategory(
      id: 'c-meat',
      nameEn: 'Meat',
      nameRu: 'Мясные изделия',
      sortOrder: 0,
      isActive: true,
    ),
    CatalogCategory(
      id: 'c-bird',
      nameEn: 'Poultry',
      nameRu: 'Птица',
      sortOrder: 1,
      isActive: true,
    ),
  ];

  @override
  Future<List<CatalogProduct>> catalogProducts({
    bool includeInactive = false,
  }) async => [
    for (final (i, (name, onHand, _)) in _names.indexed)
      CatalogProduct(
        id: 'p$i',
        nameEn: name,
        nameRu: name,
        baseUnit: 'G',
        categoryId: i.isEven ? 'c-meat' : 'c-bird',
        isActive: true,
        isSemiFinished: false,
        avgCost: 100,
        onHand: onHand,
      ),
  ];

  @override
  Future<StockCount> startCount({String? storagePlaceId}) async => StockCount(
    id: 'c1',
    status: 'DRAFT',
    storagePlaceId: storagePlaceId,
    lines: [
      for (final (i, (name, onHand, _)) in _names.indexed)
        CountLine(
          productId: 'p$i',
          nameEn: name,
          nameRu: name,
          unit: 'G',
          expectedQty: onHand,
        ),
    ],
  );
}

const formPlaces = [
  StoragePlaceOption(
    id: 'pl1',
    nameEn: 'Kitchen',
    nameRu: 'Кухня',
    isDefault: true,
  ),
  StoragePlaceOption(id: 'pl2', nameEn: 'Bar', nameRu: 'Бар', isDefault: false),
];

/// Накладная с тремя набранными строками и выбранным поставщиком.
Future<void> fillReceiving(WidgetTester tester) async {
  await tester.tap(find.text('Мясной двор'));
  final fields = find.byType(TextField);
  // 0 — номер накладной, 1 — поиск, дальше по два поля на строку.
  await tester.enterText(fields.at(0), '418');
  await tester.enterText(fields.at(2), '8');
  await tester.enterText(fields.at(3), '100');
  await tester.enterText(fields.at(4), '12');
  await tester.pumpAndSettle();
}

/// Пересчёт с одной строкой, которая сошлась, и одной — с недостачей.
Future<void> fillStocktake(WidgetTester tester) async {
  final fields = find.byType(TextField);
  // 0 — поиск, дальше по полю на строку.
  await tester.enterText(fields.at(1), '14300');
  await tester.enterText(fields.at(2), '5900');
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final (size, tag) in const [
    (sectionWide, '1366'),
    (sectionNarrow, '1024'),
  ]) {
    testWidgets('приход, $tag', (tester) async {
      await pumpBare(
        tester,
        size: size,
        home: ReceivingSheet(api: FormsStock()),
        soft: true,
      );
      await fillReceiving(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(GlassSectionAction), findsNWidgets(4));
      expect(find.byType(GlassBackButton), findsOneWidget);
      await snapSection('glass_receiving_$tag.png');
    });

    testWidgets('пересчёт, $tag', (tester) async {
      await pumpBare(
        tester,
        size: size,
        home: StocktakeSheet(api: FormsStock(), places: formPlaces),
        soft: true,
      );
      await fillStocktake(tester);
      expect(tester.takeException(), isNull);
      await snapSection('glass_stocktake_$tag.png');
    });
  }
}

@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/dashboard_tab.dart';
import 'package:tap_console/models/producible.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/models/stock_catalog.dart';
import 'package:tap_console/screens/stock/production_tab_screen.dart';
import 'package:tap_console/services/stock_api_service.dart';

import '../support/preview_fonts.dart';
import '../support/sections_preview.dart';

/// Склад на кассе в облике «Стекло» (макет `GlassStock.png`): половины
/// склада и поиск над карточкой, список в карточке, действия — плитками в
/// правой колонке. Картинка, потому что это вещь, на которую смотрят;
/// поведение держит test/screens/production_screen_test.dart.
///
///   Посмотреть:  flutter test --tags preview --run-skipped
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens
class _Shelf extends StockApiService {
  @override
  Future<List<Producible>> producibles() async => const [];

  @override
  Future<List<StockBalance>> balances() async => const [
    StockBalance(
      id: 'p1',
      nameEn: 'Beef',
      nameRu: 'Говядина',
      unit: 'G',
      onHand: 14300,
      value: 1430,
      low: false,
    ),
    StockBalance(
      id: 'p2',
      nameEn: 'Lamb',
      nameRu: 'Баранина',
      unit: 'G',
      onHand: 6200,
      value: 930,
      low: true,
      minQty: 8000,
    ),
    StockBalance(
      id: 'p3',
      nameEn: 'Whisky',
      nameRu: 'Джек Дэниелс 0,7',
      unit: 'PCS',
      onHand: 4,
      value: 1200,
      low: false,
    ),
    StockBalance(
      id: 'p4',
      nameEn: 'Salt',
      nameRu: 'Соль',
      unit: 'G',
      onHand: 2400,
      value: 12,
      low: false,
    ),
  ];

  @override
  Future<ReceivingOptions> receivingOptions() async => const ReceivingOptions(
    products: [],
    suppliers: [],
    places: [
      StoragePlaceOption(
        id: 'pl1',
        nameEn: 'Kitchen',
        nameRu: 'Кухня',
        isDefault: true,
      ),
      StoragePlaceOption(
        id: 'pl2',
        nameEn: 'Bar',
        nameRu: 'Бар',
        isDefault: false,
      ),
    ],
  );

  @override
  Future<List<CatalogProduct>> catalogProducts({
    bool includeInactive = false,
  }) async => const [
    CatalogProduct(
      id: 'p1',
      nameEn: 'Beef',
      nameRu: 'Говядина',
      baseUnit: 'G',
      categoryId: 'c-meat',
      storagePlaceId: 'pl1',
      isActive: true,
      isSemiFinished: false,
      avgCost: 100,
      onHand: 14300,
    ),
    CatalogProduct(
      id: 'p2',
      nameEn: 'Lamb',
      nameRu: 'Баранина',
      baseUnit: 'G',
      categoryId: 'c-meat',
      storagePlaceId: 'pl1',
      isActive: true,
      isSemiFinished: false,
      avgCost: 150,
      onHand: 6200,
    ),
    CatalogProduct(
      id: 'p3',
      nameEn: 'Whisky',
      nameRu: 'Джек Дэниелс 0,7',
      baseUnit: 'PCS',
      categoryId: 'c-whisky',
      storagePlaceId: 'pl2',
      isActive: true,
      isSemiFinished: false,
      avgCost: 300,
      onHand: 4,
    ),
    CatalogProduct(
      id: 'p4',
      nameEn: 'Salt',
      nameRu: 'Соль',
      baseUnit: 'G',
      isActive: true,
      isSemiFinished: false,
      avgCost: 1,
      onHand: 2400,
    ),
  ];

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
      id: 'c-whisky',
      nameEn: 'Whisky',
      nameRu: 'Виски',
      sortOrder: 1,
      isActive: true,
    ),
  ];
}

Future<void> _draw(WidgetTester tester, {required Size size}) async {
  await pumpSection(
    tester,
    size: size,
    tab: DashboardTab.stock,
    body: ProductionTabScreen(api: _Shelf()),
    soft: true,
  );
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final (size, tag) in const [
    (sectionWide, '1366'),
    (sectionNarrow, '1024'),
  ]) {
    testWidgets('остатки по местам и группам, $tag', (tester) async {
      await _draw(tester, size: size);
      await snapSection('glass_stock_$tag.png');
    });

    testWidgets('справочник, та же колонка действий, $tag', (tester) async {
      await _draw(tester, size: size);
      await tester.tap(find.text('Справочник'));
      await tester.pumpAndSettle();
      await snapSection('glass_stock_catalog_$tag.png');
    });
  }
}

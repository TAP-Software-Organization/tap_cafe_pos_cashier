@Tags(['preview'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/producible.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/models/stock_catalog.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/stock/production_tab_screen.dart';
import 'package:tap_console/services/stock_api_service.dart';
import 'package:tap_console/utils/colors.dart';

/// Склад на кассе: группы над строками, «новый ингредиент» справым краем,
/// всё, что что-то делает, — полосой под списком. Картинка, потому что это
/// вещь, на которую смотрят; поведение держит
/// test/screens/production_screen_test.dart.
///
///   Посмотреть:  flutter test --tags preview --run-skipped
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens
Future<void> _loadFonts() async {
  final loader = FontLoader('InterDisplay');
  for (final path in const [
    'assets/fonts/inter/InterDisplay-Regular.ttf',
    'assets/fonts/inter/InterDisplay-Medium.ttf',
    'assets/fonts/inter/InterDisplay-SemiBold.ttf',
    'assets/fonts/inter/InterDisplay-Bold.ttf',
  ]) {
    loader.addFont(
      File(path).readAsBytes().then((b) => ByteData.view(b.buffer)),
    );
  }
  await loader.load();

  for (
    var dir = File(Platform.resolvedExecutable).parent;
    dir.path != dir.parent.path;
    dir = dir.parent
  ) {
    final icons = File('${dir.path}/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final glyphs = FontLoader('MaterialIcons');
      glyphs.addFont(icons.readAsBytes().then((b) => ByteData.view(b.buffer)));
      await glyphs.load();
      break;
    }
  }
}

class _Keeper extends AuthProvider {
  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000001',
    username: 'admin',
    roleId: 'r1',
    roleName: 'BRANCH_ADMIN',
    branchId: 'b1',
    mustChangePin: false,
    permissions: const [
      AppPermissions.stockView,
      AppPermissions.stockMove,
      AppPermissions.stockManage,
    ],
  );
}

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
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Keeper()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ru'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          backgroundColor: AppColors.backgroundDefault,
          body: ProductionTabScreen(api: _Shelf()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(_loadFonts);

  // Ширина, которую склад получает на кассе 1280.
  testWidgets('остатки по группам, кнопки под списком', (tester) async {
    await _draw(tester, size: const Size(1180, 860));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('stock_tab.png'),
    );
  });

  testWidgets('справочник, та же полоса кнопок', (tester) async {
    await _draw(tester, size: const Size(1180, 860));
    await tester.tap(find.text('Справочник'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('stock_tab_catalog.png'),
    );
  });
}

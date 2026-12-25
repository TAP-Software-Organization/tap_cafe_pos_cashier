import 'package:flutter/material.dart';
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
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';

/// The screen where the cook says what they made (card #130).
///
/// The number that matters is the one the cook types: the recipe's planned
/// yield is an offer, and a pot that came out short has to be able to say so.
/// Whoever is looking at the tab. The three stock permissions are three
/// different jobs (card #134), and which of them a person holds decides
/// whether the buttons are there at all.
class _StockUser extends AuthProvider {
  _StockUser(this.permissions);

  _StockUser.keeper()
    : permissions = const [
        AppPermissions.stockView,
        AppPermissions.stockMove,
        AppPermissions.stockManage,
      ];

  final List<String> permissions;

  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000001',
    username: 'admin',
    roleId: 'r1',
    roleName: 'BRANCH_ADMIN',
    branchId: 'b1',
    mustChangePin: false,
    permissions: permissions,
  );
}

class _FakeStock extends StockApiService {
  _FakeStock(
    this.items, {
    this.held = const [],
    this.catalog = const [],
    this.categories = const [],
    this.suppliers = const [],
    this.places = const [],
    this.homes = const [],
  });

  final List<Producible> items;
  final List<StockBalance> held;
  final List<CatalogProduct> catalog;
  final List<CatalogCategory> categories;

  /// Старый бокс этой ручки не знает и отвечает 404; справочник обязан
  /// читаться, как читался до групп.
  bool categoriesFail = false;
  final List<CatalogSupplier> suppliers;
  final List<CatalogPlace> places;

  /// Места, которые приёмка предлагает как дома позиций.
  final List<StoragePlaceOption> homes;
  final List<Map<String, Object?>> posted = [];

  /// Что ушло в PATCH карточки: по нему проверяется, что «не прислали» и
  /// «прислали null» — разные вещи.
  final List<Map<String, dynamic>> patched = [];

  /// Группы, которые сохранили: (id, тело запроса).
  final List<(String?, Map<String, dynamic>)> savedCategories = [];
  String? failWith;

  @override
  Future<List<Producible>> producibles() async => items;

  // The screen asks for all three at once; a fake that answers one leaves it
  // in its error state and the test measures nothing.
  @override
  Future<List<StockBalance>> balances() async => held;

  @override
  Future<ReceivingOptions> receivingOptions() async =>
      ReceivingOptions(products: const [], suppliers: const [], places: homes);

  @override
  Future<List<CatalogProduct>> catalogProducts({
    bool includeInactive = false,
  }) async => catalog;

  @override
  Future<CatalogProduct> updateProduct(
    String id,
    Map<String, dynamic> body,
  ) async {
    patched.add(body);
    return catalog.firstWhere((p) => p.id == id);
  }

  @override
  Future<List<CatalogCategory>> catalogCategories({
    bool includeInactive = false,
  }) async {
    if (categoriesFail) throw Exception('404 Not Found');
    return categories;
  }

  @override
  Future<CatalogCategory> saveCategory(
    String? id,
    Map<String, dynamic> body,
  ) async {
    savedCategories.add((id, body));
    return categories.firstWhere(
      (c) => c.id == id,
      orElse: () => CatalogCategory(
        id: 'c-new',
        nameEn: '${body['nameEn']}',
        sortOrder: 0,
        isActive: true,
      ),
    );
  }

  @override
  Future<List<CatalogSupplier>> catalogSuppliers() async => suppliers;

  @override
  Future<List<CatalogPlace>> catalogPlaces() async => places;

  @override
  Future<void> produce({
    required String productId,
    required int batches,
    required double outputQty,
    String? note,
  }) async {
    if (failWith != null) throw Exception(failWith);
    posted.add({
      'productId': productId,
      'batches': batches,
      'outputQty': outputQty,
    });
  }
}

Producible _broth({double onHand = 0, double? plannedYield = 10000}) =>
    Producible(
      id: 'p-broth',
      nameEn: 'Broth',
      nameRu: 'Бульон',
      unit: 'ML',
      onHand: onHand,
      plannedYield: plannedYield,
      recipe: const [
        RecipeLine(
          productId: 'p-bones',
          nameEn: 'Bones',
          nameRu: 'Кости',
          unit: 'G',
          grossQty: 3000,
        ),
      ],
    );

Future<void> _pump(
  WidgetTester tester,
  _FakeStock api, {
  AuthProvider? as,
  bool openBatches = true,
  Size size = const Size(1280, 900),
}) async {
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
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => as ?? _StockUser.keeper(),
        ),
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
        // A key per fake: pumping the same widget type again keeps the old
        // State, and the screen loads its list in initState — without this the
        // second pump quietly shows the first fake's data.
        home: Scaffold(
          body: ProductionTabScreen(key: ValueKey(api), api: api),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // The tab opens on what is held; most of these tests are about what can be
  // made, so they start by switching across.
  if (openBatches) {
    await tester.tap(find.text('Заготовки').first);
    await tester.pumpAndSettle();
  }
}

/// Группы в списке слева, сверху вниз.
List<String> _groups(WidgetTester tester) => [
  for (final row in tester.widgetList<GlassMasterRow>(
    find.byType(GlassMasterRow),
  ))
    row.label,
];

List<String?> _counts(WidgetTester tester) => [
  for (final row in tester.widgetList<GlassMasterRow>(
    find.byType(GlassMasterRow),
  ))
    row.count,
];

GlassMasterRow _groupRow(WidgetTester tester, String label) =>
    tester.widget<GlassMasterRow>(find.widgetWithText(GlassMasterRow, label));

/// Вкладка места над списком групп; не вошедшая лежит под «Ещё».
Future<void> _pickPlace(WidgetTester tester, String name) async {
  final tabs = find.byType(GlassTabs<String?>);
  final tab = find.descendant(of: tabs, matching: find.text(name));
  if (tab.evaluate().isEmpty) {
    await tester.tap(find.descendant(of: tabs, matching: find.text('Ещё')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).last);
  } else {
    await tester.tap(tab);
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lists what the kitchen can make, with what is on hand', (
    tester,
  ) async {
    await _pump(tester, _FakeStock([_broth(onHand: 4000)]));

    expect(find.text('Бульон'), findsOneWidget);
    expect(find.textContaining('4000'), findsOneWidget);
  });

  testWidgets('follows the language the cafe switched to, without reloading', (
    tester,
  ) async {
    // The list is loaded once. Resolving the name at fetch time left the old
    // language on screen until something else happened to reload it — which
    // is exactly what a cafe switching to Russian saw.
    final api = _FakeStock([_broth()]);
    await _pump(tester, api);
    expect(find.text('Бульон'), findsOneWidget);

    LanguageProvider.instance.setLanguage('en');
    await tester.pumpAndSettle();

    expect(find.text('Broth'), findsOneWidget);
    expect(find.text('Бульон'), findsNothing);
    // One fetch, two languages.
    LanguageProvider.instance.setLanguage('ru');
  });

  testWidgets('red means sold more than was made, not simply none left', (
    tester,
  ) async {
    Color? colourOf(WidgetTester t) =>
        t.widget<Text>(find.textContaining('На остатке')).style?.color;

    await _pump(tester, _FakeStock([_broth(onHand: 0)]));
    final atZero = colourOf(tester);

    await _pump(tester, _FakeStock([_broth(onHand: -600)]));
    final belowZero = colourOf(tester);

    // Nothing on the shelf is ordinary — a batch not boiled yet reads zero.
    // Colouring that like a fault teaches the cook to ignore the colour,
    // and then the real case, a batch sold but never recorded, goes unseen.
    expect(atZero, isNot(belowZero));
  });

  testWidgets('says plainly when there is nothing to make', (tester) async {
    await _pump(tester, _FakeStock([]));

    // Not an error: nobody has written a recipe for a semi-finished good yet,
    // and the message says where that is done.
    expect(find.text('Готовить пока нечего'), findsOneWidget);
    expect(find.textContaining('техкарту в админке'), findsOneWidget);
  });

  testWidgets('offers the planned yield and what the batch will take', (
    tester,
  ) async {
    await _pump(tester, _FakeStock([_broth()]));
    await tester.tap(find.text('Бульон'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '10000'), findsOneWidget);
    expect(find.text('Кости'), findsOneWidget);
    expect(find.text('3000 г'), findsOneWidget);
  });

  testWidgets('two batches double both numbers', (tester) async {
    await _pump(tester, _FakeStock([_broth()]));
    await tester.tap(find.text('Бульон'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '20000'), findsOneWidget);
    expect(find.text('6000 г'), findsOneWidget);
  });

  testWidgets('what the cook typed survives a change of batches', (
    tester,
  ) async {
    await _pump(tester, _FakeStock([_broth()]));
    await tester.tap(find.text('Бульон'));
    await tester.pumpAndSettle();

    // Weighed the pot: 9.4 litres, not the 10 the recipe promises.
    // Сверху теперь ещё поиск склада — поле партии последнее.
    await tester.enterText(find.byType(TextField).last, '9400');
    await tester.pumpAndSettle();
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();

    // The ingredients follow the batches, but the number the cook weighed is
    // theirs — overwriting it under their hands would be the one thing this
    // screen must never do.
    expect(find.widgetWithText(TextField, '9400'), findsOneWidget);
    expect(find.text('6000 г'), findsOneWidget);
  });

  testWidgets('sends the batch the way the cook left it', (tester) async {
    final api = _FakeStock([_broth()]);
    await _pump(tester, api);
    await tester.tap(find.text('Бульон'));
    await tester.pumpAndSettle();
    // Сверху теперь ещё поиск склада — поле партии последнее.
    await tester.enterText(find.byType(TextField).last, '9400');
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();

    expect(api.posted, [
      {'productId': 'p-broth', 'batches': 1, 'outputQty': 9400.0},
    ]);
  });

  testWidgets('refuses to send a batch with no number in it', (tester) async {
    final api = _FakeStock([_broth(plannedYield: null)]);
    await _pump(tester, api);
    await tester.tap(find.text('Бульон'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();

    expect(api.posted, isEmpty);
    expect(find.text('Укажите, сколько получилось'), findsOneWidget);
  });

  testWidgets('shows what the box said when it refuses', (tester) async {
    final api = _FakeStock([_broth()])
      ..failWith =
          'A batch has to yield something — write the ingredients off instead';
    await _pump(tester, api);
    await tester.tap(find.text('Бульон'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();

    expect(find.textContaining('write the ingredients off'), findsOneWidget);
  });

  group('a product in the minus', () {
    /// `_pump` leaves the screen on «Заготовки»; what is held is the other tab.
    Future<void> openBalances(WidgetTester tester) async {
      await tester.tap(find.text('Остатки').first);
      await tester.pumpAndSettle();
    }

    StockBalance held(String nameRu, double onHand) => StockBalance(
      id: nameRu,
      nameEn: nameRu,
      nameRu: nameRu,
      unit: 'G',
      onHand: onHand,
      value: 0,
      low: false,
    );

    testWidgets('says how many, and what it usually means', (tester) async {
      await _pump(
        tester,
        _FakeStock(const [], held: [held('Кости', -600), held('Рис', 5000)]),
      );
      await openBalances(tester);

      // A minus is almost always a batch the cook made without recording it,
      // and the cafe otherwise just wonders where a dish went.
      expect(find.textContaining('не оформили приготовление'), findsOneWidget);
      expect(find.textContaining('1 продукт'), findsOneWidget);
    });

    testWidgets('narrows the list to them when tapped, and back again', (
      tester,
    ) async {
      await _pump(
        tester,
        _FakeStock(const [], held: [held('Кости', -600), held('Рис', 5000)]),
      );
      await openBalances(tester);
      expect(find.text('Рис'), findsOneWidget);

      await tester.tap(find.textContaining('не оформили приготовление'));
      await tester.pumpAndSettle();

      expect(find.text('Кости'), findsOneWidget);
      expect(find.text('Рис'), findsNothing);

      await tester.tap(find.textContaining('не оформили приготовление'));
      await tester.pumpAndSettle();

      expect(find.text('Рис'), findsOneWidget);
    });

    testWidgets('stays quiet when nothing is below zero', (tester) async {
      await _pump(tester, _FakeStock(const [], held: [held('Рис', 5000)]));
      await openBalances(tester);

      expect(find.textContaining('не оформили приготовление'), findsNothing);
    });
  });

  // ----- who may do what (card #134) -----

  CatalogProduct _rice({bool active = true, bool batch = false}) =>
      CatalogProduct(
        id: 'p-rice',
        nameEn: 'Rice',
        nameRu: 'Рис',
        baseUnit: 'G',
        isActive: active,
        isSemiFinished: batch,
        avgCost: 0.02,
        onHand: 4000,
      );

  testWidgets('stock.view looks at the shelf and is offered no buttons', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeStock([_broth()], catalog: [_rice()]),
      as: _StockUser(const [AppPermissions.stockView]),
      openBatches: false,
    );

    // The three segments are there — a cashier may look at all of it.
    expect(find.text('Остатки'), findsWidgets);
    expect(find.text('Справочник'), findsOneWidget);
    // The four that write a movement are not.
    expect(find.text('Приход'), findsNothing);
    expect(find.text('Списание'), findsNothing);
    expect(find.text('Инвентаризация'), findsNothing);
    expect(find.text('Новый ингредиент'), findsNothing);
  });

  testWidgets('stock.move carries goods but names nothing', (tester) async {
    await _pump(
      tester,
      _FakeStock([_broth()], catalog: [_rice()]),
      as: _StockUser(const [
        AppPermissions.stockView,
        AppPermissions.stockMove,
      ]),
      openBatches: false,
    );

    expect(find.text('Приход'), findsOneWidget);
    expect(find.text('Списание'), findsOneWidget);

    await tester.tap(find.text('Справочник').first);
    await tester.pumpAndSettle();
    // The catalogue is readable; opening a row and adding one are not.
    expect(find.text('Рис'), findsOneWidget);
    expect(find.text('Новый ингредиент'), findsNothing);
    expect(find.text('Техкарта'), findsNothing);
  });

  testWidgets('stock.manage names ingredients and writes their tech cards', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeStock([_broth()], catalog: [_rice()]),
      openBatches: false,
    );

    await tester.tap(find.text('Справочник').first);
    await tester.pumpAndSettle();

    expect(find.text('Новый ингредиент'), findsOneWidget);
    expect(find.text('Техкарта'), findsOneWidget);

    await tester.tap(find.text('Новый ингредиент'));
    await tester.pumpAndSettle();
    // The sheet asks for a name in each language and what it is counted in.
    expect(find.textContaining('СЧИТАЕТСЯ В'), findsOneWidget);
    expect(find.text('г'), findsOneWidget);
    expect(find.text('мл'), findsOneWidget);
    expect(find.text('шт'), findsOneWidget);
  });

  testWidgets(
    'a batch says so in the list, and a retired one hides until asked',
    (tester) async {
      await _pump(
        tester,
        _FakeStock(
          [_broth()],
          catalog: [_rice(batch: true), _rice(active: false)],
        ),
        openBatches: false,
      );
      await tester.tap(find.text('Справочник').first);
      await tester.pumpAndSettle();

      expect(find.text('Заготовка'), findsOneWidget);
      // One row, not two: the retired one waits behind its own line.
      expect(find.text('Рис'), findsOneWidget);
      expect(find.text('Показать архив'), findsOneWidget);

      await tester.tap(find.text('Показать архив'));
      await tester.pumpAndSettle();
      expect(find.text('Рис'), findsNWidgets(2));
    },
  );

  group('раскладка склада', () {
    // Облик «Стекло» (макет GlassStock): половины склада и поиск — строкой
    // над карточкой, список — в карточке, всё, что что-то делает, — плитками
    // в правой колонке.
    testWidgets('«новый ингредиент» стоит правее половин склада, в шапке '
        'карточки над списком', (tester) async {
      await _pump(tester, _FakeStock(const [], catalog: [_rice()]));
      await tester.tap(find.text('Справочник').first);
      await tester.pumpAndSettle();

      final segment = tester.getTopLeft(find.text('Остатки'));
      final button = tester.getTopLeft(find.text('Новый ингредиент'));
      final row = tester.getTopLeft(find.text('Рис'));
      expect(button.dx, greaterThan(segment.dx));
      // Под вкладками и над первой строкой списка.
      expect(button.dy, greaterThan(segment.dy));
      expect(button.dy, lessThan(row.dy));
    });

    testWidgets('действия — плитками в правой колонке, сверху вниз', (
      tester,
    ) async {
      await _pump(tester, _FakeStock(const [], catalog: [_rice()]));
      await tester.tap(find.text('Справочник').first);
      await tester.pumpAndSettle();

      final list = tester.getRect(find.byType(GlassCard));
      var last = -1.0;
      for (final label in const [
        'Приход',
        'Списание',
        'Инвентаризация',
        'Группы',
        'Поставщики',
        'Места хранения',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
        final tile = tester.getRect(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(GlassSectionAction),
          ),
        );
        expect(tile.left, greaterThan(list.right), reason: label);
        expect(tile.top, greaterThan(last), reason: label);
        // Плитка под палец.
        expect(tile.height, greaterThanOrEqualTo(80), reason: label);
        last = tile.top;
      }
    });

    testWidgets('красное на экране одно — «Приход»', (tester) async {
      await _pump(tester, _FakeStock(const [], catalog: [_rice()]));

      final primary = tester
          .widgetList<GlassSectionAction>(find.byType(GlassSectionAction))
          .where((t) => t.tone == GlassTileTone.primary)
          .toList();
      expect(primary, hasLength(1));
      expect(primary.single.label, 'Приход');
      expect(find.byType(GlassPrimaryButton), findsNothing);
    });

    // Колонка действий одна и та же на всех трёх половинах: плитка, которая
    // прыгает при переключении, хуже плитки на своём месте.
    testWidgets('колонка не меняется от половины склада', (tester) async {
      await _pump(tester, _FakeStock(const [], catalog: [_rice()]));

      final before = tester.getTopLeft(find.text('Места хранения'));
      expect(find.text('Места хранения'), findsOneWidget);
      await tester.tap(find.text('Справочник').first);
      await tester.pumpAndSettle();
      expect(find.text('Места хранения'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Места хранения')), before);
    });

    for (final size in const [
      Size(1366, 768),
      Size(1138, 710),
      Size(1024, 768),
    ]) {
      testWidgets('без переполнений на всех трёх половинах: '
          '${size.width.toInt()}×${size.height.toInt()}', (tester) async {
        await _pump(
          tester,
          _FakeStock(
            [_broth()],
            held: [
              const StockBalance(
                id: 'p-rice',
                nameEn: 'Rice',
                nameRu: 'Рис',
                unit: 'G',
                onHand: -5,
                value: 12,
                low: true,
              ),
            ],
            catalog: [_rice(batch: true), _rice(active: false)],
            // Два места хранения — значит, есть и плитка «Перемещение»:
            // самый высокий случай колонки, семь плиток.
            homes: const [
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
          ),
          openBatches: false,
          size: size,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Перемещение'), findsOneWidget);
        expect(find.byType(GlassSectionAction), findsNWidgets(7));
        for (final view in const ['Заготовки', 'Справочник', 'Остатки']) {
          await tester.tap(find.text(view));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: view);
        }
        // Экран не листается целиком: колонка действий входит по высоте.
        final column = tester.state<ScrollableState>(
          find.descendant(
            of: find.byType(GlassActionColumn),
            matching: find.byType(Scrollable),
          ),
        );
        expect(column.position.maxScrollExtent, 0);
      });
    }
  });

  testWidgets('справочник ведёт и поставщиков, и места хранения', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeStock(
        [_broth()],
        catalog: [_rice()],
        suppliers: const [
          CatalogSupplier(
            id: 's1',
            name: 'Ak Ýol',
            phone: '+99365000001',
            isActive: true,
          ),
        ],
        places: const [
          CatalogPlace(
            id: 'pl1',
            nameEn: 'Store room',
            nameRu: 'Склад',
            isDefault: true,
            isActive: true,
          ),
        ],
      ),
      openBatches: false,
    );
    await tester.tap(find.text('Справочник').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Поставщики'));
    await tester.pumpAndSettle();
    expect(find.text('Ak Ýol'), findsOneWidget);
    // Tapping the row opens the same panel as a form, not a second screen.
    await tester.tap(find.text('Ak Ýol'));
    await tester.pumpAndSettle();
    expect(find.text('Ещё возит'), findsOneWidget);
    // The panel says whose row is open, not «New supplier».
    expect(find.text('Новый поставщик'), findsNothing);
    expect(
      find.text('Ak Ýol'),
      findsAtLeastNWidgets(2),
      reason: 'подзаголовок и поле',
    );
  });

  // ----- the groups the catalogue is read in -----

  group('группы справочника', () {
    CatalogCategory group_(
      String id,
      String name,
      int order, {
      bool active = true,
    }) => CatalogCategory(
      id: id,
      nameEn: name,
      nameRu: name,
      sortOrder: order,
      isActive: active,
    );

    CatalogProduct beer({String? categoryId = 'c-beer'}) => CatalogProduct(
      id: 'p-beer',
      nameEn: 'Beer',
      nameRu: 'Пиво 0,5',
      baseUnit: 'PCS',
      categoryId: categoryId,
      isActive: true,
      isSemiFinished: false,
      avgCost: 10,
      onHand: 12,
    );

    Future<void> openCatalog(WidgetTester tester, _FakeStock api) async {
      await _pump(tester, api, openBatches: false);
      await tester.tap(find.text('Справочник').first);
      await tester.pumpAndSettle();
    }

    testWidgets('каждая группа стоит над своими строками', (tester) async {
      await openCatalog(
        tester,
        _FakeStock(
          const [],
          catalog: [_rice(), beer()],
          categories: [
            group_('c-beer', 'Пиво', 0),
            group_('c-veg', 'Овощи', 1),
          ],
        ),
      );

      // Группы — списком слева, над ними «Все». Непривязанное ждёт в «Остальных» — это место,
      // а не строка справочника; пустая группа строки не получает.
      expect(_groups(tester), ['Все', 'Пиво', 'Остальные']);
      expect(_counts(tester), ['2', '1', '1']);
      // Первой — «Все», выбрана сама: справа весь справочник под
      // заголовками групп.
      expect(_groupRow(tester, 'Все').selected, isTrue);
      expect(find.text('Пиво 0,5'), findsOneWidget);
      expect(find.text('Рис'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('shelf_heading_c-beer')),
        findsOneWidget,
      );
      // Заголовок сворачивает свою группу.
      await tester.tap(find.byKey(const ValueKey('shelf_heading_c-beer')));
      await tester.pumpAndSettle();
      expect(find.text('Пиво 0,5'), findsNothing);
      expect(find.text('Рис'), findsOneWidget);

      // Справа — строки выбранной группы.
      await tester.tap(find.widgetWithText(GlassMasterRow, 'Пиво'));
      await tester.pumpAndSettle();
      expect(_groupRow(tester, 'Пиво').selected, isTrue);
      expect(find.text('Пиво 0,5'), findsOneWidget);
      expect(find.text('Рис'), findsNothing);

      await tester.tap(find.widgetWithText(GlassMasterRow, 'Остальные'));
      await tester.pumpAndSettle();
      expect(_groupRow(tester, 'Остальные').selected, isTrue);
      expect(find.text('Рис'), findsOneWidget);
      expect(find.text('Пиво 0,5'), findsNothing);
    });

    /// Остатки — вторая половина того же экрана, и делиться она обязана так
    /// же: кафе читает полку по ярлыку. Группу строка остатка не приносит,
    /// её берут из карточки с тем же id.
    group('на остатках', () {
      StockBalance held_(String id, String nameRu) => StockBalance(
        id: id,
        nameEn: nameRu,
        nameRu: nameRu,
        unit: 'PCS',
        onHand: 12,
        value: 0,
        low: false,
      );

      Future<void> openBalances(WidgetTester tester, _FakeStock api) async {
        await _pump(tester, api, openBatches: false);
        await tester.tap(find.text('Остатки').first);
        await tester.pumpAndSettle();
      }

      testWidgets('позиция стоит под своей группой', (tester) async {
        await openBalances(
          tester,
          _FakeStock(
            const [],
            held: [held_('p-beer', 'Пиво 0,5'), held_('p-rice', 'Рис')],
            catalog: [beer(), _rice()],
            categories: [group_('c-beer', 'Пиво', 0)],
          ),
        );

        // «Рис» группы не имеет и ждёт в «Остальных». Первой строкой —
        // «Все»: она выбрана сама, и справа весь склад под заголовками
        // своих групп.
        expect(_groups(tester), ['Все', 'Пиво', 'Остальные']);
        expect(_groupRow(tester, 'Все').selected, isTrue);
        expect(find.text('Пиво 0,5'), findsOneWidget);
        expect(find.text('Рис'), findsOneWidget);
        final heading = tester.getTopLeft(
          find.byKey(const ValueKey('shelf_heading_c-beer')),
        );
        final rest = tester.getTopLeft(
          find.byKey(const ValueKey('shelf_heading_')),
        );
        expect(
          heading.dy,
          lessThan(tester.getTopLeft(find.text('Пиво 0,5')).dy),
        );
        expect(rest.dy, lessThan(tester.getTopLeft(find.text('Рис')).dy));
        expect(tester.getTopLeft(find.text('Пиво 0,5')).dy, lessThan(rest.dy));

        await tester.tap(find.widgetWithText(GlassMasterRow, 'Остальные'));
        await tester.pumpAndSettle();
        expect(find.text('Рис'), findsOneWidget);
        expect(find.text('Пиво 0,5'), findsNothing);
      });

      testWidgets('без групп остатки выглядят, как выглядели', (tester) async {
        await openBalances(
          tester,
          _FakeStock(
            const [],
            held: [held_('p-rice', 'Рис')],
            catalog: [_rice()],
          ),
        );

        // Делить не на что: списка групп слева нет, карточка одна.
        expect(find.byType(GlassMasterRow), findsNothing);
        expect(find.text('Остальные'), findsNothing);
        expect(find.text('Рис'), findsOneWidget);
      });

      // Бокс на прошлом релизе этой ручки не знает: остатки обязаны остаться
      // читаемыми, без заголовков и без ошибки.
      testWidgets('бокс без групп — остатки всё равно читаются', (
        tester,
      ) async {
        final api = _FakeStock(
          const [],
          held: [held_('p-beer', 'Пиво 0,5')],
          catalog: [beer()],
          categories: [group_('c-beer', 'Пиво', 0)],
        )..categoriesFail = true;
        await openBalances(tester, api);

        expect(find.byType(GlassMasterRow), findsNothing);
        expect(find.text('Остальные'), findsNothing);
        expect(find.text('Пиво 0,5'), findsOneWidget);
      });

      // Строка «ниже нуля» — это кнопка, а не позиция склада: она обязана
      // остаться первой, над всеми строками.
      testWidgets('предупреждение о минусе стоит выше групп', (tester) async {
        await openBalances(
          tester,
          _FakeStock(
            const [],
            held: [
              StockBalance(
                id: 'p-beer',
                nameEn: 'Beer',
                nameRu: 'Пиво 0,5',
                unit: 'PCS',
                onHand: -3,
                value: 0,
                low: false,
              ),
            ],
            catalog: [beer()],
            categories: [group_('c-beer', 'Пиво', 0)],
          ),
        );

        final warning = tester.getTopLeft(
          find.textContaining('не оформили приготовление'),
        );
        final heading = tester.getTopLeft(find.text('Пиво 0,5'));
        expect(warning.dy, lessThan(heading.dy));
      });
    });

    /// Общий список «Все»: сортировка, отбор и итог считаются по всему
    /// складу, как было до списка групп слева; при выбранной группе — по ней.
    group('остатки: «Все», сортировка, отбор и итог', () {
      StockBalance b(
        String id,
        String name,
        double onHand,
        double value, {
        bool low = false,
      }) => StockBalance(
        id: id,
        nameEn: name,
        nameRu: name,
        unit: 'PCS',
        onHand: onHand,
        value: value,
        low: low,
      );
      CatalogProduct c(String id, String name, String? group) => CatalogProduct(
        id: id,
        nameEn: name,
        nameRu: name,
        baseUnit: 'PCS',
        categoryId: group,
        isActive: true,
        isSemiFinished: false,
        avgCost: 1,
        onHand: 1,
      );

      // Три группы; в каждой есть и кончившееся, и то, что лежит.
      _FakeStock shelf() => _FakeStock(
        const [],
        held: [
          b('p1', 'Пиво светлое', 12, 300),
          b('p2', 'Пиво тёмное', 0, 0),
          b('p3', 'Морковь', 40, 50, low: true),
          b('p4', 'Лук', 0, 0),
          b('p5', 'Говядина', 3, 900),
          b('p6', 'Баранина', 0, 0),
        ],
        catalog: [
          c('p1', 'Пиво светлое', 'c-beer'),
          c('p2', 'Пиво тёмное', 'c-beer'),
          c('p3', 'Морковь', 'c-veg'),
          c('p4', 'Лук', 'c-veg'),
          c('p5', 'Говядина', 'c-meat'),
          c('p6', 'Баранина', 'c-meat'),
        ],
        categories: [
          group_('c-beer', 'Пиво', 0),
          group_('c-veg', 'Овощи', 1),
          group_('c-meat', 'Мясо', 2),
        ],
      );

      Future<void> open(WidgetTester tester) async {
        await _pump(tester, shelf(), openBatches: false);
        await tester.tap(find.text('Остатки').first);
        await tester.pumpAndSettle();
      }

      /// Названия позиций справа, сверху вниз.
      List<String> rows(WidgetTester tester) {
        const names = [
          'Пиво светлое',
          'Пиво тёмное',
          'Морковь',
          'Лук',
          'Говядина',
          'Баранина',
        ];
        final found = [
          for (final n in names)
            if (find.text(n).evaluate().isNotEmpty)
              (n, tester.getTopLeft(find.text(n)).dy),
        ]..sort((a, b) => a.$2.compareTo(b.$2));
        return [for (final f in found) f.$1];
      }

      /// Вкладка отбора над списком — не пометка с тем же словом в строке.
      /// Не вошедшая в ряд лежит под «Ещё».
      Future<void> pickFilter(WidgetTester tester, String label) async {
        final tabs = find.byWidgetPredicate(
          (w) => '${w.runtimeType}'.startsWith('GlassTabs<_BalanceFilter'),
        );
        final tab = find.descendant(of: tabs, matching: find.text(label));
        if (tab.evaluate().isEmpty) {
          await tester.tap(
            find.descendant(of: tabs, matching: find.text('Ещё')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(label).last);
        } else {
          await tester.tap(tab);
        }
        await tester.pumpAndSettle();
      }

      Future<void> sortBy(WidgetTester tester, String label) async {
        await tester.tap(find.byTooltip('По названию').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      testWidgets('«Все» стоит первой и выбрана сама; итог — по всему складу', (
        tester,
      ) async {
        await open(tester);

        expect(_groups(tester), ['Все', 'Пиво', 'Овощи', 'Мясо']);
        expect(_groupRow(tester, 'Все').selected, isTrue);
        expect(_groupRow(tester, 'Все').count, '6');
        expect(rows(tester).length, 6);
        // 300 + 50 + 900 по всем трём группам.
        expect(find.textContaining('6 поз.'), findsOneWidget);
        expect(find.textContaining('1250.00'), findsOneWidget);
      });

      testWidgets('при выбранной группе итог и строки — по группе', (
        tester,
      ) async {
        await open(tester);
        await tester.tap(find.widgetWithText(GlassMasterRow, 'Мясо'));
        await tester.pumpAndSettle();

        expect(rows(tester), ['Говядина', 'Баранина']);
        expect(find.textContaining('2 поз.'), findsOneWidget);
        expect(find.textContaining('900.00'), findsWidgets);
        expect(find.textContaining('1250.00'), findsNothing);

        // И обратно ко всему складу.
        await tester.tap(find.byKey(const ValueKey('shelf_all')));
        await tester.pumpAndSettle();
        expect(rows(tester).length, 6);
      });

      testWidgets(
        '«Нет в наличии» при «Все» показывает нулевые из всех групп',
        (tester) async {
          await open(tester);
          await pickFilter(tester, 'Нет в наличии');
          await tester.pumpAndSettle();

          expect(rows(tester).toSet(), {'Пиво тёмное', 'Лук', 'Баранина'});
          // Отбор отвечает строками, без заголовков групп.
          expect(
            find.byKey(const ValueKey('shelf_heading_c-beer')),
            findsNothing,
          );
          expect(find.textContaining('3 поз.'), findsOneWidget);
        },
      );

      testWidgets('«Заканчивается» при «Все» — по всему складу', (
        tester,
      ) async {
        await open(tester);
        await pickFilter(tester, 'Заканчивается');
        await tester.pumpAndSettle();

        expect(rows(tester), ['Морковь']);
      });

      testWidgets('сортировка «дороже всего» идёт по всему складу', (
        tester,
      ) async {
        await open(tester);
        await sortBy(tester, 'Дороже всего');

        // Не по группам: мясо, пиво, овощи вперемешку по сумме.
        expect(rows(tester).take(3).toList(), [
          'Говядина',
          'Пиво светлое',
          'Морковь',
        ]);
        expect(
          find.byKey(const ValueKey('shelf_heading_c-beer')),
          findsNothing,
        );
      });

      testWidgets('сортировка «меньше всего» идёт по всему складу', (
        tester,
      ) async {
        await open(tester);
        await sortBy(tester, 'Меньше всего');

        final order = rows(tester);
        expect(order.take(3).toSet(), {'Пиво тёмное', 'Лук', 'Баранина'});
        expect(order.skip(3).toList(), ['Говядина', 'Пиво светлое', 'Морковь']);
      });

      testWidgets('в «Все» группу можно свернуть и развернуть', (tester) async {
        await open(tester);
        final heading = find.byKey(const ValueKey('shelf_heading_c-veg'));
        expect(heading, findsOneWidget);
        expect(find.text('Морковь'), findsOneWidget);

        await tester.tap(heading);
        await tester.pumpAndSettle();
        // Свёрнутая группа отдаёт только заголовок; остальные на месте.
        expect(find.text('Морковь'), findsNothing);
        expect(find.text('Лук'), findsNothing);
        expect(find.text('Говядина'), findsOneWidget);
        expect(heading, findsOneWidget);
        // Итог от сворачивания не меняется: это вид, а не отбор.
        expect(find.textContaining('6 поз.'), findsOneWidget);

        await tester.tap(heading);
        await tester.pumpAndSettle();
        expect(find.text('Морковь'), findsOneWidget);
      });
    });

    group('места хранения', () {
      const kitchen = StoragePlaceOption(
        id: 'pl1',
        nameEn: 'Kitchen',
        nameRu: 'Кухня',
        isDefault: true,
      );
      const bar = StoragePlaceOption(
        id: 'pl2',
        nameEn: 'Bar',
        nameRu: 'Бар',
        isDefault: false,
      );

      CatalogProduct at(String place) => CatalogProduct(
        id: 'p-beer',
        nameEn: 'Beer',
        nameRu: 'Пиво 0,5',
        baseUnit: 'PCS',
        categoryId: 'c-beer',
        storagePlaceId: place,
        isActive: true,
        isSemiFinished: false,
        avgCost: 10,
        onHand: 12,
      );

      testWidgets('место — внешняя ось, группа живёт внутри него', (
        tester,
      ) async {
        await openCatalog(
          tester,
          _FakeStock(
            const [],
            catalog: [at('pl2'), _rice()],
            categories: [group_('c-beer', 'Пиво', 0)],
            homes: const [kitchen, bar],
          ),
        );

        // Места — вкладками над списком групп; «Рис» дома не имеет и ждёт под
        // «Без места». Пустая «Кухня» вкладки не получает.
        expect(find.byType(GlassTabs<String?>), findsOneWidget);
        expect(find.text('Кухня'), findsNothing);
        // Пока место не выбрано, слева группы всей полки.
        expect(_groups(tester), ['Все', 'Пиво', 'Остальные']);
        // Вкладки мест стоят выше групп.
        expect(
          tester.getTopLeft(find.text('Бар')).dy,
          lessThan(tester.getTopLeft(find.byType(GlassMasterRow).first).dy),
        );

        await _pickPlace(tester, 'Бар');
        expect(_groups(tester), ['Все', 'Пиво']);
        expect(find.text('Пиво 0,5'), findsOneWidget);

        await _pickPlace(tester, 'Без места');
        expect(_groups(tester), ['Все', 'Остальные']);
        expect(find.text('Рис'), findsOneWidget);
        expect(find.text('Пиво 0,5'), findsNothing);
      });

      // Пока ни у одной позиции дома нет, внешней оси не существует: ровно
      // то, что сегодня у «Lounge Bar» — 266 позиций из 267 без места.
      testWidgets('ни одного дома — списка по местам нет вовсе', (
        tester,
      ) async {
        await openCatalog(
          tester,
          _FakeStock(
            const [],
            catalog: [beer(), _rice()],
            categories: [group_('c-beer', 'Пиво', 0)],
            homes: const [kitchen, bar],
          ),
        );

        expect(find.text('Без места'), findsNothing);
        expect(find.text('Кухня'), findsNothing);
        expect(find.byType(GlassTabs<String?>), findsNothing);
        expect(_groups(tester), ['Все', 'Пиво', 'Остальные']);
      });

      testWidgets('выбранное место показывает только свои группы', (
        tester,
      ) async {
        await openCatalog(
          tester,
          _FakeStock(
            const [],
            catalog: [at('pl2'), _rice()],
            categories: [group_('c-beer', 'Пиво', 0)],
            homes: const [kitchen, bar],
          ),
        );
        expect(find.text('Пиво 0,5'), findsOneWidget);

        await _pickPlace(tester, 'Без места');

        expect(_groups(tester), ['Все', 'Остальные']);
        expect(find.text('Пиво 0,5'), findsNothing);
        expect(find.text('Рис'), findsOneWidget);

        // «Все» возвращает всю полку.
        await _pickPlace(tester, 'Все');
        expect(_groups(tester), ['Все', 'Пиво', 'Остальные']);
      });

      testWidgets('остатки делятся так же, дом берётся из карточки', (
        tester,
      ) async {
        final api = _FakeStock(
          const [],
          held: [
            StockBalance(
              id: 'p-beer',
              nameEn: 'Beer',
              nameRu: 'Пиво 0,5',
              unit: 'PCS',
              onHand: 12,
              value: 0,
              low: false,
            ),
          ],
          catalog: [at('pl2')],
          categories: [group_('c-beer', 'Пиво', 0)],
          homes: const [kitchen, bar],
        );
        await _pump(tester, api, openBatches: false);
        await tester.tap(find.text('Остатки').first);
        await tester.pumpAndSettle();

        expect(find.text('Бар'), findsOneWidget);
        expect(_groups(tester), ['Все', 'Пиво']);
        expect(find.text('Пиво 0,5'), findsOneWidget);
      });

      testWidgets('выбранный дом уходит в карточку', (tester) async {
        final api = _FakeStock(
          const [],
          catalog: [beer()],
          categories: [group_('c-beer', 'Пиво', 0)],
          homes: const [kitchen, bar],
        );
        await openCatalog(tester, api);
        await tester.tap(find.text('Пиво 0,5'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(DsPickerField<String>),
            matching: find.text('Без места'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Бар').last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Сохранить'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Сохранить'));
        await tester.pumpAndSettle();

        expect(api.patched.single['storagePlaceId'], 'pl2');
      });

      // Старая касса дома не знает и шлёт карточку целиком: пропущенный ключ
      // обязан значить «оставь», а не «убери».
      testWidgets('не тронутый дом в карточку не уходит', (tester) async {
        final api = _FakeStock(
          const [],
          catalog: [at('pl2')],
          categories: [group_('c-beer', 'Пиво', 0)],
          homes: const [kitchen, bar],
        );
        await openCatalog(tester, api);
        await tester.tap(find.text('Пиво 0,5'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Сохранить'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Сохранить'));
        await tester.pumpAndSettle();

        expect(api.patched.single.containsKey('storagePlaceId'), isFalse);
      });

      // Мест нет — спрашивать «где живёт» нечего.
      testWidgets('без мест поля в карточке нет', (tester) async {
        await openCatalog(tester, _FakeStock(const [], catalog: [beer()]));
        await tester.tap(find.text('Пиво 0,5'));
        await tester.pumpAndSettle();

        expect(find.text('Место хранения'), findsNothing);
      });
    });

    group('выбор группы', () {
      testWidgets('строка слева открывает свою группу и возвращает прежнюю', (
        tester,
      ) async {
        await openCatalog(
          tester,
          _FakeStock(
            const [],
            catalog: [_rice(), beer()],
            categories: [group_('c-beer', 'Пиво', 0)],
          ),
        );
        expect(find.text('Пиво 0,5'), findsOneWidget);

        await tester.tap(find.widgetWithText(GlassMasterRow, 'Остальные'));
        await tester.pumpAndSettle();

        // Группа остаётся в списке — число у неё и говорит, сколько внутри.
        expect(_groupRow(tester, 'Пиво').count, '1');
        expect(find.text('Пиво 0,5'), findsNothing);
        expect(find.text('Рис'), findsOneWidget);

        await tester.tap(find.widgetWithText(GlassMasterRow, 'Пиво'));
        await tester.pumpAndSettle();
        expect(find.text('Пиво 0,5'), findsOneWidget);
        expect(find.text('Рис'), findsNothing);
      });

      testWidgets('«Остальные» открываются так же', (tester) async {
        await openCatalog(
          tester,
          _FakeStock(
            const [],
            catalog: [_rice(), beer()],
            categories: [group_('c-beer', 'Пиво', 0)],
          ),
        );

        await tester.tap(find.widgetWithText(GlassMasterRow, 'Остальные'));
        await tester.pumpAndSettle();

        expect(find.text('Рис'), findsOneWidget);
        expect(find.text('Пиво 0,5'), findsNothing);
      });

      // Полка одна: выбранное на одной половине выбрано и на другой.
      testWidgets('выбранное на остатках выбрано и в справочнике', (
        tester,
      ) async {
        final api = _FakeStock(
          const [],
          held: [
            StockBalance(
              id: 'p-beer',
              nameEn: 'Beer',
              nameRu: 'Пиво 0,5',
              unit: 'PCS',
              onHand: 12,
              value: 0,
              low: false,
            ),
            StockBalance(
              id: 'p-rice',
              nameEn: 'Rice',
              nameRu: 'Рис',
              unit: 'G',
              onHand: 4000,
              value: 0,
              low: false,
            ),
          ],
          catalog: [beer(), _rice()],
          categories: [group_('c-beer', 'Пиво', 0)],
        );
        await _pump(tester, api, openBatches: false);
        await tester.tap(find.text('Остатки').first);
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(GlassMasterRow, 'Остальные'));
        await tester.pumpAndSettle();
        expect(find.text('Пиво 0,5'), findsNothing);

        await tester.tap(find.text('Справочник').first);
        await tester.pumpAndSettle();
        expect(_groupRow(tester, 'Остальные').selected, isTrue);
        expect(find.text('Пиво 0,5'), findsNothing);
      });

      // Без групп список плоский, и складывать нечего: единственный
      // «Остальные» заголовка не получает, а значит и не исчезает.
      testWidgets('без групп складывать нечего', (tester) async {
        await openCatalog(tester, _FakeStock(const [], catalog: [_rice()]));

        expect(find.byType(GlassMasterRow), findsNothing);
        expect(find.text('Рис'), findsOneWidget);
      });
    });

    testWidgets('без групп заголовков нет вообще', (tester) async {
      await openCatalog(tester, _FakeStock(const [], catalog: [_rice()]));

      expect(find.text('Остальные'), findsNothing);
      expect(find.text('Рис'), findsOneWidget);
    });

    testWidgets('выключенная группа — её позиции ждут в «Остальных»', (
      tester,
    ) async {
      await openCatalog(
        tester,
        _FakeStock(
          const [],
          catalog: [beer()],
          categories: [group_('c-beer', 'Пиво', 0, active: false)],
        ),
      );

      expect(find.widgetWithText(GlassMasterRow, 'Пиво'), findsNothing);
      expect(find.text('Пиво 0,5'), findsOneWidget, reason: 'позиция видна');
    });

    testWidgets('выбранная группа уходит в карточку', (tester) async {
      final api = _FakeStock(
        const [],
        catalog: [_rice()],
        categories: [group_('c-beer', 'Пиво', 0)],
      );
      await openCatalog(tester, api);

      await tester.tap(find.text('Рис'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(DsPickerField<String>),
          matching: find.text('Остальные'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Пиво'));
      await tester.pumpAndSettle();
      // Карточка стала выше — строка «Где используется» встала ниже цены,
      // и кнопка уезжает за край тестового экрана.
      await tester.ensureVisible(find.text('Сохранить'));
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(api.patched.single['categoryId'], 'c-beer');
    });

    testWidgets('не тронутая группа в карточку не уходит', (tester) async {
      final api = _FakeStock(
        const [],
        catalog: [beer()],
        // Группа выключена: карточка показывает «Остальные», и сохранение
        // карточки не должно отобрать у позиции её группу.
        categories: [group_('c-beer', 'Пиво', 0, active: false)],
      );
      await openCatalog(tester, api);

      await tester.tap(find.text('Пиво 0,5'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(api.patched.single.containsKey('categoryId'), isFalse);
    });

    testWidgets('стрелка переставляет группу и перенумеровывает список', (
      tester,
    ) async {
      final api = _FakeStock(
        const [],
        catalog: [_rice()],
        categories: [
          group_('c-beer', 'Пиво', 0),
          group_('c-veg', 'Овощи', 1),
          group_('c-meat', 'Мясо', 2),
        ],
      );
      await openCatalog(tester, api);

      await tester.tap(find.text('Группы'));
      await tester.pumpAndSettle();
      // «Пиво» вниз: меняются номера только у него и у «Овощей».
      await tester.tap(find.byIcon(Icons.arrow_downward).first);
      await tester.pumpAndSettle();

      expect(api.savedCategories.map((e) => e.$1).toList(), [
        'c-veg',
        'c-beer',
      ]);
      expect(api.savedCategories.first.$2['sortOrder'], 0);
      expect(api.savedCategories.last.$2['sortOrder'], 1);
      // Имя едет вместе с номером: PATCH несёт строку целиком.
      expect(api.savedCategories.first.$2['nameEn'], 'Овощи');
    });

    testWidgets('бокс без этой ручки — справочник читается как раньше', (
      tester,
    ) async {
      final api = _FakeStock(const [], catalog: [_rice(), beer()])
        ..categoriesFail = true;
      await openCatalog(tester, api);

      // Ни ошибки на весь экран, ни пустого списка: позиции на месте.
      expect(find.textContaining('Не удалось'), findsNothing);
      expect(find.text('Рис'), findsOneWidget);
      expect(find.text('Пиво 0,5'), findsOneWidget);
      expect(find.text('Остальные'), findsNothing);
    });
  });
}

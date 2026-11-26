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
    this.suppliers = const [],
    this.places = const [],
  });

  final List<Producible> items;
  final List<StockBalance> held;
  final List<CatalogProduct> catalog;
  final List<CatalogSupplier> suppliers;
  final List<CatalogPlace> places;
  final List<Map<String, Object?>> posted = [];
  String? failWith;

  @override
  Future<List<Producible>> producibles() async => items;

  // The screen asks for all three at once; a fake that answers one leaves it
  // in its error state and the test measures nothing.
  @override
  Future<List<StockBalance>> balances() async => held;

  @override
  Future<ReceivingOptions> receivingOptions() async =>
      const ReceivingOptions(products: [], suppliers: []);

  @override
  Future<List<CatalogProduct>> catalogProducts({
    bool includeInactive = false,
  }) async => catalog;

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
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 900);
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
    await tester.tap(find.text('Заготовки'));
    await tester.pumpAndSettle();
  }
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
    await tester.enterText(find.byType(TextField), '9400');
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
    await tester.enterText(find.byType(TextField), '9400');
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
      await tester.tap(find.text('Остатки'));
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
    expect(find.text('Остатки'), findsOneWidget);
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

    await tester.tap(find.text('Справочник'));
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

    await tester.tap(find.text('Справочник'));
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
      await tester.tap(find.text('Справочник'));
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
    await tester.tap(find.text('Справочник'));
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
}

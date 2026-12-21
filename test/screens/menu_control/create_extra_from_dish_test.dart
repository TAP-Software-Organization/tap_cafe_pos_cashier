import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:tap_console/blocs/menu_control/menu_control_bloc.dart';
import 'package:tap_console/models/stock_catalog.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/services/stock_api_service.dart';
import 'package:tap_console/blocs/menu_control/menu_control_event.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/menu_control/categories/add_extra_drawer.dart';
import 'package:tap_console/services/menu_control_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';

/// Creating an extra while editing a dish. The drawer offered the form, took
/// the name and the price, and then showed "Menu control API is not connected
/// yet." — no request, no extra, and the price thrown away.
class _FakeMenuApi extends MenuControlApiService {
  final List<MenuExtra> stored = [];
  final List<({String nameRu, double price})> created = [];

  /// Техкарта, с которой дополнение ушло на коробку: где филиал ведёт склад,
  /// без неё его не заводят (Расул, 21 дек 2026).
  final List<List<Map<String, Object?>>> recipes = [];
  Object? failWith;

  @override
  Future<List<MenuExtra>> fetchExtras() async => List<MenuExtra>.from(stored);

  @override
  Future<MenuExtra> createExtra({
    required String nameEn,
    required String nameRu,
    required String nameTm,
    required double priceDelta,
    List<Map<String, Object?>> recipe = const [],
  }) async {
    if (failWith != null) throw failWith!;
    created.add((nameRu: nameRu, price: priceDelta));
    recipes.add(recipe);
    final extra = MenuExtra(
      id: 'extra-${stored.length + 1}',
      branchId: 'branch-1',
      name: nameRu,
      nameRu: nameRu,
      nameEn: nameEn,
      nameTm: nameTm,
      priceDelta: priceDelta,
    );
    stored.add(extra);
    return extra;
  }
}

/// Настройки филиала, какими их отдаёт коробка.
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

/// Полка филиала: на ней есть что назвать в техкарте.
class _Stock extends StockApiService {
  @override
  Future<List<CatalogProduct>> catalogProducts({
    bool includeInactive = false,
  }) async => const [
    CatalogProduct(
      id: 'p-syrup',
      nameEn: 'Syrup',
      nameRu: 'Сироп',
      baseUnit: 'ML',
      isActive: true,
      isSemiFinished: false,
      avgCost: 0.02,
      onHand: 500,
    ),
  ];
}

Future<({_FakeMenuApi api, List<List<Modificator>> saved})> _pumpDrawer(
  WidgetTester tester, {
  List<MenuExtra> existing = const [],
  bool selectFirst = false,
  bool stockEnabled = false,
}) async {
  final api = _FakeMenuApi();
  api.stored.addAll(existing);
  final saved = <List<Modificator>>[];
  LanguageProvider.instance.setLanguage('en');
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  // The ids the drawer works in are the ones the bloc mints for the branch's
  // extras, so the starting list is read off the bloc exactly as dish_row
  // reads it — not built by hand.
  final bloc = MenuControlBloc(
    apiService: api,
    idRegistry: MenuIdRegistry.instance,
  );
  addTearDown(bloc.close);
  if (existing.isNotEmpty) {
    bloc.add(MenuControlFetchExtras());
    await bloc.stream.firstWhere((s) => !s.isLoadingExtras);
  }
  final known = List<Modificator>.from(bloc.state.extras);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        BlocProvider<MenuControlBloc>.value(value: bloc),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AddExtraDrawer(
            productName: 'Latte',
            productPrice: '24.00',
            initialSelected: selectFirst && known.isNotEmpty
                ? [known.first]
                : const [],
            allModificators: known,
            onSave: saved.add,
            onCancel: () {},
            stock: _Stock(),
            settings: _Settings(stockEnabled: stockEnabled),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (api: api, saved: saved);
}

Future<void> _fillForm(
  WidgetTester tester, {
  required String name,
  required String price,
}) async {
  await tester.tap(find.text('Add new extra'));
  await tester.pumpAndSettle();
  await tester.enterText(find.widgetWithText(TextField, 'Russian name'), name);
  await tester.enterText(find.widgetWithText(TextField, '0.00'), price);
  await tester.tap(find.text('Add Extra'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the extra reaches the server, price and all', (tester) async {
    final harness = await _pumpDrawer(tester);

    await _fillForm(tester, name: 'Сметана', price: '5.50');

    expect(harness.api.created, [(nameRu: 'Сметана', price: 5.50)]);
  });

  testWidgets('and comes back ticked, so the dish being edited gets it', (
    tester,
  ) async {
    final harness = await _pumpDrawer(tester);

    await _fillForm(tester, name: 'Сметана', price: '5.50');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(harness.saved.single.map((m) => m.nameRu), ['Сметана']);
  });

  /// A dish being edited in a cafe that already has extras. Ticking by "what
  /// is new since I pressed create" has to mean *new*, or creating one extra
  /// attaches every extra on the branch to the dish.
  testWidgets('ticks only the one just created, not the whole list', (
    tester,
  ) async {
    final harness = await _pumpDrawer(
      tester,
      existing: const [
        MenuExtra(
          id: 'extra-cheese',
          branchId: 'branch-1',
          name: 'Сыр',
          nameRu: 'Сыр',
          priceDelta: 3,
        ),
        MenuExtra(
          id: 'extra-bacon',
          branchId: 'branch-1',
          name: 'Бекон',
          nameRu: 'Бекон',
          priceDelta: 7,
        ),
      ],
      selectFirst: true,
    );

    await _fillForm(tester, name: 'Сметана', price: '5.50');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    // The cheese the dish already carried, plus the new one. Not the bacon.
    expect(harness.saved.single.map((m) => m.nameRu), ['Сыр', 'Сметана']);
  });

  testWidgets('a server that refuses says why, and adds nothing', (
    tester,
  ) async {
    final harness = await _pumpDrawer(tester);
    harness.api.failWith = Exception('Extra name already taken');

    await _fillForm(tester, name: 'Сметана', price: '5.50');

    // The server's own words, not "something went wrong".
    expect(find.textContaining('already taken'), findsOneWidget);
    expect(harness.api.stored, isEmpty);
    // The form stays as it was typed. Clearing it on a refusal would make the
    // cashier type the whole thing again to find out whether the name was the
    // problem.
    expect(find.widgetWithText(TextField, 'Сметана'), findsOneWidget);
  });

  /// Расул, 21 дек 2026: «дополнение без техкарты тоже нельзя было создать».
  ///
  /// Шот сиропа, кусок сыра, вторая котлета — за каждым стоят продукты, и
  /// проданное без карты не списывается никогда: полка расходится с того дня,
  /// как дополнение завели, и узнают об этом на инвентаризации.
  group('там, где филиал ведёт склад', () {
    testWidgets('без техкарты не отправляет и говорит почему', (tester) async {
      final harness = await _pumpDrawer(tester, stockEnabled: true);

      await _fillForm(tester, name: 'Сироп', price: '3.00');

      expect(harness.api.created, isEmpty);
      expect(
        find.textContaining('tech card', findRichText: true),
        findsWidgets,
      );
    });

    testWidgets('кнопка техкарты в форме есть', (tester) async {
      await _pumpDrawer(tester, stockEnabled: true);
      await tester.tap(find.text('Add new extra'));
      await tester.pumpAndSettle();

      expect(find.text('Tech card'), findsOneWidget);
    });
  });

  /// А филиалу, который учёта не просил, дополнение разрешено как прежде.
  testWidgets('без склада всё как было: карты не спрашивают', (tester) async {
    final harness = await _pumpDrawer(tester);

    await _fillForm(tester, name: 'Сметана', price: '5.50');

    expect(harness.api.created, hasLength(1));
    expect(harness.api.recipes.single, isEmpty);
    expect(find.text('Tech card'), findsNothing);
  });
}

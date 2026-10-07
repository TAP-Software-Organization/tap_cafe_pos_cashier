@Tags(['preview'])
library;

import 'dart:io';

import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/menu_cart_sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// The dine-in table panel, with a floor in all three states. A picture
/// because this is a thing to be looked at, not asserted: the test beside it
/// (test/widgets/table_status_picker_test.dart) is what holds the behaviour.
///
///   Look at it:  flutter test --tags preview --run-skipped
///   Redraw it:   flutter test --tags preview --run-skipped --update-goldens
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

  // The radio circles are Material glyphs, and `flutter test` does not load
  // that font — without it the rows show empty squares where the choice is.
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

const _latteUuid = '11111111-1111-4111-8111-111111111111';

Product _latte() {
  final registry = MenuIdRegistry.instance;
  registry.registerDishes([
    const MenuDish(
      id: _latteUuid,
      branchId: 'b1',
      categoryIds: [],
      name: 'Латте',
      nameRu: 'Латте',
      price: 28,
    ),
  ]);
  return Product(
    id: registry.productIds.idFor(_latteUuid),
    name: 'Латте',
    nameRu: 'Латте',
    price: 28,
  );
}

class _FakeOrdersApi implements OrdersApiService {
  @override
  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> body) async => {
    'orderNumber': 1,
    'orderStatus': 'OPEN',
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Cashier extends AuthProvider {
  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000000',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: const [AppPermissions.ordersCreate, AppPermissions.ordersView],
  );
}

class _OpenShift extends ShiftBloc {
  @override
  bool get isClosed => false;

  @override
  ShiftState get state => _open;

  static final _open = ShiftState(
    currentShift: Shift(
      id: 's1',
      branchId: 'b1',
      openedBy: 'u1',
      openedAt: DateTime(2026, 8, 28, 9),
      openingCash: 0,
      status: 'OPEN',
    ),
  );
}

class _Floor extends TablesControlBloc {
  _Floor(this._state);

  final TablesControlState _state;

  @override
  TablesControlState get state => _state;
}

RestaurantTable _table({
  required String id,
  required String name,
  String hallId = 'h1',
  int seats = 4,
  int openOrders = 0,
  double due = 0,
  TableFloorStatus status = TableFloorStatus.free,
}) => RestaurantTable(
  id: id,
  hallId: hallId,
  name: name,
  maxPeople: seats,
  openOrdersCount: openOrders,
  dueTotal: due,
  status: status,
);

void main() {
  setUpAll(_loadFonts);

  testWidgets('dine-in table panel', (tester) async {
    tester.view.physicalSize = const Size(1280, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    LanguageProvider.instance.setLanguage('ru');

    final cart = CartBloc(ordersApiService: _FakeOrdersApi());
    cart.add(CartAddProduct(product: _latte(), quantity: 1));
    cart.add(CartUpdateIsExpanded(true));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LanguageProvider>.value(
            value: LanguageProvider.instance,
          ),
          ChangeNotifierProvider<AuthProvider>.value(value: _Cashier()),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<CartBloc>.value(value: cart),
            BlocProvider<ShiftBloc>(create: (_) => _OpenShift()),
            BlocProvider<TablesControlBloc>(
              create: (_) => _Floor(
                TablesControlState(
                  halls: const [
                    RestaurantHall(
                      id: 'h1',
                      branchId: 'b1',
                      name: 'Главный зал',
                    ),
                    RestaurantHall(id: 'h2', branchId: 'b1', name: 'Терраса'),
                  ],
                  tables: [
                    _table(id: 't1', name: 'Стол 1'),
                    _table(
                      id: 't2',
                      name: 'Стол 2',
                      openOrders: 1,
                      due: 44.88,
                    ),
                    _table(
                      id: 't3',
                      name: 'Стол 3',
                      status: TableFloorStatus.reserved,
                    ),
                    _table(
                      id: 't4',
                      name: 'Стол 4',
                      openOrders: 2,
                      due: 268.40,
                    ),
                    _table(id: 't5', name: 'Стол 6', hallId: 'h2'),
                    _table(
                      id: 't6',
                      name: 'Стол 7',
                      hallId: 'h2',
                      openOrders: 1,
                      due: 12,
                      status: TableFloorStatus.reserved,
                    ),
                  ],
                ),
              ),
            ),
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
              body: Stack(
                children: [
                  Positioned(
                    right: 0,
                    child: MenuCartSidebar(onTrackOrderPressed: () {}),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Детали заказа'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(DsPickerField<String>),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('table_status_picker.png'),
    );
  });
}

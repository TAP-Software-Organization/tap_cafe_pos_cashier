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

/// The basket, priced by the server: what the dishes come to, what the
/// promotion took off and under what name, and the figure on the button the
/// cashier presses. A picture, because this is a thing to be looked at; the
/// behaviour is held by test/widgets/menu_cart_sidebar_test.dart.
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
  Future<Map<String, dynamic>> quote(Map<String, dynamic> body) async => const {
    // Two lattes at 28, a fifth off them, and 10% service on what is left.
    'subtotal': '56.00',
    'discountTotal': '11.20',
    'promotions': [
      {'nameSnapshot': '20% на горячие напитки', 'discountAmount': '11.20'},
    ],
    'serviceCharge': '4.48',
    'deliveryFee': '0.00',
    'total': '49.28',
  };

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

  testWidgets('basket priced by the server', (tester) async {
    tester.view.physicalSize = const Size(1280, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    LanguageProvider.instance.setLanguage('ru');

    final cart = CartBloc(
      ordersApiService: _FakeOrdersApi(),
      quoteDebounce: Duration.zero,
    );
    final latte = _latte();
    cart.add(CartAddProduct(product: latte, quantity: 2));
    cart.add(CartUpdateIsExpanded(true));
    cart.add(const CartUpdateTableNumber('Стол 4', tableId: 't4'));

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
              create: (_) => _Floor(const TablesControlState()),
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

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('cart_quote.png'),
    );
  });
}

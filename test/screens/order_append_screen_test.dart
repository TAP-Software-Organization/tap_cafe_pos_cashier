import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/cart/cart.dart';
import 'package:tap_console/blocs/menu/menu_bloc.dart';
import 'package:tap_console/blocs/menu/menu_event.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/menu_catalog.dart';
import 'package:tap_console/models/menu_category.dart';
import 'package:tap_console/models/menu_dish.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/screens/order_append_screen.dart';
import 'package:tap_console/services/menu_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';

/// Дописать блюда в уже открытый заказ.
///
/// Касса этого не умела вовсе: строку заказа можно было уменьшить или снять,
/// а добавить — нет. Гость передумал на полпути, курьер ещё не уехал, за
/// столом попросили ещё чаю — и приходилось заводить второй заказ.
const _dishUuid = '11111111-1111-4111-8111-111111111111';

class _OneDishMenu extends MenuApiService {
  @override
  Future<MenuCatalog> getCatalog() async => const MenuCatalog(
    categories: [
      MenuCategory(
        id: 'c1',
        branchId: 'b1',
        name: 'Напитки',
        sortOrder: 1,
        dishes: [
          MenuDish(
            id: _dishUuid,
            branchId: 'b1',
            categoryIds: ['c1'],
            name: 'Лимонад',
            price: 22,
          ),
        ],
      ),
    ],
    combos: [],
    promotions: [],
  );
}

/// Ловит то, что касса отправила бы боксу.
class _CapturingOrders extends OrderProvider {
  List<Map<String, dynamic>>? sent;
  String? sentTo;

  @override
  Future<void> addItems({
    required String orderId,
    required List<Map<String, dynamic>> items,
  }) async {
    sentTo = orderId;
    sent = items;
  }
}

class _Cashier extends AuthProvider {
  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000001',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: const [AppPermissions.ordersView, AppPermissions.ordersCreate],
  );
}

PosOrder _order() => PosOrder(
  id: 'o1',
  orderNumber: 12,
  orderType: 'DELIVERY',
  orderStatus: 'COOKING',
  items: const [],
  total: 100,
  createdAt: DateTime(2026, 11, 26, 18),
);

Future<_CapturingOrders> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  LanguageProvider.instance.setLanguage('ru');

  final menu = MenuBloc(
    menuApiService: _OneDishMenu(),
    idRegistry: MenuIdRegistry.instance,
  );
  addTearDown(menu.close);
  menu.add(const MenuLoadCategories());

  final orders = _CapturingOrders();

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Cashier()),
        ChangeNotifierProvider<OrderProvider>.value(value: orders),
        BlocProvider<MenuBloc>.value(value: menu),
        BlocProvider<CartBloc>(
          create: (_) => CartBloc(quoteDebounce: Duration.zero),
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
        home: Scaffold(body: OrderAppendScreen(order: _order())),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return orders;
}

/// Кладёт первое блюдо меню в список добавляемых.
Future<void> _pickDish(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.add).first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('шапка называет заказ, в который дописывают', (tester) async {
    await _pump(tester);

    expect(find.text('Добавить в заказ №12'), findsOneWidget);
    expect(find.text('Доставка'), findsWidgets);
  });

  testWidgets('пока ничего не выбрано, отправлять нечего', (tester) async {
    final orders = await _pump(tester);

    await tester.tap(find.text('Добавить в заказ'));
    await tester.pumpAndSettle();

    expect(orders.sent, isNull);
  });

  testWidgets('выбранное уходит в тот самый заказ одной отправкой', (
    tester,
  ) async {
    final orders = await _pump(tester);

    await _pickDish(tester);
    await _pickDish(tester);

    await tester.tap(find.text('Добавить в заказ'));
    await tester.pumpAndSettle();

    expect(orders.sentTo, 'o1');
    // Один круг на всё: кассир сходил к столу один раз, а не дважды, и кухня
    // получает один тикет на добавку.
    expect(orders.sent, hasLength(1));
    expect(orders.sent!.first['itemType'], 'DISH');
    expect(orders.sent!.first['dishId'], _dishUuid);
    expect(orders.sent!.first['quantity'], 2);
  });

  testWidgets('корзину кассы это не трогает', (tester) async {
    // Корзина одна и держит новый заказ. Блюда, дописанные в чужой заказ,
    // уехали бы вместе со следующим или затёрли бы набранное кассиром.
    await _pump(tester);
    final cart = tester
        .element(find.byType(OrderAppendScreen))
        .read<CartBloc>();

    await _pickDish(tester);

    expect(cart.state.items, isEmpty);
  });
}

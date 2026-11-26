import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/cart/cart.dart';
import 'package:tap_console/blocs/menu/menu_bloc.dart';
import 'package:tap_console/blocs/menu/menu_event.dart';
import 'package:tap_console/blocs/shift/shift_bloc.dart';
import 'package:tap_console/blocs/tables_control/tables_control.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/menu_catalog.dart';
import 'package:tap_console/models/menu_category.dart';
import 'package:tap_console/models/menu_dish.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/screens/quick_order_screen.dart';
import 'package:tap_console/services/menu_api_service.dart';
import 'package:tap_console/utils/menu_grid.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/widgets/menu_cart_sidebar.dart';
import 'package:tap_console/widgets/menu_picker.dart';
import 'package:tap_console/widgets/menu_product_grid.dart';

/// Экран быстрого заказа: меню слева, раскрытая корзина справа.
///
/// Доставку принимают по телефону. До этого экрана кассир уходил с заказов в
/// меню, клал блюдо, искал иконку корзины в углу, открывал её и переключал
/// тип — и только потом спрашивал адрес, всё это под разговор.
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
            id: 'd1',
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
    permissions: const [
      AppPermissions.ordersView,
      AppPermissions.ordersCreate,
    ],
  );
}

Future<CartBloc> _pump(
  WidgetTester tester, {
  OrderType orderType = OrderType.delivery,
}) async {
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

  final cart = CartBloc(quoteDebounce: Duration.zero);
  addTearDown(cart.close);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Cashier()),
        ChangeNotifierProvider<OrderProvider>(create: (_) => OrderProvider()),
        BlocProvider<MenuBloc>.value(value: menu),
        BlocProvider<CartBloc>.value(value: cart),
        BlocProvider<ShiftBloc>(create: (_) => ShiftBloc()),
        BlocProvider<TablesControlBloc>(create: (_) => TablesControlBloc()),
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
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => QuickOrderScreen(orderType: orderType),
                  ),
                ),
                child: const Text('открыть'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('открыть'));
  await tester.pumpAndSettle();

  return cart;
}

void main() {
  testWidgets('меню и корзина стоят рядом на одном экране', (tester) async {
    await _pump(tester);

    expect(find.byType(MenuPicker), findsOneWidget);
    expect(find.byType(MenuCartSidebar), findsOneWidget);
    expect(find.text('Лимонад'), findsWidgets);
  });

  testWidgets('корзина раскрыта сразу, без лишнего нажатия', (tester) async {
    // Ради неё экран и открыт: свёрнутая полоска в углу — это ровно тот шаг,
    // который здесь убирают.
    final cart = await _pump(tester);

    expect(cart.state.isExpanded, isTrue);
    expect(find.text('Корзина'), findsOneWidget);
  });

  testWidgets('шапка называет, какой заказ набирают', (tester) async {
    await _pump(tester, orderType: OrderType.takeaway);

    expect(find.text('Новый заказ'), findsOneWidget);
    expect(find.text('С собой'), findsWidgets);
  });

  testWidgets('всё мельче: и карточки блюд, и корзина', (tester) async {
    // Меню делит планшет с открытой корзиной. Витрина во всю ширину сюда не
    // влезает — её пришлось бы прокручивать под разговор по телефону.
    await _pump(tester);

    final grid = tester.widget<MenuProductGrid>(find.byType(MenuProductGrid));
    expect(grid.metrics, same(MenuGrid.compact));
    expect(
      grid.metrics.maxCrossAxisExtent,
      lessThan(MenuGrid.regular.maxCrossAxisExtent),
    );

    final cart = tester.widget<MenuCartSidebar>(find.byType(MenuCartSidebar));
    expect(cart.expandedWidth, lessThan(374));
  });

  testWidgets('закрытие складывает корзину обратно', (tester) async {
    // Иначе на дашборде поверх списка заказов осталась бы раскрытая панель,
    // которую кассир не открывал.
    final cart = await _pump(tester);

    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();

    expect(find.byType(QuickOrderScreen), findsNothing);
    expect(cart.state.isExpanded, isFalse);
  });
}

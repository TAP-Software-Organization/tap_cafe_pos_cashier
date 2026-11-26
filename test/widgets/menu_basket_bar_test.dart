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
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/menu_tab_screen.dart';
import 'package:tap_console/services/menu_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';

/// Полоса оформления под меню.
///
/// Корзина — выдвижная панель, которую открывала одна иконка в правом верхнем
/// углу. Кассир набирал блюда внизу экрана и должен был вспомнить про угол,
/// чтобы дойти до адреса, телефона и отправки. Полоса ведёт туда же и сразу
/// говорит, сколько набрано.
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

class _Auth extends AuthProvider {
  _Auth({required this.mayCreate});

  final bool mayCreate;

  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000001',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [
      AppPermissions.ordersView,
      if (mayCreate) AppPermissions.ordersCreate,
    ],
  );
}

Future<CartBloc> _pump(
  WidgetTester tester, {
  int lines = 0,
  bool mayCreate = true,
}) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  LanguageProvider.instance.setLanguage('ru');

  final menu = MenuBloc(
    menuApiService: _OneDishMenu(),
    idRegistry: MenuIdRegistry.instance,
  );
  addTearDown(menu.close);
  menu.add(const MenuLoadCategories());

  // Без задержки на пересчёт: иначе таймер переживает тест.
  final cart = CartBloc(quoteDebounce: Duration.zero);
  addTearDown(cart.close);
  for (var i = 0; i < lines; i++) {
    cart.add(
      CartAddProduct(
        product: const Product(id: 1, name: 'Лимонад', price: 22),
        quantity: 1,
      ),
    );
  }

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => _Auth(mayCreate: mayCreate),
        ),
        BlocProvider<MenuBloc>.value(value: menu),
        BlocProvider<CartBloc>.value(value: cart),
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
        home: const Scaffold(body: MenuTabScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return cart;
}

void main() {
  testWidgets('пустая корзина полосу не рисует', (tester) async {
    await _pump(tester);

    expect(find.text('Оформить'), findsNothing);
  });

  testWidgets('набранная корзина зовёт оформить и считает блюда', (
    tester,
  ) async {
    await _pump(tester, lines: 2);

    expect(find.text('Оформить'), findsOneWidget);
    expect(find.text('2 блюда'), findsOneWidget);
  });

  testWidgets('нажатие открывает корзину, где адрес и отправка', (
    tester,
  ) async {
    final cart = await _pump(tester, lines: 1);

    await tester.tap(find.text('Оформить'));
    await tester.pumpAndSettle();

    expect(cart.state.isExpanded, isTrue);
  });

  testWidgets('без права создавать заказы полосы нет', (tester) async {
    await _pump(tester, lines: 1, mayCreate: false);

    expect(find.text('Оформить'), findsNothing);
  });
}

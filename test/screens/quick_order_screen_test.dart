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
import 'package:tap_console/models/guest.dart';
import 'package:tap_console/models/guest_hit.dart';
import 'package:tap_console/services/customers_api_service.dart';
import 'package:tap_console/services/delivery_regions_service.dart';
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
import 'package:tap_console/widgets/product_detail_drawer.dart';
import 'package:tap_console/widgets/menu_product_card.dart';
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
    permissions: const [AppPermissions.ordersView, AppPermissions.ordersCreate],
  );
}

/// Бокс, который кого-то знает под этим номером.
class _FakeGuests implements CustomersApiService {
  _FakeGuests(this.hits);

  final List<GuestHit> hits;
  final List<String> asked = [];

  @override
  Future<List<GuestHit>> lookup(String phone) async {
    asked.add(phone);
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 3) return const [];
    return hits
        .where((h) => h.phone.replaceAll(RegExp(r'\D'), '').contains(digits))
        .toList();
  }

  // Эти ручки нужны разделу «Гости», а не подсказкам; здесь их не зовут.
  @override
  Future<GuestPage> list({
    String query = '',
    int page = 1,
    int pageSize = 50,
  }) async => const GuestPage(items: [], total: 0);

  @override
  Future<void> create({
    required String fullName,
    String? phone,
    String? address,
    String? birthday,
    String? notes,
  }) async {}

  @override
  Future<void> update(
    String id, {
    required String fullName,
    String? phone,
    String? address,
    String? birthday,
    String? notes,
  }) async {}
}

Future<CartBloc> _pump(
  WidgetTester tester, {
  OrderType orderType = OrderType.delivery,
  bool details = true,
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

  // Поля заказа стоят в панели «Детали» на месте меню. Доставка открывается
  // сразу с ней, остальным её открывает плитка правой колонки.
  final open = find
      .byKey(const ValueKey('order-glass-details-panel'))
      .evaluate()
      .isNotEmpty;
  if (open != details) {
    await tester.tap(find.byKey(const ValueKey('order-glass-details')));
    await tester.pumpAndSettle();
  }

  return cart;
}

/// Поле шапки по его ключу: их там четыре, и порядковый номер ломается от
/// каждого нового.
Finder _field(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(TextField),
);

const _bazaar = DeliveryRegion(id: 3, name: 'Ак Базар', fee: 20);
const _school = DeliveryRegion(id: 7, name: 'Нур, школа 6', fee: 25.5);

/// Бокс, у которого ресторан подключён к курьерской службе.
class _FakeRegions extends DeliveryRegionsService {
  @override
  List<DeliveryRegion> get regions => const [_bazaar, _school];

  @override
  Future<List<DeliveryRegion>> load() async => regions;
}

void _connectCouriers() {
  DeliveryRegionsService.instance = _FakeRegions();
  addTearDown(() => DeliveryRegionsService.instance = DeliveryRegionsService());
}

/// Район выбирают плиткой в панели «Детали».
Future<void> _pickRegion(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(ValueKey(key)));
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('меню и корзина стоят рядом на одном экране', (tester) async {
    await _pump(tester, details: false);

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

    // Заголовок и тип заказа стоят в верхней полосе одной строкой.
    expect(
      find.textContaining('Новый заказ', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('С собой'), findsWidgets);
  });

  testWidgets('всё мельче: и карточки блюд, и корзина', (tester) async {
    // Меню делит планшет с открытой корзиной. Витрина во всю ширину сюда не
    // влезает — её пришлось бы прокручивать под разговор по телефону.
    await _pump(tester, details: false);

    final grid = tester.widget<MenuProductGrid>(find.byType(MenuProductGrid));
    expect(grid.metrics, same(MenuGrid.compact));
    expect(
      grid.metrics.maxCrossAxisExtent,
      lessThan(MenuGrid.regular.maxCrossAxisExtent),
    );

    final cart = tester.widget<MenuCartSidebar>(find.byType(MenuCartSidebar));
    expect(cart.expandedWidth, lessThan(374));
  });

  testWidgets('номер и адрес набирают прямо в шапке', (tester) async {
    // Человек на том конце диктует адрес раньше, чем выбирает еду, а место
    // в шапке всё равно пустовало.
    final cart = await _pump(tester);

    await tester.enterText(_field('header-phone'), '62363231');
    await tester.enterText(_field('header-address'), 'Ашхабад, Мир 3');
    await tester.pump();

    // В корзину номер уходит целиком, с кодом страны: с гостевого сайта он
    // приходит так же, и двух видов одного номера в базе быть не должно.
    expect(cart.state.customerPhone, '+99362363231');
    expect(cart.state.deliveryAddress, 'Ашхабад, Мир 3');
  });

  testWidgets('цена поездки и заметка — тоже в шапке', (tester) async {
    // Цену поездки узнают в том же разговоре, что и адрес: «это за городом,
    // довезёте?». Заметку — там же.
    final cart = await _pump(tester);

    await tester.enterText(_field('header-delivery-price'), '35');
    await tester.enterText(_field('header-note'), 'позвонить за 10 минут');
    await tester.pump();

    expect(cart.state.deliveryPrice, 35);
    expect(cart.state.orderNote, 'позвонить за 10 минут');
  });

  testWidgets('пустая цена — это цена филиала, а не ноль', (tester) async {
    // Касса своей цифры не придумывает: придуманная десятка и была тем,
    // из-за чего цену поездки у неё когда-то забрали.
    final cart = await _pump(tester);

    await tester.enterText(_field('header-delivery-price'), '35');
    await tester.pump();
    await tester.enterText(_field('header-delivery-price'), '');
    await tester.pump();

    expect(cart.state.deliveryPrice, isNull);
  });

  testWidgets('нажатие по снимку открывает описание блюда', (tester) async {
    // Ящик у Scaffold появляется вместе с выбранным блюдом, и открывать его
    // в том же кадре было нечего: нажатие по снимку не делало ничего.
    await _pump(tester, details: false);

    // Снимок на плитке «Стекла» — 52 px в левом верхнем углу.
    final card = tester.getRect(find.byType(MenuProductCard).first);
    await tester.tapAt(Offset(card.left + 36, card.top + 36));
    await tester.pumpAndSettle();

    expect(find.byType(ProductDetailDrawer), findsOneWidget);
  });

  testWidgets('тип заказа меняют в корзине — шапка слушается', (tester) async {
    // Тип заказа правят в деталях заказа, в той же корзине. Шапка держала
    // тот, с которым её позвали, и у заказа, переведённого на «с собой»,
    // так и стояло поле адреса — а заказ был уже не про поездку.
    final cart = await _pump(tester);

    expect(find.byKey(const ValueKey('header-address')), findsOneWidget);

    cart.add(const CartUpdateOrderType(OrderType.takeaway));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('header-address')), findsNothing);
    expect(find.byKey(const ValueKey('header-delivery-price')), findsNothing);
    expect(find.byKey(const ValueKey('header-phone')), findsOneWidget);
  });

  testWidgets('и обратно, когда «с собой» снова везут', (tester) async {
    final cart = await _pump(tester, orderType: OrderType.takeaway);

    cart.add(const CartUpdateOrderType(OrderType.delivery));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('header-address')), findsOneWidget);
  });

  testWidgets('у «с собой» в шапке ни адреса, ни цены поездки', (tester) async {
    await _pump(tester, orderType: OrderType.takeaway);

    // Остаётся телефон и заметка: везти некуда и не за что.
    expect(find.byKey(const ValueKey('header-phone')), findsOneWidget);
    expect(find.byKey(const ValueKey('header-note')), findsOneWidget);
    expect(find.byKey(const ValueKey('header-address')), findsNothing);
    expect(find.byKey(const ValueKey('header-delivery-price')), findsNothing);
  });

  testWidgets('адрес, исправленный в деталях, виден и в шапке', (tester) async {
    final cart = await _pump(tester);

    cart.add(const CartUpdateDeliveryAddress('Мир 7, дом 2'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(_field('header-address')).controller?.text,
      'Мир 7, дом 2',
    );
  });

  testWidgets('набор телефона не перетряхивает сетку меню', (tester) async {
    // Телефон и адрес лежат в том же состоянии, что и корзина, а на экране
    // рядом — полторы сотни карточек с фотографиями. Пока сетка слушала
    // корзину целиком, каждая набранная цифра перестраивала её заново, и
    // клавиатура выползала рывками.
    final cart = await _pump(tester, details: false);
    final before = tester.widget<MenuProductGrid>(find.byType(MenuProductGrid));

    cart.add(const CartUpdateCustomerPhone('+99362363231'));
    await tester.pumpAndSettle();

    expect(
      identical(
        before,
        tester.widget<MenuProductGrid>(find.byType(MenuProductGrid)),
      ),
      isTrue,
      reason: 'сетку пересобрали из-за телефона',
    );
  });

  testWidgets('а положенное в корзину — перетряхивает', (tester) async {
    // Обратная сторона: карточка должна показать «− 1 +», как только блюдо
    // оказалось в корзине.
    final cart = await _pump(tester, details: false);
    final before = tester.widget<MenuProductGrid>(find.byType(MenuProductGrid));

    cart.add(
      CartAddProduct(
        product: const Product(id: 1, name: 'Лимонад', price: 22),
        quantity: 1,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      identical(
        before,
        tester.widget<MenuProductGrid>(find.byType(MenuProductGrid)),
      ),
      isFalse,
    );
  });

  testWidgets('закрытие складывает корзину обратно', (tester) async {
    // Иначе на дашборде поверх списка заказов осталась бы раскрытая панель,
    // которую кассир не открывал.
    final cart = await _pump(tester);

    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pumpAndSettle();

    expect(find.byType(QuickOrderScreen), findsNothing);
    expect(cart.state.isExpanded, isFalse);
  });

  testWidgets('набранный номер поднимает знакомого гостя', (tester) async {
    // Шапка быстрого заказа — то место, где кассир действительно набирает
    // номер, пока водитель стоит рядом.
    final guests = _FakeGuests(const [
      GuestHit(
        phone: '+99365112233',
        name: 'Мерджен',
        address: 'Огузхан 7, кв 12',
        ordersHere: 4,
      ),
    ]);
    CustomersApiService.instance = guests;
    addTearDown(() => CustomersApiService.instance = CustomersApiService());
    final cart = await _pump(tester);

    await tester.enterText(
      find.widgetWithText(TextField, '## ######'),
      '65112',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.textContaining('Мерджен'), findsOneWidget);
    expect(find.textContaining('4 заказа здесь'), findsOneWidget);

    await tester.tap(find.textContaining('Мерджен'));
    await tester.pumpAndSettle();

    expect(cart.state.customerName, 'Мерджен');
    expect(cart.state.customerPhone, '+99365112233');
    expect(cart.state.deliveryAddress, 'Огузхан 7, кв 12');
    // Выбрали — подсказки убрались.
    expect(find.textContaining('4 заказа здесь'), findsNothing);
  });

  testWidgets('по двум цифрам бокс не беспокоим', (tester) async {
    final guests = _FakeGuests(const [
      GuestHit(phone: '+99365112233', name: 'Мерджен'),
    ]);
    CustomersApiService.instance = guests;
    addTearDown(() => CustomersApiService.instance = CustomersApiService());
    await _pump(tester);

    await tester.enterText(find.widgetWithText(TextField, '## ######'), '65');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    expect(guests.asked, isEmpty);
    expect(find.textContaining('Мерджен'), findsNothing);
  });

  testWidgets('заказу с собой адрес не подставляется', (tester) async {
    CustomersApiService.instance = _FakeGuests(const [
      GuestHit(
        phone: '+99365112233',
        name: 'Мерджен',
        address: 'Огузхан 7, кв 12',
        ordersHere: 2,
      ),
    ]);
    addTearDown(() => CustomersApiService.instance = CustomersApiService());
    final cart = await _pump(tester, orderType: OrderType.takeaway);

    await tester.enterText(
      find.widgetWithText(TextField, '## ######'),
      '65112',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.textContaining('Мерджен'));
    await tester.pumpAndSettle();

    expect(cart.state.customerName, 'Мерджен');
    expect(cart.state.deliveryAddress, isNull);
  });

  testWidgets('без курьерской службы района в шапке нет', (tester) async {
    await _pump(tester);

    expect(find.byKey(const ValueKey('delivery-region')), findsNothing);
    expect(find.byKey(const ValueKey('header-delivery-price')), findsOneWidget);
  });

  testWidgets('выбрали район — цена встала сама, и поля для неё больше нет', (
    tester,
  ) async {
    _connectCouriers();
    final cart = await _pump(tester);
    await tester.enterText(_field('header-delivery-price'), '5');
    await tester.pumpAndSettle();

    // Районы — плитками в панели «Детали»; первая — «Без района».
    await tester.ensureVisible(find.byKey(const ValueKey('region-none')));
    expect(find.text('цена ресторана'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('region-search-toggle')));
    await tester.pumpAndSettle();
    // Районов два с лишним десятка: ищут по буквам, а не прокруткой.
    await tester.enterText(find.byKey(const ValueKey('region-search')), 'ШКОЛ');
    await tester.pumpAndSettle();
    expect(find.text('Ак Базар'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('region-7')));
    await tester.pumpAndSettle();

    expect(cart.state.deliveryRegion, _school);
    expect(cart.state.deliveryPrice, isNull);
    expect(cart.state.totalAmount, 25.5);
    expect(find.text('25.50 m'), findsOneWidget);
    expect(find.byKey(const ValueKey('header-delivery-price')), findsNothing);

    await _pickRegion(tester, 'region-none');
    expect(cart.state.deliveryRegion, isNull);
    expect(find.byKey(const ValueKey('header-delivery-price')), findsOneWidget);
  });

  testWidgets('знакомый гость приносит и район своего адреса', (tester) async {
    _connectCouriers();
    CustomersApiService.instance = _FakeGuests(const [
      GuestHit(
        phone: '+99365112233',
        name: 'Мерджен',
        address: 'Мир 3, дом 8',
        deliveryRegionId: 7,
      ),
      GuestHit(phone: '+99365998877', name: 'Ораз', address: 'Огузхан 7'),
    ]);
    addTearDown(() => CustomersApiService.instance = CustomersApiService());
    final cart = await _pump(tester);

    Future<void> pick(String digits, String name) async {
      await tester.enterText(
        find.widgetWithText(TextField, '## ######'),
        digits,
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await tester.tap(find.textContaining(name));
      await tester.pumpAndSettle();
    }

    await pick('651122', 'Мерджен');
    expect(cart.state.deliveryRegion, _school);
    // У другого гостя района нет — чужой не остаётся.
    await pick('659988', 'Ораз');
    expect(cart.state.deliveryRegion, isNull);
  });
}

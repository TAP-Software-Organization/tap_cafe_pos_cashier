import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/cart/cart.dart';
import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/blocs/menu/menu_bloc.dart';
import 'package:tap_console/blocs/menu/menu_event.dart';
import 'package:tap_console/blocs/shift/shift_bloc.dart';
import 'package:tap_console/blocs/tables_control/tables_control.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/guest_hit.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/services/couriers_api_service.dart';
import 'package:tap_console/services/customers_api_service.dart';
import 'package:tap_console/services/delivery_regions_service.dart';
import 'package:tap_console/services/menu_api_service.dart';
import 'package:tap_console/services/tables_api_service.dart';
import 'package:tap_console/theme/app_theme.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/utils/menu_id_registry.dart';

/// Подставные данные экрана заказа в облике «Стекло»: меню из трёх
/// разделов, кассир с правами и обёртка приложения. Общие для тестов
/// раскладки и для снимков в `test/preview`.

const glassOrderSizes = <Size>[
  Size(1366, 768),
  Size(1138, 710),
  Size(1024, 768),
];

class DemoMenu extends MenuApiService {
  static const _grill = [
    ('Шашлык из баранины', 95.0),
    ('Шашлык из говядины', 85.0),
    ('Шашлык куриный', 55.0),
    ('Люля-кебаб', 60.0),
    ('Крылья на мангале', 50.0),
    ('Овощи на мангале', 35.0),
    ('Шашлык из печени', 45.0),
    ('Шашлык из сёмги', 140.0),
    ('Каре ягнёнка', 160.0),
    ('Рёбрышки бараньи', 110.0),
    ('Ассорти на компанию', 420.0),
    ('Грибы на мангале', 40.0),
    ('Перепёлка на мангале', 75.0),
    ('Картофель с курдюком', 38.0),
    ('Кебаб из индейки', 65.0),
    ('Лаваш', 5.0),
    ('Соус томатный', 8.0),
    ('Лук маринованный', 6.0),
    ('Аджика домашняя', 8.0),
    ('Зелень, тарелка', 18.0),
  ];

  @override
  Future<MenuCatalog> getCatalog() async => MenuCatalog(
    categories: [
      MenuCategory(
        id: 'c1',
        branchId: 'b1',
        name: 'Шашлыки',
        sortOrder: 1,
        dishes: [
          for (var i = 0; i < _grill.length; i++)
            MenuDish(
              id: 'g$i',
              branchId: 'b1',
              categoryIds: const ['c1'],
              name: _grill[i].$1,
              price: _grill[i].$2,
              // Одно блюдо на стопе — как на макете.
              isAvailable: i != 4,
            ),
        ],
      ),
      for (final (id, name, dish, price) in const [
        ('c2', 'Горячее', 'Плов по-ашхабадски', 48.0),
        ('c3', 'Супы', 'Шурпа', 32.0),
        ('c4', 'Салаты', 'Салат «Цезарь» с курицей', 65.0),
        ('c5', 'Напитки', 'Чай зелёный, чайник', 25.0),
        ('c6', 'Десерты', 'Пахлава', 30.0),
        ('c7', 'Завтраки', 'Яичница с помидорами', 28.0),
        ('c8', 'Детское меню', 'Наггетсы', 35.0),
      ])
        MenuCategory(
          id: id,
          branchId: 'b1',
          name: name,
          sortOrder: 2,
          dishes: [
            MenuDish(
              id: '$id-d',
              branchId: 'b1',
              categoryIds: [id],
              name: dish,
              price: price,
            ),
          ],
        ),
    ],
    combos: const [],
    promotions: const [],
  );
}

/// Бокс, у которого курьеров нет и доставку никто не везёт: экрану правки
/// доставки нужен блок курьеров, даже когда тест не про них.
class DemoNoCouriers extends CouriersApiService {
  @override
  Future<List<Courier>> fetchCouriers({bool includeInactive = false}) async =>
      const [];

  @override
  Future<CourierDelivery> fetchForOrder(String orderId) async =>
      CourierDelivery(orderId: orderId);
}

/// Курьер с макета `GlassOrderCourier`.
const demoOrderCourier = Courier(
  id: 'c1',
  phone: '+99365000001',
  name: 'Довран',
  vehicle: CourierVehicle.car,
  isActive: true,
  isOnline: true,
  isAvailable: true,
);

/// Бокс, который знает, кто везёт заказ `o1` и на каком он шаге. Null —
/// бокс ответил, что никто.
class DemoRuns extends DemoNoCouriers {
  DemoRuns(this.status);

  final DeliveryRunStatus? status;

  @override
  Future<List<Courier>> fetchCouriers({bool includeInactive = false}) async =>
      const [demoOrderCourier];

  @override
  Future<CourierDelivery> fetchForOrder(String orderId) async =>
      CourierDelivery(
        orderId: orderId,
        status: status,
        courier: status == null ? null : demoOrderCourier,
      );
}

class DemoCashier extends AuthProvider {
  DemoCashier({this.canCancel = true, this.extra = const []});

  final bool canCancel;

  /// Права сверх обычных: оплата, назначение курьера.
  final List<String> extra;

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
      AppPermissions.ordersCreate,
      if (canCancel) AppPermissions.ordersCancel,
      ...extra,
    ],
  );
}

class GlassOrderDemo {
  GlassOrderDemo(this.menu, this.cart, this.orders);

  final MenuBloc menu;
  final CartBloc cart;
  final OrderProvider orders;

  List<Product> get dishes => menu.state.categories.first.products;
}

/// Ставит размер окна и поднимает приложение с меню, корзиной и кассиром;
/// [home] строит экран. Размытие выключено — как на кассе под Windows.
Future<GlassOrderDemo> pumpGlassOrder(
  WidgetTester tester, {
  required Size size,
  required WidgetBuilder home,
  OrderProvider? orders,
  bool canCancel = true,
  bool withTables = false,
  List<String> permissions = const [],
  CouriersBloc? couriers,
  AuthProvider? auth,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  LanguageProvider.instance.setLanguage('ru');

  final menu = MenuBloc(
    menuApiService: DemoMenu(),
    idRegistry: MenuIdRegistry.instance,
  );
  addTearDown(menu.close);
  menu.add(const MenuLoadCategories());

  final cart = CartBloc(quoteDebounce: Duration.zero);
  addTearDown(cart.close);

  final provider = orders ?? OrderProvider();
  final runs = couriers ?? CouriersBloc(apiService: DemoNoCouriers());
  if (couriers == null) addTearDown(runs.close);
  final prefs = GlassPrefs();
  prefs.setBlur(false);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) =>
              auth ?? DemoCashier(canCancel: canCancel, extra: permissions),
        ),
        ChangeNotifierProvider<OrderProvider>.value(value: provider),
        BlocProvider<MenuBloc>.value(value: menu),
        BlocProvider<CartBloc>.value(value: cart),
        BlocProvider<CouriersBloc>.value(value: runs),
        BlocProvider<ShiftBloc>(create: (_) => ShiftBloc()),
        BlocProvider<TablesControlBloc>(
          create: (_) {
            final bloc = TablesControlBloc(
              apiService: withTables ? DemoTables() : null,
            );
            if (withTables) bloc.add(const TablesControlFetchAll());
            return bloc;
          },
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        locale: const Locale('ru'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, page) => GlassScope(prefs: prefs, child: page!),
        home: Builder(builder: home),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return GlassOrderDemo(menu, cart, provider);
}

Map<String, dynamic> _demoLine(
  String id,
  String name,
  int quantity,
  double price,
  String status, [
  int round = 1,
]) => {
  'id': id,
  'roundNumber': round,
  'itemType': 'DISH',
  'nameSnapshot': name,
  'nameRuSnapshot': name,
  'quantity': quantity,
  'unitPrice': price.toStringAsFixed(2),
  'totalPrice': (price * quantity).toStringAsFixed(2),
  'status': status,
  'lockedAt': status == 'PENDING' ? null : '2026-12-25T18:00:00.000Z',
};

/// Отправленный заказ для экрана правки: часть строк кухня уже видела,
/// одна ещё нет.
///
/// [extra] — поля бокса поверх: состояние, оплата, деньги курьера.
PosOrder demoOrder({
  String orderType = 'DINE_IN',
  int lines = 4,
  Map<String, dynamic> extra = const {},
}) {
  const all = [
    ('i1', 'Шашлык из баранины', 2, 95.0, 'SENT'),
    ('i2', 'Салат «Цезарь» с курицей', 1, 65.0, 'SENT'),
    ('i3', 'Чай зелёный, чайник', 1, 25.0, 'SENT'),
    ('i4', 'Лаваш', 4, 5.0, 'PENDING'),
    ('i5', 'Люля-кебаб', 1, 60.0, 'SENT'),
    ('i6', 'Овощи на мангале', 2, 35.0, 'SENT'),
    ('i7', 'Соус томатный', 1, 8.0, 'PENDING'),
  ];
  final delivery = orderType == 'DELIVERY';
  return PosOrder.fromJson({
    'id': 'o1',
    'orderNumber': 214,
    'orderType': orderType,
    'orderStatus': 'COOKING',
    'items': [
      for (final (id, name, qty, price, status) in all.take(lines))
        _demoLine(id, name, qty, price, status, id.compareTo('i4') > 0 ? 2 : 1),
    ],
    'total': '300.00',
    'deliveryFee': delivery ? '23.00' : '0.00',
    'deliveryAddress': ?(delivery ? 'Парахат 4, дом 12, кв. 8' : null),
    'table': ?(orderType == 'DINE_IN' ? const {'name': 'Стол 7'} : null),
    'customerPhone': '+99365123456',
    'note': delivery ? 'Домофон не работает, позвонить' : 'без лука',
    'createdAt': '2026-12-25T18:00:00.000Z',
    ...extra,
  });
}

/// Провайдер заказов, у которого есть оплаты для окна отмены оплаты.
class DemoOrders extends OrderProvider {
  @override
  Future<List<Map<String, dynamic>>> paymentsFor(String orderId) async => [
    {
      'id': 'p1',
      'type': 'CASH',
      'amount': '200.00',
      'status': 'CAPTURED',
      'createdByName': 'Айна',
      'createdAt': '2026-12-25T19:20:00.000Z',
    },
    {
      'id': 'p2',
      'type': 'CARD',
      'amount': '100.00',
      'status': 'CAPTURED',
      'createdByName': 'Айна',
      'createdAt': '2026-12-25T19:21:00.000Z',
    },
    {
      'id': 'p3',
      'type': 'CARD',
      'amount': '45.00',
      'status': 'VOIDED',
      'createdByName': 'Мерген',
      'createdAt': '2026-12-25T19:05:00.000Z',
    },
  ];
}

/// Зал с шестью столами: часть свободна, часть занята.
class DemoTables extends TablesApiService {
  @override
  Future<List<RestaurantHall>> fetchHalls() async => [
    RestaurantHall.fromJson(const {
      'id': 'h1',
      'branchId': 'b1',
      'name': 'Основной зал',
    }),
  ];

  @override
  Future<List<RestaurantTable>> fetchTables({String? hallId}) async => [
    for (final (i, seats, busy) in const [
      (1, 4, false),
      (2, 2, true),
      (3, 4, true),
      (6, 2, false),
      (11, 4, false),
      (20, 8, false),
    ])
      RestaurantTable.fromJson({
        'id': 't$i',
        'hallId': 'h1',
        'name': 'Стол $i',
        'seats': seats,
        'status': busy ? 'OCCUPIED' : 'FREE',
        'openOrdersCount': busy ? 1 : 0,
        'dueTotal': busy ? '120.00' : '0.00',
      }),
  ];
}

/// Курьерская служба с районами — как на макете `GlassNewDelivery`, и ещё
/// два сверх того, что входит в панель без поиска.
class DemoRegions extends DeliveryRegionsService {
  DemoRegions([this.count = 7]);

  /// Сколько районов у службы: первые семь — с макета, дальше «Район N».
  final int count;

  static const _named = [
    DeliveryRegion(id: 1, name: 'Андалиб', fee: 20),
    DeliveryRegion(id: 2, name: 'Беркарар', fee: 25),
    DeliveryRegion(id: 3, name: 'Мир', fee: 20),
    DeliveryRegion(id: 4, name: 'Парахат', fee: 23),
    DeliveryRegion(id: 5, name: 'Чоганлы', fee: 30),
    DeliveryRegion(id: 6, name: 'Гарадашаяк', fee: 35),
    DeliveryRegion(id: 7, name: 'Нур, школа 6', fee: 25.5),
  ];

  @override
  List<DeliveryRegion> get regions => [
    ..._named.take(count),
    for (var i = _named.length + 1; i <= count; i++)
      DeliveryRegion(id: i, name: 'Район $i', fee: 10.0 + i),
  ];

  @override
  Future<List<DeliveryRegion>> load() async => regions;
}

/// Подключает курьерскую службу на время теста.
void connectDemoRegions([int count = 7]) {
  DeliveryRegionsService.instance = DemoRegions(count);
  addTearDown(() => DeliveryRegionsService.instance = DeliveryRegionsService());
}

/// Бокс, который знает гостей под любым набранным номером.
class DemoGuests implements CustomersApiService {
  DemoGuests(this.hits);

  final List<GuestHit> hits;

  @override
  Future<List<GuestHit>> lookup(String digits) async => hits;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void connectDemoGuests(List<GuestHit> hits) {
  CustomersApiService.instance = DemoGuests(hits);
  addTearDown(() => CustomersApiService.instance = CustomersApiService());
}

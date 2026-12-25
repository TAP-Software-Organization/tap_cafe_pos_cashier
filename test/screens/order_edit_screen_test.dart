import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/cart/cart.dart';
import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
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
import 'package:tap_console/screens/order_edit_screen.dart';
import 'package:tap_console/widgets/menu_product_card.dart';
import 'package:tap_console/services/auth_service.dart';
import 'package:tap_console/services/delivery_regions_service.dart';
import 'package:tap_console/services/menu_api_service.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/utils/money.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_order_parts.dart';

import '../support/glass_order_demo.dart' show DemoNoCouriers;

/// Заказ правят на том же экране, на котором набирали.
///
/// Кнопок на карточке было по одной на каждое изменение, и всё равно
/// половины не было: снять блюдо, ушедшее на кухню, или поправить адрес
/// доставки было нечем — гость, передумавший, куда везти, стоил отмены
/// заказа и набора его заново.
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

const _pizzaUuid = '66666666-6666-4666-8666-666666666666';

/// Блюдо порциями: «Большая» дороже на 40.
class _PizzaMenu extends MenuApiService {
  @override
  Future<MenuCatalog> getCatalog() async => const MenuCatalog(
    categories: [
      MenuCategory(
        id: 'c1',
        branchId: 'b1',
        name: 'Пицца',
        sortOrder: 1,
        dishes: [
          MenuDish(
            id: _pizzaUuid,
            branchId: 'b1',
            categoryIds: ['c1'],
            name: 'Пицца',
            nameRu: 'Пицца',
            price: 80,
            variants: [
              DishVariant(id: 'v-s', nameEn: 'Small', nameRu: 'Маленькая'),
              DishVariant(
                id: 'v-l',
                nameEn: 'Large',
                nameRu: 'Большая',
                priceDelta: 40,
                sortOrder: 1,
              ),
            ],
          ),
        ],
      ),
    ],
    combos: [],
    promotions: [],
  );
}

class _SilentOrders extends OrderProvider {
  int reads = 0;

  @override
  Future<void> fetchOrders({bool silent = false}) async {
    reads++;
  }
}

class _Cashier extends AuthProvider {
  @override
  AuthUser? get user => const AuthUser(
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
      // Снять строку, которую видела кухня, — это отмена, и право у неё
      // то же.
      AppPermissions.ordersCancel,
    ],
  );
}

/// Кассир, которому отменять не позволено: дописать блюда может, снять
/// ушедшее на кухню — нет.
class _NoCancelCashier extends AuthProvider {
  @override
  AuthUser? get user => const AuthUser(
    id: 'u2',
    phone: '+99312000002',
    username: 'cashier2',
    roleId: 'r2',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [AppPermissions.ordersView, AppPermissions.ordersCreate],
  );
}

class _FakeAuth extends AuthService {
  _FakeAuth(this.dio) : super.forTesting();

  final Dio dio;

  @override
  String? get accessToken => 'token';

  @override
  Dio get authenticatedDio => dio;
}

/// Записывает, что коробке отправили, и отвечает как коробка.
Dio _box({
  required List<String> seen,
  required List<Object?> bodies,
  String? refuse,
}) {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        seen.add('${options.method} ${options.path}');
        bodies.add(options.data);
        final response = Response<dynamic>(
          requestOptions: options,
          statusCode: refuse == null ? 200 : 400,
          data: refuse == null ? <String, dynamic>{} : {'message': refuse},
        );
        if (refuse != null) {
          handler.reject(
            DioException(
              requestOptions: options,
              response: response,
              type: DioExceptionType.badResponse,
            ),
          );
          return;
        }
        handler.resolve(response);
      },
    ),
  );
  return dio;
}

/// Строка заказа: [status] решает, видела ли её кухня.
Map<String, dynamic> _line({
  required String id,
  required String name,
  int quantity = 1,
  String status = 'ACCEPTED',
}) => {
  'id': id,
  'itemType': 'DISH',
  'dishId': _dishUuid,
  'nameSnapshot': name,
  // Иначе имя строки подтянется из каталога по dishId, и в списке окажется
  // блюдо меню, а не то, что заказали.
  'nameRuSnapshot': name,
  'quantity': quantity,
  'unitPrice': '22.00',
  'totalPrice': '${22 * quantity}.00',
  'status': status,
  'lockedAt': status == 'PENDING' ? null : '2026-12-04T18:00:00.000Z',
};

PosOrder _order({
  String orderType = 'DELIVERY',
  List<Map<String, dynamic>>? items,
  Map<String, dynamic> extra = const {},
}) => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 44,
  'orderType': orderType,
  'orderStatus': 'COOKING',
  'items': items ?? [_line(id: 'i1', name: 'Шашлык')],
  'total': '100.00',
  'deliveryFee': '15.00',
  'deliveryAddress': 'Мир 3, дом 8',
  'customerPhone': '+99365123456',
  'note': 'без лука',
  'createdAt': '2026-12-04T18:00:00.000Z',
  ...extra,
});

Future<({_SilentOrders orders, List<String> seen, List<Object?> bodies})> _pump(
  WidgetTester tester, {
  PosOrder? order,
  AuthProvider? auth,
  String? refuse,
  MenuApiService? menuApi,
}) async {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  LanguageProvider.instance.setLanguage('ru');

  final menu = MenuBloc(
    menuApiService: menuApi ?? _OneDishMenu(),
    idRegistry: MenuIdRegistry.instance,
  );
  addTearDown(menu.close);
  menu.add(const MenuLoadCategories());

  final orders = _SilentOrders();
  final seen = <String>[];
  final bodies = <Object?>[];

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => auth ?? _Cashier()),
        ChangeNotifierProvider<OrderProvider>.value(value: orders),
        BlocProvider<MenuBloc>.value(value: menu),
        BlocProvider<CartBloc>(
          create: (_) => CartBloc(quoteDebounce: Duration.zero),
        ),
        // Кто везёт доставку, экран спрашивает у блока курьеров.
        BlocProvider<CouriersBloc>(
          create: (_) => CouriersBloc(apiService: DemoNoCouriers()),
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
        home: OrderEditScreen(
          order: order ?? _order(),
          api: OrdersApiService(
            authService: _FakeAuth(
              _box(seen: seen, bodies: bodies, refuse: refuse),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return (orders: orders, seen: seen, bodies: bodies);
}

final _panel = find.byKey(const ValueKey('order-glass-details-panel'));

/// Телефон, адрес, район и заметку правят в панели «Детали» на месте меню.
/// У стола её открывает плитка «Заметка»; у доставки и «с собой» плитки
/// нет — панель открывает строка телефона в чеке. Закрывает её «Готово».
Future<void> _details(WidgetTester tester, {bool open = true}) async {
  if (_panel.evaluate().isNotEmpty == open) return;
  if (!open) {
    await tester.tap(find.byKey(const ValueKey('order-glass-details-done')));
  } else {
    final tile = find.byKey(const ValueKey('order-glass-details'));
    final row = find.byKey(const ValueKey('order-glass-row-phone'));
    await tester.tap(tile.evaluate().isEmpty ? row : tile);
  }
  await tester.pumpAndSettle();
}

/// Действия строки заказа («− n +», «Снять») раскрываются касанием строки.
Future<void> _openLine(WidgetTester tester, [int index = 0]) async {
  await tester.tap(find.byType(GlassSentLine).at(index));
  await tester.pumpAndSettle();
}

/// «Сохранить» стоит в чеке, пока панель «Детали» закрыта: красная кнопка
/// на экране одна.
Future<void> _save(WidgetTester tester) async {
  await _details(tester, open: false);
  await tester.tap(find.text('Сохранить'));
  await tester.pumpAndSettle();
}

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
  await _details(tester);
  await tester.ensureVisible(find.byKey(ValueKey(key)));
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('экран открывается с содержимым заказа', (tester) async {
    await _pump(tester);

    // Полоса называет заказ, как на макете: вид и номер.
    expect(
      find.textContaining('Доставка № 44', findRichText: true),
      findsOneWidget,
    );
    // Блюда, адрес, телефон и комментарий — всё уже в полях: их правят, а
    // не набирают заново.
    // В чеке они строками сведений, в панели «Детали» — в полях.
    expect(find.text('Шашлык'), findsOneWidget);
    expect(find.text('Мир 3, дом 8'), findsOneWidget);
    expect(find.text('+993 65 123456'), findsOneWidget);
    expect(find.text('без лука'), findsOneWidget);

    await _details(tester);
    expect(find.widgetWithText(TextField, 'Мир 3, дом 8'), findsOneWidget);
    expect(find.widgetWithText(TextField, '65 123456'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'без лука'), findsOneWidget);
  });

  testWidgets('пока ничего не поправили, сохранять нечего', (tester) async {
    final box = await _pump(tester);

    await _save(tester);

    expect(box.seen, isEmpty);
  });

  testWidgets('новый адрес и телефон уходят одним запросом', (tester) async {
    final box = await _pump(tester);

    await _details(tester);
    await tester.enterText(
      find.byKey(const ValueKey('edit-address')),
      'Берзеньги, 12',
    );
    await tester.pumpAndSettle();
    await _save(tester);

    expect(box.seen, ['PATCH /orders/o1/details']);
    expect(box.bodies.single, {'deliveryAddress': 'Берзеньги, 12'});
  });

  testWidgets('стёртый комментарий уходит пустой строкой, а не пропадает', (
    tester,
  ) async {
    // Иначе коробка не отличит «сотри» от «не трогал».
    final box = await _pump(tester);

    await _details(tester);
    await tester.enterText(find.byKey(const ValueKey('edit-note')), '');
    await tester.pumpAndSettle();
    await _save(tester);

    expect(box.bodies.single, {'note': ''});
  });

  testWidgets('блюдо, которого кухня не видела, снимается молча', (
    tester,
  ) async {
    final box = await _pump(
      tester,
      order: _order(
        items: [
          _line(id: 'i1', name: 'Шашлык', status: 'PENDING'),
          _line(id: 'i2', name: 'Плов', status: 'PENDING'),
        ],
      ),
    );

    await _openLine(tester);
    await tester.tap(find.byTooltip('Снять').first);
    await tester.pumpAndSettle();
    // Сняли — но пока не сохранили, на коробке ничего не менялось.
    expect(box.seen, isEmpty);
    expect(find.text('Снимут'), findsOneWidget);

    await _save(tester);

    expect(box.seen, ['DELETE /orders/o1/items/i1']);
  });

  testWidgets('за блюдо с кухни спрашивают причину и кто платит', (
    tester,
  ) async {
    final box = await _pump(
      tester,
      order: _order(
        items: [
          _line(id: 'i1', name: 'Шашлык', status: 'SENT'),
          _line(id: 'i2', name: 'Плов', status: 'SENT'),
        ],
      ),
    );

    await _openLine(tester);
    await tester.tap(find.byTooltip('Снять').first);
    await tester.pumpAndSettle();

    expect(find.text('Снять «Шашлык» с заказа?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cancel-reason-TOO_SLOW')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cancel-write-off')));
    await tester.pumpAndSettle();

    // Причина видна на самой строке, пока её не сохранили.
    expect(find.text('Долго ждал'), findsOneWidget);
    await _save(tester);

    // Отмена, а не удаление: кухне уходит бумага с причиной, и в заказе
    // видно, что блюдо готовили, почему сняли и денег за него не взяли.
    expect(box.seen, ['POST /orders/o1/items/i1/cancel']);
    expect(box.bodies.single, {'chargeGuest': false, 'reason': 'TOO_SLOW'});
  });

  testWidgets('без причины блюдо с кухни не снимается', (tester) async {
    final box = await _pump(
      tester,
      order: _order(
        items: [
          _line(id: 'i1', name: 'Шашлык', status: 'SENT'),
          _line(id: 'i2', name: 'Плов', status: 'SENT'),
        ],
      ),
    );

    await _openLine(tester);
    await tester.tap(find.byTooltip('Снять').first);
    await tester.pumpAndSettle();

    // Кнопки есть, но нажать их нечем: причина — единственный след того,
    // что произошло, и писать её за кассира нельзя.
    for (final key in ['cancel-write-off', 'cancel-keep-charge']) {
      final button = tester.widget<DsButton>(find.byKey(ValueKey(key)));
      expect(button.onPressed, isNull, reason: key);
    }

    await tester.tap(find.byKey(const ValueKey('cancel-write-off')));
    await tester.pumpAndSettle();
    expect(find.text('Снять «Шашлык» с заказа?'), findsOneWidget);
    expect(box.seen, isEmpty);
  });

  testWidgets('«Другое» без слов не ответ, а с пояснением — уезжает', (
    tester,
  ) async {
    final box = await _pump(
      tester,
      order: _order(
        items: [
          _line(id: 'i1', name: 'Шашлык', status: 'COOKING'),
          _line(id: 'i2', name: 'Плов', status: 'SENT'),
        ],
      ),
    );

    await _openLine(tester);
    await tester.tap(find.byTooltip('Снять').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cancel-reason-OTHER')));
    await tester.pumpAndSettle();

    final empty = tester.widget<DsButton>(
      find.byKey(const ValueKey('cancel-keep-charge')),
    );
    expect(empty.onPressed, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('cancel-note')),
      'повар уронил',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cancel-keep-charge')));
    await tester.pumpAndSettle();
    await _save(tester);

    expect(box.seen, ['POST /orders/o1/items/i1/cancel']);
    expect(box.bodies.single, {
      'chargeGuest': true,
      'reason': 'OTHER',
      'note': 'повар уронил',
    });
  });

  testWidgets('отказ от вопроса оставляет блюдо в заказе', (tester) async {
    final box = await _pump(
      tester,
      order: _order(
        items: [
          _line(id: 'i1', name: 'Шашлык', status: 'SENT'),
          _line(id: 'i2', name: 'Плов', status: 'SENT'),
        ],
      ),
    );

    await _openLine(tester);
    await tester.tap(find.byTooltip('Снять').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();

    expect(find.text('Снимут'), findsNothing);
    await _save(tester);
    expect(box.seen, isEmpty);
  });

  testWidgets('последнее блюдо снять нельзя — пустого заказа не бывает', (
    tester,
  ) async {
    final box = await _pump(
      tester,
      order: _order(
        items: [_line(id: 'i1', name: 'Шашлык', status: 'PENDING')],
      ),
    );

    await _openLine(tester);
    await tester.tap(find.byTooltip('Снять').first);
    await tester.pumpAndSettle();
    await _save(tester);

    expect(box.seen, isEmpty);
    expect(
      find.text('В заказе должно остаться хотя бы одно блюдо'),
      findsOneWidget,
    );
  });

  testWidgets('порций становится меньше, а не больше, чем было', (
    tester,
  ) async {
    final box = await _pump(
      tester,
      order: _order(
        items: [_line(id: 'i1', name: 'Шашлык', quantity: 2, status: 'SENT')],
      ),
    );

    await _openLine(tester);
    await tester.tap(find.byIcon(Icons.remove).last);
    await tester.pumpAndSettle();
    await _save(tester);

    expect(box.seen, ['PATCH /orders/o1/items/i1']);
    expect(box.bodies.single, {'quantity': 1});
  });

  testWidgets('дописанное блюдо уходит добавкой, а не заменой', (tester) async {
    final box = await _pump(tester);

    await tester.tap(find.byType(MenuProductCard).first);
    await tester.pumpAndSettle();
    await _save(tester);

    expect(box.seen, ['POST /orders/o1/items/batch']);
  });

  testWidgets('дописанная порция видна с названием и надбавкой', (
    tester,
  ) async {
    final box = await _pump(tester, menuApi: _PizzaMenu());

    // У блюда порциями «+» открывает выбор порции.
    await tester.tap(find.byType(MenuProductCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Большая'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('В корзину'));
    await tester.pumpAndSettle();

    // Строка — с порцией и ценой 80 + 40, итог дописанного — тоже 120.
    expect(find.textContaining('Большая'), findsOneWidget);
    expect(find.text(Money.format(120)), findsOneWidget);
    expect(find.text(Money.addition(120)), findsOneWidget);

    // «+» у строки прибавляет ту же порцию.
    await tester.tap(
      find
          .descendant(
            of: find.byType(GlassQtyStepper),
            matching: find.byIcon(Icons.add),
          )
          .last,
    );
    await tester.pumpAndSettle();
    expect(find.text(Money.format(240)), findsOneWidget);

    await _save(tester);
    final sent = box.bodies.whereType<Map<String, dynamic>>().last;
    final items = (sent['items'] as List).cast<Map<String, dynamic>>();
    expect(items.single['variantId'], 'v-l');
    expect(items.single['quantity'], 2);
  });

  testWidgets('тип заказа меняется тут же, вместе с адресом', (tester) async {
    final box = await _pump(tester);

    await _details(tester);
    await tester.tap(find.text('С собой'));
    await tester.pumpAndSettle();
    await _save(tester);

    expect(box.seen, ['PATCH /orders/o1/type']);
    expect(box.bodies.single, {
      'orderType': 'TAKEAWAY',
      'deliveryAddress': 'Мир 3, дом 8',
    });
  });

  testWidgets('смена типа говорит, что будет со счётом', (tester) async {
    // Что будет с деньгами, кассир читает до «Сохранить», а не узнаёт после.
    await _pump(tester);

    await _details(tester);
    await tester.tap(find.text('С собой'));
    await tester.pumpAndSettle();

    expect(find.textContaining('уходит из счёта'), findsOneWidget);
    expect(find.textContaining('аннулируется'), findsOneWidget);
  });

  testWidgets('доставка без телефона — курьеру некому звонить', (tester) async {
    await _pump(
      tester,
      order: PosOrder.fromJson({
        'id': 'o1',
        'orderNumber': 44,
        'orderType': 'DELIVERY',
        'orderStatus': 'COOKING',
        'items': [_line(id: 'i1', name: 'Шашлык')],
        'total': '100.00',
        'deliveryAddress': 'Мир 3, дом 8',
        'createdAt': '2026-12-04T18:00:00.000Z',
      }),
    );

    await _details(tester);
    expect(find.textContaining('некому будет позвонить'), findsOneWidget);
  });

  testWidgets('у заказа в зале тип не переключают — зал держит стол', (
    tester,
  ) async {
    await _pump(tester, order: _order(orderType: 'DINE_IN'));

    expect(find.text('Тип заказа'), findsNothing);
  });

  testWidgets('без права отменять блюдо с кухни не снять', (tester) async {
    // Коробка спросит то же право; кнопка, отвечающая отказом, хуже той,
    // которой нет.
    await _pump(
      tester,
      order: _order(
        items: [_line(id: 'i1', name: 'Шашлык', status: 'SENT')],
      ),
      auth: _NoCancelCashier(),
    );

    await _openLine(tester);
    final remove = tester.widget<GlassPill>(
      find.ancestor(
        of: find.byTooltip('Снять'),
        matching: find.byType(GlassPill),
      ),
    );
    expect(remove.onPressed, isNull);
  });

  testWidgets('отказ коробки не стирает набранное — его можно повторить', (
    tester,
  ) async {
    await _pump(
      tester,
      order: _order(
        items: [
          _line(id: 'i1', name: 'Шашлык', status: 'PENDING'),
          _line(id: 'i2', name: 'Плов', status: 'PENDING'),
        ],
      ),
      refuse: 'Заказ закрыт',
    );

    await _openLine(tester);
    await tester.tap(find.byTooltip('Снять').first);
    await tester.pumpAndSettle();
    await _save(tester);

    expect(find.text('Снимут'), findsOneWidget);
    expect(find.textContaining('Заказ закрыт'), findsOneWidget);
    final save = tester.widget<GlassPrimaryButton>(
      find.ancestor(
        of: find.text('Сохранить'),
        matching: find.byType(GlassPrimaryButton),
      ),
    );
    expect(save.onPressed, isNotNull);
  });

  testWidgets('корзину кассы это не трогает', (tester) async {
    // Корзина одна и держит новый заказ. Блюда, дописанные в чужой заказ,
    // уехали бы вместе со следующим или затёрли бы набранное кассиром.
    await _pump(tester);
    final cart = tester.element(find.byType(OrderEditScreen)).read<CartBloc>();

    await tester.tap(find.byType(MenuProductCard).first);
    await tester.pumpAndSettle();

    expect(cart.state.items, isEmpty);
  });

  const withRegion = {
    'deliveryRegionId': 7,
    'deliveryRegion': 'Нур, школа 6',
    'deliveryFee': '25.50',
    'deliveryFeeToCafe': false,
  };

  testWidgets('доставке дают район — и уходит только он, без цены', (
    tester,
  ) async {
    _connectCouriers();
    final box = await _pump(
      tester,
      order: _order(extra: {'deliveryFeeToCafe': true}),
    );

    await _pickRegion(tester, 'region-7');
    await _details(tester);
    expect(find.byKey(const ValueKey('edit-delivery-price')), findsNothing);
    expect(find.byKey(const ValueKey('fee-to-cafe')), findsNothing);
    await _save(tester);

    expect(box.seen, ['PATCH /orders/o1/details']);
    expect(box.bodies.single, {'deliveryRegionId': 7});
  });

  testWidgets('сняли район — цена снова ресторана, а не тариф службы', (
    tester,
  ) async {
    _connectCouriers();
    final box = await _pump(tester, order: _order(extra: withRegion));
    // Район назван в чеке: в строке адреса и в строке цены поездки.
    expect(find.textContaining('Нур, школа 6'), findsWidgets);
    await _details(tester);
    expect(find.byKey(const ValueKey('edit-delivery-price')), findsNothing);

    await _pickRegion(tester, 'region-none');
    expect(find.byKey(const ValueKey('edit-delivery-price')), findsOneWidget);
    // Тариф службы остаётся на плитке района, но в поле цены его нет.
    expect(find.widgetWithText(TextField, '25.50'), findsNothing);
    await _save(tester);

    expect(box.bodies.single, {'deliveryRegionId': null});
  });

  testWidgets('без номера гостя заказ с районом не сохраняется', (
    tester,
  ) async {
    _connectCouriers();
    final box = await _pump(tester, order: _order(extra: withRegion));

    await _details(tester);
    await tester.enterText(find.byKey(const ValueKey('edit-phone')), '65');
    await tester.pumpAndSettle();
    await _save(tester);

    expect(box.seen, isEmpty);
    expect(
      find.text('Курьерской службе нужен полный номер телефона гостя'),
      findsOneWidget,
    );
  });

  testWidgets('у заказа с точкой на карте район не спрашивают', (tester) async {
    _connectCouriers();
    await _pump(tester, order: _order(extra: {'deliveryLat': 41.83}));

    await _details(tester);
    expect(find.byKey(const ValueKey('delivery-region')), findsNothing);
  });
}

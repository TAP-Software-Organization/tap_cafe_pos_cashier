import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/blocs/shift/shift_bloc.dart';
import 'package:tap_console/blocs/shift/shift_state.dart';
import 'package:tap_console/models/shift.dart';
import 'package:tap_console/blocs/tables_control/tables_control_bloc.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/menu_dish.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/licence_api_service.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/widgets/menu_cart_sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

const _latteUuid = '11111111-1111-4111-8111-111111111111';
const _tableId = '99999999-9999-4999-8999-999999999999';

/// The bloc prices a line by looking its dish up in the catalog, so a product
/// the registry has never heard of is refused before anything is sent.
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

/// Stands in for the server, and records what actually went out.
class _FakeOrdersApi implements OrdersApiService {
  _FakeOrdersApi({
    this.fails = false,
    this.refusedByLicence = false,
    this.quoted,
  });

  final bool fails;
  final bool refusedByLicence;
  Map<String, dynamic>? sent;

  /// What the server says the basket costs, or null for a till that cannot
  /// reach it — in which case the basket's own sum is all there is.
  final Map<String, dynamic>? quoted;

  @override
  Future<Map<String, dynamic>> quote(Map<String, dynamic> body) async {
    final answer = quoted;
    if (answer == null) throw Exception('Connection refused');
    return answer;
  }

  @override
  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> body) async {
    if (fails) throw Exception('Стол уже занят другим заказом');
    if (refusedByLicence) throw Exception(licenceExpiredCode);
    sent = body;
    return {'orderNumber': 12, 'orderStatus': 'OPEN'};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CashierAuth extends AuthProvider {
  _CashierAuth({this.canView = true});

  final bool canView;

  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000000',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [
      AppPermissions.ordersCreate,
      if (canView) AppPermissions.ordersView,
    ],
  );
}

/// A shift that is open, so the till will take an order at all.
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

Future<CartBloc> _pump(
  WidgetTester tester, {
  bool expanded = false,
  int lines = 0,
  bool withTable = false,
  AuthProvider? auth,
  OrdersApiService? api,
  String locale = 'ru',
}) async {
  LanguageProvider.instance.setLanguage(locale);
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final cart = CartBloc(
    ordersApiService: api ?? _FakeOrdersApi(),
    quoteDebounce: Duration.zero,
  );
  for (var i = 0; i < lines; i++) {
    cart.add(CartAddProduct(product: _latte(), quantity: 1));
  }
  if (withTable) {
    cart.add(const CartUpdateTableNumber('Стол 4', tableId: _tableId));
  }
  cart.add(CartUpdateIsExpanded(expanded));

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth ?? _CashierAuth(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<CartBloc>.value(value: cart),
          BlocProvider<ShiftBloc>(create: (_) => _OpenShift()),
          BlocProvider<TablesControlBloc>(create: (_) => TablesControlBloc()),
        ],
        child: MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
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
  return cart;
}

void main() {
  group('collapsed', () {
    testWidgets('an empty basket says so sideways and shows no orange', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text('Корзина пуста'), findsOneWidget);
      expect(find.byType(RotatedBox), findsOneWidget);
    });

    testWidgets('with dishes it counts them and rounds the total', (
      tester,
    ) async {
      await _pump(tester, lines: 2);

      expect(find.text('2 блюда'), findsOneWidget);
      expect(find.text('56'), findsOneWidget);
      expect(find.text('m'), findsOneWidget);
    });
  });

  group('expanded', () {
    testWidgets('the order details collapse into one row', (tester) async {
      // They used to be a permanent stack of six under the list: delivery
      // price, note, three order-type buttons, a table dropdown and an
      // address — on screen whether the order was a delivery or not.
      await _pump(tester, expanded: true, lines: 1);

      expect(find.text('Детали заказа'), findsOneWidget);
      expect(find.text('СПОСОБ ПОДАЧИ'), findsNothing);
      expect(find.text('Адрес доставки'), findsNothing);
    });

    testWidgets('the total sits on the button that sends it', (tester) async {
      await _pump(tester, expanded: true, lines: 2);

      expect(find.text('Итого'), findsOneWidget);
      expect(find.text('56.00 m'), findsOneWidget);
    });

    testWidgets('someone who cannot take orders gets no send button', (
      tester,
    ) async {
      final auth = AuthProvider();
      await _pump(tester, expanded: true, lines: 1, auth: auth);

      expect(find.text('Итого'), findsNothing);
    });
  });

  group('the details sheet', () {
    testWidgets('a dine-in order asks for a table, not an address', (
      tester,
    ) async {
      await _pump(tester, expanded: true, lines: 1);
      await tester.tap(find.text('Детали заказа'));
      await tester.pumpAndSettle();

      expect(find.text('ВЫБЕРИТЕ СТОЛ'), findsOneWidget);
      expect(find.text('АДРЕС ДОСТАВКИ'), findsNothing);
    });

    testWidgets('a delivery asks for a phone, an address and a price', (
      tester,
    ) async {
      // Цена поездки — не обязательная: пустое поле значит «как у филиала»,
      // и подсказка в нём говорит ровно это.
      await _pump(tester, expanded: true, lines: 1);
      await tester.tap(find.text('Детали заказа'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Доставка'));
      await tester.pumpAndSettle();

      expect(find.text('ТЕЛЕФОН'), findsOneWidget);
      expect(find.text('АДРЕС ДОСТАВКИ'), findsOneWidget);
      expect(find.text('ЦЕНА ДОСТАВКИ'), findsOneWidget);
      expect(find.text('Цена филиала'), findsOneWidget);
      expect(find.text('ВЫБЕРИТЕ СТОЛ'), findsNothing);
    });

    testWidgets('the row names what the order is still missing', (
      tester,
    ) async {
      // The send button goes grey on an incomplete order; without this the
      // cashier is left pressing a dead button and guessing.
      await _pump(tester, expanded: true, lines: 1);
      await tester.tap(find.text('Детали заказа'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Доставка'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Готово'));
      await tester.pumpAndSettle();

      expect(find.text('Укажите адрес и телефон'), findsOneWidget);
    });

    testWidgets('той же строкой, но по-английски — без русского союза', (
      tester,
    ) async {
      // Союз был зашит в код: английская касса писала «Please add address и
      // Phone». Видно это только с английским или туркменским языком, то
      // есть ровно там, куда русский разработчик не смотрит.
      await _pump(tester, expanded: true, lines: 1, locale: 'en');
      await tester.tap(find.text('Order details'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delivery'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.text('Please add address and phone'), findsOneWidget);
    });
  });

  group('sending', () {
    testWidgets('a receipt names the order by its number', (tester) async {
      final cart = await _pump(
        tester,
        expanded: true,
        lines: 2,
        withTable: true,
      );

      expect(cart.state.isValid, isTrue, reason: 'basket should be sendable');

      await tester.tap(find.text('Итого'));
      await tester.pumpAndSettle();

      expect(find.text('Заказ № 12 отправлен'), findsOneWidget);
      expect(find.text('Стол 4 · В зале'), findsOneWidget);
      // Two of the same dish are one line, not two.
      expect(find.text('Латте'), findsOneWidget);
      expect(find.text('2 ×'), findsOneWidget);
      expect(find.text('56.00'), findsOneWidget);
      expect(find.text('56.00 m'), findsOneWidget);
    });

    testWidgets('a failure says why instead of congratulating', (tester) async {
      // It used to open the "order created" dialog first and fire the request
      // after, so a rejected order still told the cashier it had worked.
      await _pump(
        tester,
        expanded: true,
        lines: 1,
        withTable: true,
        api: _FakeOrdersApi(fails: true),
      );

      await tester.tap(find.text('Итого'));
      await tester.pumpAndSettle();

      expect(find.text('Заказ № 12 отправлен'), findsNothing);
      expect(find.textContaining('Стол уже занят'), findsOneWidget);
    });

    testWidgets('a licence refusal says what to do, in the cashier\'s words', (
      tester,
    ) async {
      await _pump(
        tester,
        expanded: true,
        lines: 1,
        withTable: true,
        api: _FakeOrdersApi(refusedByLicence: true),
      );

      await tester.tap(find.text('Итого'));
      await tester.pumpAndSettle();

      expect(find.text('Заказ № 12 отправлен'), findsNothing);
      expect(find.textContaining(licenceExpiredCode), findsNothing);
      expect(
        find.text(
          'Новые заказы закрыты: срок лицензии истёк. Открытые заказы можно '
          'оплатить и закрыть. Проверьте дату на кассе. Свяжитесь с Zakazet.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('комментарий из шапки доезжает до заказа', (tester) async {
      // Комментарий пишут в двух местах: в шапке быстрого заказа и в
      // дравере «Детали заказа». Перед отправкой корзина переписывала его
      // текстом своего поля — а оно пустое, если кассир дравер не открывал.
      // Написанное в шапке стиралось, заказ уходил без комментария, и на
      // карточке его не было.
      final api = _FakeOrdersApi();
      final cart = await _pump(
        tester,
        expanded: true,
        lines: 1,
        withTable: true,
        api: api,
      );
      cart.add(const CartUpdateNote('без лука'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Итого'));
      await tester.pumpAndSettle();

      expect(api.sent, isNotNull);
      expect(api.sent!['note'], 'без лука');
    });

    testWidgets('написанное в шапке видно в корзине', (tester) async {
      // Строка деталей показывает комментарий, как только он появился, —
      // и этим же заменяет приглашение «Детали заказа».
      final cart = await _pump(tester, expanded: true, lines: 1);
      expect(find.text('Детали заказа'), findsOneWidget);

      cart.add(const CartUpdateNote('позвонить за десять минут'));
      await tester.pumpAndSettle();

      expect(find.text('«позвонить за десять минут»'), findsOneWidget);
      expect(find.text('Детали заказа'), findsNothing);
    });

    testWidgets('an incomplete order opens the details instead of sending', (
      tester,
    ) async {
      final api = _FakeOrdersApi();
      await _pump(tester, expanded: true, lines: 1, api: api);

      await tester.tap(find.text('Итого'));
      await tester.pumpAndSettle();

      expect(api.sent, isNull);
      expect(find.text('СПОСОБ ПОДАЧИ'), findsOneWidget);
    });

    testWidgets('whoever cannot see orders is not offered a way to them', (
      tester,
    ) async {
      await _pump(
        tester,
        expanded: true,
        lines: 1,
        withTable: true,
        auth: _CashierAuth(canView: false),
      );

      await tester.tap(find.text('Итого'));
      await tester.pumpAndSettle();

      expect(find.text('Заказ № 12 отправлен'), findsOneWidget);
      expect(find.text('Закрыть'), findsOneWidget);
    });
  });

  /// What the server took off, in front of the cashier before they send it.
  /// The basket used to add its own lines up, so a promotion only appeared
  /// once the order came back: the menu card said 22.40 and the basket 28.
  group('the trip on a delivery', () {
    /// Цену поездки назначает филиал: касса её не вводит и знать заранее не
    /// может — она приходит с ответом бокса на корзину. Строка заказа и есть
    /// то место, где её видно, иначе счёт больше блюд без объяснений.
    _FakeOrdersApi quotingDelivery() => _FakeOrdersApi(
      quoted: const {
        'subtotal': '28.00',
        'discountTotal': '0.00',
        'promotions': <dynamic>[],
        'serviceCharge': '0.00',
        'deliveryFee': '15.00',
        'total': '43.00',
      },
    );

    testWidgets('строка заказа называет цену поездки', (tester) async {
      final cart = await _pump(
        tester,
        expanded: true,
        lines: 1,
        api: quotingDelivery(),
      );
      cart.add(const CartUpdateOrderType(OrderType.delivery));
      cart.add(const CartUpdateCustomerPhone('+99363310313'));
      cart.add(const CartUpdateDeliveryAddress('Горогly 143'));
      await tester.pumpAndSettle();

      expect(find.text('Доставка · 63 310313 · 15.00 m'), findsOneWidget);
      // И на кнопке — сумма бокса, с поездкой внутри.
      expect(find.text('43.00 m'), findsOneWidget);
    });
  });

  group('the promotion on the basket', () {
    _FakeOrdersApi quoting() => _FakeOrdersApi(
      quoted: const {
        'subtotal': '56.00',
        'discountTotal': '11.20',
        'promotions': [
          {'nameSnapshot': '20% на кофе', 'discountAmount': '11.20'},
        ],
        'serviceCharge': '0.00',
        'deliveryFee': '0.00',
        'total': '44.80',
      },
    );

    testWidgets('names what came off and shows the server total', (
      tester,
    ) async {
      await _pump(tester, expanded: true, lines: 2, api: quoting());
      await tester.pumpAndSettle();

      // The breakdown reads as a bill does: what the dishes came to, what
      // came off and why.
      expect(find.text('Подытог'), findsOneWidget);
      expect(find.text('56.00 m'), findsOneWidget);
      expect(find.text('20% на кофе'), findsOneWidget);
      expect(find.text('-11.20 m'), findsOneWidget);
      // And the figure on the button the cashier presses is the server's.
      expect(find.text('44.80 m'), findsOneWidget);
    });

    testWidgets('says nothing about money nobody took off', (tester) async {
      await _pump(
        tester,
        expanded: true,
        lines: 2,
        api: _FakeOrdersApi(
          quoted: const {
            'subtotal': '56.00',
            'discountTotal': '0.00',
            'promotions': [],
            'serviceCharge': '0.00',
            'deliveryFee': '0.00',
            'total': '56.00',
          },
        ),
      );
      await tester.pumpAndSettle();

      // No row of zeroes above the one figure that matters.
      expect(find.text('Подытог'), findsNothing);
      expect(find.text('56.00 m'), findsOneWidget);
    });

    testWidgets('falls back to its own sum when the server is unreachable', (
      tester,
    ) async {
      await _pump(tester, expanded: true, lines: 2, api: _FakeOrdersApi());
      await tester.pumpAndSettle();

      expect(find.text('56.00 m'), findsOneWidget);
      expect(find.text('Подытог'), findsNothing);
    });
  });

  /// What the basket is one dish away from, and the saving when more than
  /// one offer landed.
  group('offers within reach', () {
    testWidgets('says how much more money earns the discount', (tester) async {
      await _pump(
        tester,
        expanded: true,
        lines: 2,
        api: _FakeOrdersApi(
          quoted: const {
            'subtotal': '56.00',
            'discountTotal': '0.00',
            'promotions': [],
            'nearly': [
              {
                'nameSnapshot': 'скидка 25 m',
                'shortfallAmount': '144.00',
                'minOrderAmount': '200.00',
              },
            ],
            'serviceCharge': '0.00',
            'deliveryFee': '0.00',
            'total': '56.00',
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Ещё 144.00 m'), findsOneWidget);
    });

    testWidgets('says how many more earn the free one', (tester) async {
      await _pump(
        tester,
        expanded: true,
        lines: 2,
        api: _FakeOrdersApi(
          quoted: const {
            'subtotal': '56.00',
            'discountTotal': '0.00',
            'promotions': [],
            'nearly': [
              {
                'nameSnapshot': 'Латте 2 + 1',
                'shortfallUnits': 1,
                'rewardUnits': 1,
              },
            ],
            'serviceCharge': '0.00',
            'deliveryFee': '0.00',
            'total': '56.00',
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('ещё 1'), findsOneWidget);
    });

    testWidgets('adds up the saving once two offers landed', (tester) async {
      await _pump(
        tester,
        expanded: true,
        lines: 2,
        api: _FakeOrdersApi(
          quoted: const {
            'subtotal': '56.00',
            'discountTotal': '16.80',
            'promotions': [
              {'nameSnapshot': '20% на кофе', 'discountAmount': '11.20'},
              {'nameSnapshot': 'Смузи 2 + 1', 'discountAmount': '5.60'},
            ],
            'nearly': [],
            'serviceCharge': '0.00',
            'deliveryFee': '0.00',
            'total': '39.20',
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Вы экономите'), findsOneWidget);
      expect(find.text('16.80 m'), findsOneWidget);
    });
  });
}

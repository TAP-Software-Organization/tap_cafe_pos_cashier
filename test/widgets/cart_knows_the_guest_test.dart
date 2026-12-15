import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/guest.dart';
import 'package:tap_console/models/guest_hit.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/customers_api_service.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/widgets/menu_cart_sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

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

/// Бокс, который кого-то знает. Записывает, о чём его спросили.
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

class _FakeOrdersApi implements OrdersApiService {
  @override
  Future<Map<String, dynamic>> quote(Map<String, dynamic> body) async =>
      throw Exception('Connection refused');

  @override
  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> body) async => {
    'orderNumber': 12,
    'orderStatus': 'OPEN',
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CashierAuth extends AuthProvider {
  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000000',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [AppPermissions.ordersCreate, AppPermissions.ordersView],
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
  required _FakeGuests guests,
}) async {
  CustomersApiService.instance = guests;
  addTearDown(() => CustomersApiService.instance = CustomersApiService());
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final cart = CartBloc(
    ordersApiService: _FakeOrdersApi(),
    quoteDebounce: Duration.zero,
  );
  cart.add(CartAddProduct(product: _latte(), quantity: 1));
  cart.add(const CartUpdateIsExpanded(true));

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>.value(value: _CashierAuth()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<CartBloc>.value(value: cart),
          BlocProvider<ShiftBloc>(create: (_) => _OpenShift()),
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

/// Открыть «Детали заказа» и выбрать способ подачи.
Future<void> _openDetails(WidgetTester tester, String serving) async {
  await tester.tap(find.text('Детали заказа').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(serving).last);
  await tester.pumpAndSettle();
}

void main() {
  final mergen = const GuestHit(
    phone: '+99365112233',
    name: 'Мерджен',
    address: 'Огузхан 7, кв 12',
    ordersHere: 4,
  );

  testWidgets('набранный номер поднимает знакомого гостя', (tester) async {
    final guests = _FakeGuests([mergen]);
    await _pump(tester, guests: guests);
    await _openDetails(tester, 'Доставка');

    await tester.enterText(
      find.widgetWithText(TextField, '## ######'),
      '65112',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    expect(find.text('Мерджен'), findsOneWidget);
    expect(find.textContaining('Огузхан 7, кв 12'), findsOneWidget);
    expect(find.text('4 заказа здесь'), findsOneWidget);
  });

  testWidgets('по двум цифрам бокс не беспокоим', (tester) async {
    final guests = _FakeGuests([mergen]);
    await _pump(tester, guests: guests);
    await _openDetails(tester, 'Доставка');

    await tester.enterText(find.widgetWithText(TextField, '## ######'), '65');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    expect(guests.asked, isEmpty);
    expect(find.text('Мерджен'), findsNothing);
  });

  testWidgets('выбор гостя заполняет имя, номер и адрес', (tester) async {
    final cart = await _pump(tester, guests: _FakeGuests([mergen]));
    await _openDetails(tester, 'Доставка');

    await tester.enterText(
      find.widgetWithText(TextField, '## ######'),
      '65112',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.text('Мерджен'));
    await tester.pumpAndSettle();

    expect(cart.state.customerName, 'Мерджен');
    expect(cart.state.customerPhone, '+99365112233');
    expect(cart.state.deliveryAddress, 'Огузхан 7, кв 12');
    // Подсказка уходит: гость выбран, список больше не нужен.
    expect(find.text('4 заказа здесь'), findsNothing);
  });

  testWidgets('гостя зала спрашивают тем же полем', (tester) async {
    final cart = await _pump(tester, guests: _FakeGuests([mergen]));
    await _openDetails(tester, 'В зале');

    await tester.enterText(
      find.widgetWithText(TextField, '## ######'),
      '65112',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.text('Мерджен'));
    await tester.pumpAndSettle();

    expect(cart.state.customerName, 'Мерджен');
    expect(cart.state.customerPhone, '+99365112233');
    // Адрес в зале не нужен и не подставляется.
    expect(cart.state.deliveryAddress, isNull);
  });

  testWidgets('смена способа подачи не забывает гостя', (tester) async {
    final cart = await _pump(tester, guests: _FakeGuests([mergen]));
    await _openDetails(tester, 'Доставка');

    await tester.enterText(
      find.widgetWithText(TextField, '## ######'),
      '65112',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.text('Мерджен'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('С собой').last);
    await tester.pumpAndSettle();

    expect(cart.state.customerPhone, '+99365112233');
    expect(cart.state.customerName, 'Мерджен');
  });
}

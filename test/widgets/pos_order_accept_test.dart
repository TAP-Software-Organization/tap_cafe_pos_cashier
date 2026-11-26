import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/courier.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/services/couriers_api_service.dart';
import 'package:tap_console/widgets/pos_order_card.dart';

/// An order the cafe has not answered yet — a delivery or a takeaway from the
/// app, a booking's food from the remote. The console had no way to answer
/// one at all: the provider method threw UnimplementedError and its only
/// caller was a card nothing rendered. So the lines stayed unaccepted, and the
/// kitchen leaves unaccepted lines off the pass.
class _Staff extends AuthProvider {
  _Staff({
    this.permissions = const [
      AppPermissions.ordersCreate,
      AppPermissions.paymentsCapture,
    ],
  });

  final List<String> permissions;

  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000000',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: permissions,
  );
}

class _SpyOrders extends OrderProvider {
  String? accepted;

  @override
  Future<void> acceptOrder(String orderId) async => accepted = orderId;
}

class _StubCouriers extends CouriersApiService {
  @override
  Future<List<Courier>> fetchCouriers({bool includeInactive = false}) async =>
      const [];

  @override
  Future<CourierDelivery> fetchForOrder(String orderId) async =>
      CourierDelivery(orderId: orderId);
}

PosOrder _order({String status = 'PENDING', String type = 'TAKEAWAY'}) =>
    PosOrder.fromJson({
      'id': 'o1',
      'orderNumber': 7,
      'orderType': type,
      'orderStatus': status,
      'total': '24.00',
      'subtotal': '24.00',
      'items': [
        {
          'id': 'i1',
          'itemType': 'DISH',
          'nameSnapshot': 'Latte',
          'quantity': 1,
          'unitPrice': '24.00',
          'totalPrice': '24.00',
          'status': 'PENDING',
          'extras': const [],
        },
      ],
    });

Future<_SpyOrders> _pump(
  WidgetTester tester,
  PosOrder order, {
  AuthProvider? auth,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final orders = _SpyOrders();
  final couriers = CouriersBloc(apiService: _StubCouriers());
  addTearDown(couriers.close);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        BlocProvider<CouriersBloc>.value(value: couriers),
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => auth ?? _Staff()),
        ChangeNotifierProvider<OrderProvider>.value(value: orders),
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
          body: SingleChildScrollView(child: PosOrderCard(order: order)),
        ),
      ),
    ),
  );
  await tester.pump();
  return orders;
}

void main() {
  testWidgets('an unanswered order can be answered', (tester) async {
    final orders = await _pump(tester, _order());

    expect(find.text('Принять'), findsOneWidget);

    await tester.tap(find.text('Принять'));
    await tester.pump();

    expect(orders.accepted, 'o1');
  });

  testWidgets('a delivery nobody took is answered the same way', (
    tester,
  ) async {
    await _pump(tester, _order(type: 'DELIVERY'));

    expect(find.text('Принять'), findsOneWidget);
  });

  testWidgets('an order already answered is not offered it again', (
    tester,
  ) async {
    await _pump(tester, _order(status: 'OPEN'));

    expect(find.text('Принять'), findsNothing);
  });

  testWidgets('is hidden from someone who may not take orders', (tester) async {
    await _pump(
      tester,
      _order(),
      auth: _Staff(permissions: const [AppPermissions.paymentsCapture]),
    );

    expect(find.text('Принять'), findsNothing);
  });
}

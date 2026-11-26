import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/models/courier.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/services/couriers_api_service.dart';
import 'package:tap_console/widgets/pos_order_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// Handing a takeaway bag over the counter — the one step of a to-go order
/// nobody could record. A ready bag sat on the kitchen's pass until the money
/// was counted, and a guest who paid on the way in was never marked as having
/// taken their food at all.
class _CounterStaff extends AuthProvider {
  _CounterStaff({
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

/// A delivery order renders the courier block inside the same action column,
/// and that block asks the server who is carrying it.
class _StubCouriers extends CouriersApiService {
  @override
  Future<List<Courier>> fetchCouriers({bool includeInactive = false}) async =>
      const [];

  @override
  Future<CourierDelivery> fetchForOrder(String orderId) async =>
      CourierDelivery(orderId: orderId);
}

class _SpyOrders extends OrderProvider {
  String? handedOverId;
  int calls = 0;

  @override
  Future<void> markOrderServed(String orderId) async {
    handedOverId = orderId;
    calls += 1;
  }
}

PosOrder _order({
  String orderType = 'TAKEAWAY',
  String status = 'READY',
  String? servedAt,
  String? sentAt,
}) => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 3,
  'tableId': orderType == 'DINE_IN'
      ? '10000000-0000-4000-8000-000000000001'
      : null,
  'orderType': orderType,
  'orderStatus': status,
  'servedAt': servedAt,
  'sentAt': sentAt,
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
      'status': 'SENT',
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
  tester.view.physicalSize = const Size(1280, 1400);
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
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => auth ?? _CounterStaff(),
        ),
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
  group('handing a takeaway order over', () {
    testWidgets('is offered on a to-go order', (tester) async {
      await _pump(tester, _order());

      expect(find.text('Выдать'), findsOneWidget);
    });

    /// The flow the status check used to break: at a counter the money comes
    /// first, which closes the order, and only then is the bag packed. If a
    /// paid order lost the button, the button would never be pressed.
    testWidgets('is still offered after the guest has paid', (tester) async {
      await _pump(tester, _order(status: 'CLOSED'));

      expect(find.text('Выдать'), findsOneWidget);
    });

    testWidgets('tells the server which order went over the counter', (
      tester,
    ) async {
      final orders = await _pump(tester, _order());

      await tester.tap(find.text('Выдать'));
      await tester.pump();

      expect(orders.handedOverId, 'o1');
    });

    testWidgets('says so, and goes quiet, once it is recorded', (tester) async {
      final orders = await _pump(
        tester,
        _order(servedAt: '2026-10-09T12:00:00.000Z'),
      );

      expect(find.text('Выдан'), findsOneWidget);
      expect(find.text('Выдать'), findsNothing);

      await tester.tap(find.text('Выдан'));
      await tester.pump();

      expect(orders.calls, 0);
    });

    /// Paid for and handed over is the end of a to-go order: it drops back to
    /// the bare card every other closed order gets.
    testWidgets('leaves nothing on a paid order already handed over', (
      tester,
    ) async {
      await _pump(
        tester,
        _order(status: 'CLOSED', servedAt: '2026-10-09T12:00:00.000Z'),
      );

      expect(find.text('Выдать'), findsNothing);
      expect(find.text('Выдан'), findsNothing);
    });

    testWidgets('is not on a table order — that is the waiter to serve', (
      tester,
    ) async {
      await _pump(tester, _order(orderType: 'DINE_IN', status: 'OPEN'));

      expect(find.text('Выдать'), findsNothing);
    });

    testWidgets('is not on a delivery — that is the courier to hand over', (
      tester,
    ) async {
      await _pump(tester, _order(orderType: 'DELIVERY', status: 'OPEN'));

      expect(find.text('Выдать'), findsNothing);
    });

    testWidgets('has nothing to offer on a cancelled order', (tester) async {
      await _pump(tester, _order(status: 'CANCELLED'));

      expect(find.text('Выдать'), findsNothing);
    });

    testWidgets('is hidden from someone who may not take orders', (
      tester,
    ) async {
      await _pump(
        tester,
        _order(),
        auth: _CounterStaff(
          permissions: const [AppPermissions.paymentsCapture],
        ),
      );

      expect(find.text('Выдать'), findsNothing);
    });
  });
}

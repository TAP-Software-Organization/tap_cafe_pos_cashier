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

/// Копия чека закрытого заказа и «Разделить заказ» на карточке кассы.
class _Cashier extends AuthProvider {
  @override
  AuthUser? get user => const AuthUser(
    id: 'u1',
    phone: '+99312000000',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [
      AppPermissions.ordersCreate,
      AppPermissions.paymentsCapture,
      AppPermissions.paymentsVoid,
    ],
  );
}

class _StubCouriers extends CouriersApiService {
  @override
  Future<List<Courier>> fetchCouriers({bool includeInactive = false}) async =>
      const [];

  @override
  Future<CourierDelivery> fetchForOrder(String orderId) async =>
      CourierDelivery(orderId: orderId);
}

class _SpyOrders extends OrderProvider {
  _SpyOrders({this.billFails});

  final String? billFails;
  String? billedId;
  List<({String itemId, int quantity})>? billLines;

  @override
  Future<void> requestBill(
    String orderId, {
    List<({String itemId, int quantity})>? lines,
  }) async {
    if (billFails != null) {
      throw Exception('Failed to print the bill: $billFails');
    }
    billedId = orderId;
    billLines = lines;
  }
}

PosOrder _order({
  String orderType = 'DINE_IN',
  String status = 'SERVED',
  int quantity = 2,
  String amountPaid = '0.00',
  bool handedOver = true,
}) => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 3,
  'tableId': orderType == 'DINE_IN'
      ? '10000000-0000-4000-8000-000000000001'
      : null,
  'orderType': orderType,
  'orderStatus': status,
  'servedAt': handedOver ? '2026-12-06T12:00:00.000Z' : null,
  'total': '${24 * quantity}.00',
  'subtotal': '${24 * quantity}.00',
  'amountPaid': amountPaid,
  'items': [
    {
      'id': 'i1',
      'itemType': 'DISH',
      'nameSnapshot': 'Latte',
      'quantity': quantity,
      'unitPrice': '24.00',
      'totalPrice': '${24 * quantity}.00',
      'status': 'SERVED',
      'extras': const [],
    },
  ],
});

Future<_SpyOrders> _pump(
  WidgetTester tester,
  PosOrder order, {
  String? billFails,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final orders = _SpyOrders(billFails: billFails);
  final couriers = CouriersBloc(apiService: _StubCouriers());
  addTearDown(couriers.close);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        BlocProvider<CouriersBloc>.value(value: couriers),
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Cashier()),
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

final _reprint = find.byKey(const ValueKey('order-reprint-closed'));
final _split = find.byKey(const ValueKey('order-split'));

final _voidPayment = find.byKey(const ValueKey('order-void-payment'));

void main() {
  group('voiding a payment', () {
    testWidgets('is offered on a paid order', (tester) async {
      await _pump(tester, _order(status: 'CLOSED', amountPaid: '48.00'));

      expect(_voidPayment, findsOneWidget);
    });

    testWidgets('is offered on a part-paid live order', (tester) async {
      await _pump(tester, _order(amountPaid: '10.00'));

      expect(_voidPayment, findsOneWidget);
    });

    testWidgets('is not offered with no money on the order', (tester) async {
      await _pump(tester, _order());

      expect(_voidPayment, findsNothing);
    });

    testWidgets('is not offered on a delivery', (tester) async {
      await _pump(
        tester,
        _order(orderType: 'DELIVERY', status: 'CLOSED', amountPaid: '48.00'),
      );

      expect(_voidPayment, findsNothing);
    });
  });

  group('the receipt of a closed order', () {
    testWidgets('can be printed again, for the whole order', (tester) async {
      final orders = await _pump(tester, _order(status: 'CLOSED'));

      expect(find.text('Напечатать чек'), findsOneWidget);
      await tester.tap(_reprint);
      await tester.pump();

      expect(orders.billedId, 'o1');
      expect(orders.billLines, isNull);
      expect(find.text('Чек отправлен на печать'), findsOneWidget);
    });

    testWidgets('is offered on a closed delivery too', (tester) async {
      await _pump(tester, _order(orderType: 'DELIVERY', status: 'CLOSED'));

      expect(_reprint, findsOneWidget);
    });

    testWidgets('an old box says "already closed" — ask to update it', (
      tester,
    ) async {
      await _pump(
        tester,
        _order(status: 'CLOSED'),
        billFails: 'Order is already closed',
      );

      await tester.tap(_reprint);
      await tester.pump();

      expect(
        find.text('Обновите бокс, чтобы печатать чек закрытого заказа'),
        findsOneWidget,
      );
    });

    testWidgets('a closed takeaway still waiting for handover offers no '
        'second bill or payment', (tester) async {
      await _pump(
        tester,
        _order(orderType: 'TAKEAWAY', status: 'CLOSED', handedOver: false),
      );

      expect(find.text('Выдать'), findsOneWidget);
      expect(find.text('Оплатить'), findsNothing);
      expect(_reprint, findsOneWidget);
    });

    testWidgets('is not on a live order', (tester) async {
      await _pump(tester, _order());

      expect(_reprint, findsNothing);
    });
  });

  group('splitting an order', () {
    testWidgets('is offered on a live table order', (tester) async {
      await _pump(tester, _order());

      expect(_split, findsOneWidget);
    });

    testWidgets('opens the picker', (tester) async {
      await _pump(tester, _order());

      await tester.ensureVisible(_split);
      await tester.tap(_split);
      await tester.pumpAndSettle();

      expect(find.text('Вынести в новый заказ'), findsOneWidget);
    });

    testWidgets('is not offered with a single dish', (tester) async {
      await _pump(tester, _order(quantity: 1));

      expect(_split, findsNothing);
    });

    testWidgets('is not offered once money is on the order', (tester) async {
      await _pump(tester, _order(amountPaid: '10.00'));

      expect(_split, findsNothing);
    });

    testWidgets('is not offered on a delivery', (tester) async {
      await _pump(tester, _order(orderType: 'DELIVERY'));

      expect(_split, findsNothing);
    });

    testWidgets('is not offered on a closed order', (tester) async {
      await _pump(tester, _order(status: 'CLOSED'));

      expect(_split, findsNothing);
    });
  });
}

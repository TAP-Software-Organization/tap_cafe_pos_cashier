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
import 'package:tap_console/widgets/order_courier_block.dart';
import 'package:tap_console/widgets/pos_order_card.dart';

/// A courier could be sent for food nobody had started cooking — the server
/// now refuses it, and the card should not offer it either.
class _Auth extends AuthProvider {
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
      AppPermissions.deliveryAssign,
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

PosOrder _delivery({String status = 'OPEN', String? sentAt}) =>
    PosOrder.fromJson({
      'id': 'o1',
      'orderNumber': 7,
      'orderType': 'DELIVERY',
      'orderStatus': status,
      'sentAt': sentAt,
      'deliveryAddress': 'Oguzhan 12',
      'total': '34.00',
      'subtotal': '24.00',
      'deliveryFee': '10.00',
      'items': [
        {
          'id': 'i1',
          'itemType': 'DISH',
          'nameSnapshot': 'Kebab',
          'quantity': 1,
          'unitPrice': '24.00',
          'totalPrice': '24.00',
          'status': 'SENT',
          'extras': const [],
        },
      ],
    });

Future<void> _pump(WidgetTester tester, PosOrder order) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final couriers = CouriersBloc(apiService: _StubCouriers());
  addTearDown(couriers.close);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        BlocProvider<CouriersBloc>.value(value: couriers),
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Auth()),
        ChangeNotifierProvider<OrderProvider>(create: (_) => OrderProvider()),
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
}

void main() {
  testWidgets('no courier to name until the kitchen has the order', (
    tester,
  ) async {
    await _pump(tester, _delivery());

    expect(find.byType(OrderCourierBlock), findsNothing);
  });

  testWidgets('once it is cooking, the run can be given out', (tester) async {
    await _pump(
      tester,
      _delivery(status: 'SENT_TO_KITCHEN', sentAt: '2026-10-09T12:00:00.000Z'),
    );

    expect(find.byType(OrderCourierBlock), findsOneWidget);
  });
}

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
import 'package:tap_console/widgets/bill_picker_drawer.dart';
import 'package:tap_console/widgets/pos_order_card.dart';

/// Printing a bill for food that has not reached the table yet. The guest is
/// the one who finds out, and they ask the cashier about it.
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
    permissions: [AppPermissions.paymentsCapture],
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

Map<String, dynamic> _line(
  String id, {
  required bool served,
  String status = 'SENT',
}) => {
  'id': id,
  'itemType': 'DISH',
  'nameSnapshot': 'Latte',
  'quantity': 1,
  'unitPrice': '10.00',
  'totalPrice': '10.00',
  'status': status,
  'served': served,
  'extras': const [],
};

PosOrder _order(List<Map<String, dynamic>> items) => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 3,
  'tableId': '10000000-0000-4000-8000-000000000001',
  'orderType': 'DINE_IN',
  'orderStatus': 'READY',
  'total': '20.00',
  'subtotal': '20.00',
  'items': items,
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
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Cashier()),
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
  testWidgets('asks first when a dish has not gone out', (tester) async {
    await _pump(
      tester,
      _order([_line('i1', served: true), _line('i2', served: false)]),
    );

    expect(find.text('Запросить счет'), findsOneWidget);
    await tester.tap(find.text('Запросить счет'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Не всё отдано гостю'), findsOneWidget);
  });

  testWidgets('prints without a word when everything has', (tester) async {
    await _pump(
      tester,
      _order([_line('i1', served: true), _line('i2', served: true)]),
    );

    await tester.tap(find.text('Запросить счет'));
    await tester.pumpAndSettle();

    expect(find.text('Не всё отдано гостю'), findsNothing);
  });

  /// A refused dish is not being charged for, so it is not waiting to go out.
  testWidgets('a refused dish is not something still to carry', (tester) async {
    await _pump(
      tester,
      _order([
        _line('i1', served: true),
        _line('i2', served: false, status: 'CANCELLED'),
      ]),
    );

    await tester.tap(find.text('Запросить счет'));
    await tester.pumpAndSettle();

    expect(find.text('Не всё отдано гостю'), findsNothing);
  });

  /// Saying no has to mean no: the cashier pressed it because the guest is
  /// still waiting for a dish.
  testWidgets('saying no leaves the bill unprinted', (tester) async {
    await _pump(
      tester,
      _order([_line('i1', served: true), _line('i2', served: false)]),
    );

    await tester.tap(find.text('Запросить счет'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Отмена'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(BillPickerDrawer), findsNothing);
  });

  testWidgets('saying yes opens the bill', (tester) async {
    await _pump(
      tester,
      _order([_line('i1', served: true), _line('i2', served: false)]),
    );

    await tester.tap(find.text('Запросить счет'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      if (t.data != null) debugPrint('КНОПКА/ТЕКСТ: ${t.data}');
    }
    await tester.tap(find.text('Печатать'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(BillPickerDrawer), findsOneWidget);
  });
}

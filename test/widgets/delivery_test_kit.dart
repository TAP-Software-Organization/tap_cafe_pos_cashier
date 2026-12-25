import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/blocs/couriers/couriers_event.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/courier.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/models/paginated_orders.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/services/couriers_api_service.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/widgets/ds/ds.dart';

/// Shared by the delivery-stage widget tests and the preview: a delivery
/// order the way the box sends it, a run, and a card wired to fakes.

const merdan = Courier(
  id: 'c1',
  phone: '+99365000001',
  name: 'Merdan',
  vehicle: CourierVehicle.bike,
  isActive: true,
  isOnline: true,
  isAvailable: true,
);

const aman = Courier(
  id: 'c2',
  phone: '+99365000002',
  name: 'Aman',
  vehicle: CourierVehicle.car,
  isActive: true,
  isOnline: true,
  isAvailable: true,
);

/// A cash delivery of 135.00: 120.00 of food and 15.00 delivery fee, so the
/// courier owes the cafe 120.00 at pickup. [withCourierFields] false is a box
/// older than the courier-prepay change, which sends neither courier field.
/// [inTheKitchen] false is the order as the box answers the accept: OPEN,
/// lines taken, sentAt not stamped yet.
PosOrder deliveryOrder({
  String id = 'o1',
  int number = 7,
  String status = 'READY',
  double paid = 0,
  String? paymentMethod,
  bool withCourierFields = true,
  double total = 135,
  double fee = 15,
  String? cancelledReason,
  bool inTheKitchen = true,
}) {
  // The box's rule: a card order owes nothing from the courier, paid or not.
  final due = paymentMethod == 'CARD' ? 0.0 : total - fee;
  final left = (due - paid) < 0 ? 0.0 : due - paid;
  return PosOrder.fromJson({
    'id': id,
    'orderNumber': number,
    'orderType': 'DELIVERY',
    'orderStatus': status,
    'sentAt': inTheKitchen ? '2026-10-17T11:00:00.000Z' : null,
    'billRequestedAt': '2026-10-17T11:20:00.000Z',
    'updatedAt': '2026-10-17T11:40:00.000Z',
    'deliveryAddress': 'Oguzhan 12, kw. 4',
    'customerName': 'Aýna',
    'total': total.toStringAsFixed(2),
    'subtotal': (total - fee).toStringAsFixed(2),
    'deliveryFee': fee.toStringAsFixed(2),
    'amountPaid': paid.toStringAsFixed(2),
    'cancelledReason': ?cancelledReason,
    'paymentMethod': ?paymentMethod,
    if (withCourierFields) ...{
      'courierDue': due.toStringAsFixed(2),
      'courierDueLeft': left.toStringAsFixed(2),
    },
    'items': [
      {
        'id': 'i1',
        'itemType': 'DISH',
        'nameSnapshot': 'Kebab',
        'quantity': 2,
        'billedQuantity': 2,
        'unitPrice': '45.00',
        'totalPrice': '90.00',
        'status': 'SENT',
        'served': false,
        'lockedAt': '2026-10-17T11:00:00.000Z',
        'extras': const [],
      },
      {
        'id': 'i2',
        'itemType': 'DISH',
        'nameSnapshot': 'Lavash',
        'quantity': 1,
        'billedQuantity': 1,
        'unitPrice': '30.00',
        'totalPrice': '30.00',
        'status': 'SENT',
        'served': false,
        'lockedAt': '2026-10-17T11:00:00.000Z',
        'extras': const [],
      },
    ],
  });
}

CourierDelivery run(
  DeliveryRunStatus? status, {
  String orderId = 'o1',
  Courier? courier = merdan,
  String? failReason,
  DateTime? pickedUpAt,
  DateTime? deliveredAt,
  DateTime? failedAt,
}) => CourierDelivery(
  orderId: orderId,
  status: status,
  courier: status == null ? null : courier,
  failReason: failReason,
  pickedUpAt: pickedUpAt,
  deliveredAt: deliveredAt,
  failedAt: failedAt,
);

class TestCashier extends AuthProvider {
  TestCashier(this.permissions);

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

const fullCashier = [
  AppPermissions.ordersCreate,
  AppPermissions.ordersCancel,
  AppPermissions.paymentsCapture,
  AppPermissions.deliveryAssign,
];

/// The box's order endpoints as the delivery card uses them: records the
/// money calls, and can be told to refuse.
class FakeOrdersApi implements OrdersApiService {
  final List<({String orderId, double amount, String type, double? given})>
  payments = [];
  final List<({String orderId, bool cancel})> returns = [];
  final List<String> delivered = [];
  Object? failWith;

  /// Перечитывание списка ждёт, пока тест его отпустит.
  Completer<void>? fetchGate;

  @override
  Future<void> payOrder({
    required String orderId,
    required double amount,
    String type = 'CASH',
    double? givenAmount,
    String? cardLastFour,
  }) async {
    if (failWith != null) throw failWith!;
    payments.add((
      orderId: orderId,
      amount: amount,
      type: type,
      given: givenAmount,
    ));
  }

  @override
  Future<void> courierReturned({
    required String orderId,
    bool cancel = true,
    bool notTaken = false,
  }) async {
    if (failWith != null) throw failWith!;
    returns.add((orderId: orderId, cancel: cancel));
    if (notTaken) notTakenOrders.add(orderId);
  }

  /// Orders the till said the guest did not take.
  final List<String> notTakenOrders = [];

  /// Заказы «с собой», которые касса отметила выданными.
  final List<String> served = [];

  @override
  Future<void> markOrderServed({required String orderId}) async {
    if (failWith != null) throw failWith!;
    served.add(orderId);
  }

  /// Заказы, по которым касса просила напечатать счёт или копию чека.
  final List<String> bills = [];

  @override
  Future<void> requestBill({
    required String orderId,
    List<({String itemId, int quantity})>? lines,
    String? printerId,
  }) async {
    if (failWith != null) throw failWith!;
    bills.add(orderId);
  }

  @override
  Future<void> markDelivered({required String orderId}) async {
    if (failWith != null) throw failWith!;
    delivered.add(orderId);
  }

  @override
  Future<PaginatedOrders> fetchOrders({
    int page = 1,
    int limit = 25,
    String? status,
    String? tableId,
    String? search,
    String? orderType,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool settledToday = false,
  }) async {
    await fetchGate?.future;
    return PaginatedOrders.empty;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCouriersApi extends CouriersApiService {
  FakeCouriersApi(this.runs, {this.roster = const [merdan, aman]});

  final Map<String, CourierDelivery> runs;
  final List<Courier> roster;
  final List<({String orderId, String courierId})> assigned = [];

  @override
  Future<List<Courier>> fetchCouriers({bool includeInactive = false}) async =>
      roster;

  @override
  Future<CourierDelivery> fetchForOrder(String orderId) async =>
      runs[orderId] ?? CourierDelivery(orderId: orderId);

  @override
  Future<CourierDelivery> assign({
    required String orderId,
    required String courierId,
  }) async {
    assigned.add((orderId: orderId, courierId: courierId));
    final courier = roster.firstWhere((c) => c.id == courierId);
    return CourierDelivery(
      orderId: orderId,
      status: DeliveryRunStatus.pendingAcceptance,
      courier: courier,
    );
  }
}

/// Everything a delivery card needs around it, wired to fakes.
class DeliveryHarness {
  DeliveryHarness({
    Map<String, CourierDelivery> runs = const {},
    List<String> permissions = fullCashier,
  }) : ordersApi = FakeOrdersApi(),
       couriersApi = FakeCouriersApi({...runs}),
       auth = TestCashier(permissions) {
    orders = OrderProvider(ordersApiService: ordersApi);
    couriers = CouriersBloc(apiService: couriersApi);
  }

  final FakeOrdersApi ordersApi;
  final FakeCouriersApi couriersApi;
  final TestCashier auth;
  late final OrderProvider orders;
  late final CouriersBloc couriers;

  Widget wrap(Widget child, {String lang = 'ru'}) {
    LanguageProvider.instance.setLanguage(lang);
    final locale = Locale(lang == 'tm' ? 'tk' : lang);
    return MultiProvider(
      providers: [
        BlocProvider<CouriersBloc>.value(value: couriers),
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<OrderProvider>.value(value: orders),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          backgroundColor: AppColors.backgroundDefault,
          body: child,
        ),
      ),
    );
  }

  /// Loads the roster into the bloc, so a picker has someone to offer.
  Future<void> loadRoster(WidgetTester tester) async {
    couriers.add(const CouriersFetchAll());
    await tester.pump();
  }
}

/// Окно курьера: отметить курьера строкой и нажать «Назначить».
///
/// Одним касанием строки курьера не назначают: до отметки «Назначить»
/// закрыта, после — называет того, кто отмечен.
Future<void> pickCourierInWindow(WidgetTester tester, Courier courier) async {
  final confirm = find.byKey(const ValueKey('courier-pick-confirm'));
  expect(tester.widget<GlassPrimaryButton>(confirm).onPressed, isNull);

  final row = find.byKey(ValueKey('courier-pick-${courier.id}'));
  await tester.ensureVisible(row);
  await tester.tap(row);
  await tester.pumpAndSettle();

  expect(tester.widget<GlassPrimaryButton>(confirm).sub, courier.name);
  await tester.tap(confirm);
  await tester.pumpAndSettle();
}

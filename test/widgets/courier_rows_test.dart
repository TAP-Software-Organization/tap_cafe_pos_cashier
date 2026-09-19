import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/blocs/couriers/couriers_event.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/courier.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/staff_control/courier_row.dart';
import 'package:tap_console/services/couriers_api_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/order_courier_block.dart';

Courier _courier({
  String id = 'c1',
  bool isActive = true,
  int activeDeliveries = 0,
}) => Courier(
  id: id,
  userId: 'u1',
  phone: '+99365000001',
  name: 'Merdan',
  vehicleType: CourierVehicle.bike,
  isActive: isActive,
  isAvailable: activeDeliveries == 0,
  activeDeliveries: activeDeliveries,
);

CourierDelivery _run(DeliveryRunStatus status, {String orderId = 'o1'}) =>
    CourierDelivery(
      id: 'd1',
      orderId: orderId,
      status: status,
      assignedAt: DateTime(2026, 9, 19),
      courier: _courier(),
    );

/// Hands the bloc whatever the test set up, and never writes.
class _StubApi extends CouriersApiService {
  _StubApi({this.couriers = const [], this.deliveries = const []});

  final List<Courier> couriers;
  final List<CourierDelivery> deliveries;

  @override
  Future<List<Courier>> fetchCouriers({bool includeInactive = true}) async =>
      couriers;

  @override
  Future<List<CourierDelivery>> fetchDeliveries() async => deliveries;

  @override
  Future<List<DeliveryOrderBrief>> fetchUnassigned() async => const [];
}

/// A signed-in user carrying exactly these permissions.
class _Auth extends AuthProvider {
  _Auth(this.permissions);

  final List<String> permissions;

  @override
  AuthUser? get user => AuthUser(
    id: 'u-me',
    phone: '+99361200010',
    username: 'Owner',
    roleId: 'r1',
    roleName: 'COMPANY_OWNER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: permissions,
  );
}

Future<CouriersBloc> _pump(
  WidgetTester tester,
  Widget child, {
  _StubApi? api,
  List<String> permissions = const ['delivery.assign', 'delivery.update_status'],
}) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final bloc = CouriersBloc(apiService: api ?? _StubApi());
  addTearDown(bloc.close);
  if (api != null) {
    bloc.add(const CouriersFetchAll());
    await bloc.stream.firstWhere((state) => !state.isLoading);
  }

  LanguageProvider.instance.setLanguage('en');
  final auth = _Auth(permissions);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        BlocProvider<CouriersBloc>.value(value: bloc),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return bloc;
}

void main() {
  group('a courier in the staff list', () {
    testWidgets('reads as free when nothing is out with them', (tester) async {
      await _pump(tester, CourierRow(courier: _courier(), canManage: true));
      expect(find.text('Free'), findsOneWidget);
    });

    testWidgets('says how many runs they are on', (tester) async {
      await _pump(
        tester,
        CourierRow(courier: _courier(activeDeliveries: 2), canManage: true),
      );
      expect(find.text('On 2 runs'), findsOneWidget);
    });

    testWidgets('cannot be let go while still out', (tester) async {
      await _pump(
        tester,
        CourierRow(courier: _courier(activeDeliveries: 1), canManage: true),
      );

      final button = tester.widget<DsButton>(
        find.widgetWithText(DsButton, 'Delete'),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('hides the switch and delete from someone who only assigns', (
      tester,
    ) async {
      await _pump(tester, CourierRow(courier: _courier(), canManage: false));

      expect(find.byType(DsSwitch), findsNothing);
      expect(find.widgetWithText(DsButton, 'Delete'), findsNothing);
      expect(find.text('Merdan'), findsOneWidget);
    });
  });

  group('the courier block on an order card', () {
    testWidgets('an order nobody carries offers to hand it over', (
      tester,
    ) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(couriers: [_courier()]),
      );

      expect(find.text('Waiting for a courier'), findsOneWidget);
      expect(find.widgetWithText(DsButton, 'Assign'), findsOneWidget);
    });

    testWidgets('an assigned order names the courier and offers pickup', (
      tester,
    ) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(deliveries: [_run(DeliveryRunStatus.assigned)]),
      );

      expect(find.text('Merdan'), findsOneWidget);
      expect(find.text('Assigned'), findsOneWidget);
      expect(find.widgetWithText(DsButton, 'Picked up'), findsOneWidget);
      // Still at the counter, so it can change hands.
      expect(
        find.widgetWithText(DsButton, 'Hand to someone else'),
        findsOneWidget,
      );
    });

    testWidgets('a run on the way can only arrive or fail', (tester) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(deliveries: [_run(DeliveryRunStatus.pickedUp)]),
      );

      expect(find.widgetWithText(DsButton, 'Delivered'), findsOneWidget);
      expect(find.widgetWithText(DsButton, 'Did not arrive'), findsOneWidget);
      expect(find.widgetWithText(DsButton, 'Picked up'), findsNothing);
      // Out of reach of the counter — it cannot change hands now.
      expect(
        find.widgetWithText(DsButton, 'Hand to someone else'),
        findsNothing,
      );
    });

    testWidgets('an arrived run offers nothing to press', (tester) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(deliveries: [_run(DeliveryRunStatus.delivered)]),
      );

      expect(find.text('Delivered'), findsOneWidget); // the badge, not a button
      expect(find.byType(DsButton), findsNothing);
    });

    testWidgets('a failed run can go out again', (tester) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(deliveries: [_run(DeliveryRunStatus.failed)]),
      );

      expect(find.text('Not delivered'), findsOneWidget);
      expect(find.widgetWithText(DsButton, 'Assign'), findsOneWidget);
    });

    testWidgets('another order runs do not leak onto this card', (
      tester,
    ) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(
          deliveries: [_run(DeliveryRunStatus.pickedUp, orderId: 'other')],
        ),
      );

      expect(find.text('Waiting for a courier'), findsOneWidget);
      expect(find.text('Merdan'), findsNothing);
    });

    testWidgets('someone with no delivery rights sees no block at all', (
      tester,
    ) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(deliveries: [_run(DeliveryRunStatus.assigned)]),
        permissions: const ['orders.view'],
      );

      expect(find.byType(DsButton), findsNothing);
      expect(find.text('Merdan'), findsNothing);
    });
  });
}

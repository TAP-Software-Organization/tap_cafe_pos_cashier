import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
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
import 'package:tap_console/widgets/order_delivery_panel.dart';

Courier _courier({
  bool isOnline = true,
  bool isAvailable = true,
  bool isActive = true,
}) => Courier(
  id: 'c1',
  phone: '+99365000001',
  name: 'Merdan',
  vehicle: CourierVehicle.bike,
  isActive: isActive,
  isOnline: isOnline,
  isAvailable: isAvailable,
);

/// Serves one order's delivery leg, whatever the test set up.
class _StubApi extends CouriersApiService {
  _StubApi({this.couriers = const [], this.delivery});

  final List<Courier> couriers;
  final CourierDelivery? delivery;

  @override
  Future<List<Courier>> fetchCouriers({bool includeInactive = false}) async =>
      couriers;

  @override
  Future<CourierDelivery> fetchForOrder(String orderId) async =>
      delivery ?? CourierDelivery(orderId: orderId);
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

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  _StubApi? api,
  List<String> permissions = const ['delivery.assign'],
}) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final bloc = CouriersBloc(apiService: api ?? _StubApi());
  addTearDown(bloc.close);

  LanguageProvider.instance.setLanguage('en');

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>.value(value: _Auth(permissions)),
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
}

void main() {
  group('a courier in the staff list', () {
    testWidgets('says they are free when their app is connected', (
      tester,
    ) async {
      await _pump(tester, CourierRow(courier: _courier()));
      expect(find.text('Free'), findsOneWidget);
      expect(find.text('Merdan'), findsOneWidget);
    });

    testWidgets('says when they are out on a run', (tester) async {
      await _pump(tester, CourierRow(courier: _courier(isAvailable: false)));
      expect(find.text('On a run'), findsOneWidget);
    });

    testWidgets('an unreachable phone reads as offline, not free', (
      tester,
    ) async {
      await _pump(tester, CourierRow(courier: _courier(isOnline: false)));
      expect(find.text('Offline'), findsOneWidget);
      expect(find.text('Free'), findsNothing);
    });

    testWidgets('can be stood down by whoever keeps the roster', (
      tester,
    ) async {
      await _pump(tester, CourierRow(courier: _courier(), canManage: true));
      expect(find.widgetWithText(DsButton, 'Stand down'), findsOneWidget);
    });

    testWidgets('one already off the line is offered a way back', (
      tester,
    ) async {
      await _pump(
        tester,
        CourierRow(courier: _courier(isActive: false), canManage: true),
      );

      expect(find.text('Off the line'), findsOneWidget);
      expect(find.widgetWithText(DsButton, 'Put back on'), findsOneWidget);
      expect(find.widgetWithText(DsButton, 'Stand down'), findsNothing);
    });

    testWidgets('offers nothing to someone who only reads the list', (
      tester,
    ) async {
      await _pump(tester, CourierRow(courier: _courier()));
      expect(find.byType(DsButton), findsNothing);
      expect(find.byType(DsSwitch), findsNothing);
    });
  });

  group('the courier block on an order card', () {
    testWidgets('an order nobody carries offers to name one', (tester) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(couriers: [_courier()]),
      );

      expect(find.text('Waiting for a courier'), findsOneWidget);
      expect(find.widgetWithText(GlassPanelPill, 'Assign'), findsOneWidget);
    });

    testWidgets('a named courier is shown waiting on their answer', (
      tester,
    ) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(
          delivery: CourierDelivery(
            orderId: 'o1',
            status: DeliveryRunStatus.pendingAcceptance,
            courier: _courier(),
          ),
        ),
      );

      expect(find.text('Merdan'), findsOneWidget);
      expect(find.text('Waiting for their answer'), findsOneWidget);
      // Not yet on the road, so the desk can still change its mind.
      expect(
        find.widgetWithText(GlassPanelPill, 'Hand to someone else'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(GlassPanelPill, 'Take off the order'),
        findsOneWidget,
      );
    });

    testWidgets('a declined run can still be given to somebody else', (
      tester,
    ) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(
          delivery: CourierDelivery(
            orderId: 'o1',
            status: DeliveryRunStatus.rejected,
            courier: _courier(),
          ),
        ),
      );

      expect(find.text('Declined'), findsOneWidget);
      expect(
        find.widgetWithText(GlassPanelPill, 'Hand to someone else'),
        findsOneWidget,
      );
    });

    testWidgets('once on the road the till has nothing left to press', (
      tester,
    ) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(
          delivery: CourierDelivery(
            orderId: 'o1',
            status: DeliveryRunStatus.onTheRoad,
            courier: _courier(),
          ),
        ),
      );

      expect(find.text('On the road'), findsOneWidget);
      expect(find.byType(DsButton), findsNothing);
      expect(find.byType(GlassPanelPill), findsNothing);
    });

    testWidgets('an arrived run is read-only too', (tester) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(
          delivery: CourierDelivery(
            orderId: 'o1',
            status: DeliveryRunStatus.delivered,
            courier: _courier(),
          ),
        ),
      );

      expect(find.text('Delivered'), findsOneWidget);
      expect(find.byType(DsButton), findsNothing);
      expect(find.byType(GlassPanelPill), findsNothing);
    });

    testWidgets('someone who cannot assign sees no block at all', (
      tester,
    ) async {
      await _pump(
        tester,
        const OrderCourierBlock(orderId: 'o1'),
        api: _StubApi(
          delivery: CourierDelivery(
            orderId: 'o1',
            status: DeliveryRunStatus.pendingAcceptance,
            courier: _courier(),
          ),
        ),
        permissions: const ['orders.view'],
      );

      expect(find.text('Merdan'), findsNothing);
      expect(find.byType(DsButton), findsNothing);
      expect(find.byType(GlassPanelPill), findsNothing);
    });
  });
}

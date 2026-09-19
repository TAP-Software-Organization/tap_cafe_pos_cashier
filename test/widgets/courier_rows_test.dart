import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/courier.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/couriers/courier_row.dart';
import 'package:tap_console/screens/couriers/delivery_run_row.dart';
import 'package:tap_console/services/couriers_api_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';

class _IdleApi extends CouriersApiService {
  @override
  Future<List<Courier>> fetchCouriers({bool includeInactive = true}) async =>
      const [];

  @override
  Future<List<CourierDelivery>> fetchDeliveries() async => const [];

  @override
  Future<List<DeliveryOrderBrief>> fetchUnassigned() async => const [];
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final bloc = CouriersBloc(apiService: _IdleApi());
  addTearDown(bloc.close);

  LanguageProvider.instance.setLanguage('en');

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        BlocProvider<CouriersBloc>.value(value: bloc),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Courier _courier({bool isActive = true, int activeDeliveries = 0}) => Courier(
  id: 'c1',
  userId: 'u1',
  phone: '+99365000001',
  name: 'Merdan',
  vehicleType: CourierVehicle.bike,
  isActive: isActive,
  isAvailable: activeDeliveries == 0,
  activeDeliveries: activeDeliveries,
);

CourierDelivery _run(DeliveryRunStatus status) => CourierDelivery(
  id: 'd1',
  orderId: 'o1',
  status: status,
  assignedAt: DateTime(2026, 9, 19),
  courier: _courier(),
  order: const DeliveryOrderBrief(
    id: 'o1',
    orderNumber: 42,
    address: 'Oguzhan 12',
    customerName: '',
    customerPhone: '+99361000000',
    total: 85.5,
    createdAt: null,
  ),
);

void main() {
  group('a courier in the list', () {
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
      // The row itself still shows — assigning needs to see who is free.
      expect(find.text('Merdan'), findsOneWidget);
    });
  });

  group('a run in the list', () {
    testWidgets('an assigned run can be picked up or written off', (
      tester,
    ) async {
      await _pump(
        tester,
        DeliveryRunRow(
          run: _run(DeliveryRunStatus.assigned),
          canUpdateStatus: true,
        ),
      );

      expect(find.text('Picked up'), findsOneWidget);
      expect(find.text('Did not arrive'), findsOneWidget);
      expect(find.text('Delivered'), findsNothing);
    });

    testWidgets('a run on the way can only arrive or fail', (tester) async {
      await _pump(
        tester,
        DeliveryRunRow(
          run: _run(DeliveryRunStatus.pickedUp),
          canUpdateStatus: true,
        ),
      );

      expect(find.text('Delivered'), findsWidgets);
      expect(find.text('Picked up'), findsNothing);
    });

    testWidgets('a finished run offers nothing to press', (tester) async {
      await _pump(
        tester,
        DeliveryRunRow(
          run: _run(DeliveryRunStatus.delivered),
          canUpdateStatus: true,
        ),
      );

      expect(find.byType(DsButton), findsNothing);
    });

    testWidgets('someone without the status right gets no buttons', (
      tester,
    ) async {
      await _pump(
        tester,
        DeliveryRunRow(
          run: _run(DeliveryRunStatus.assigned),
          canUpdateStatus: false,
        ),
      );

      expect(find.byType(DsButton), findsNothing);
      // The run is still readable — the order number and where it is going.
      expect(find.text('Order #42'), findsOneWidget);
      expect(find.textContaining('Oguzhan 12'), findsOneWidget);
    });
  });
}

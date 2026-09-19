import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/blocs/couriers/couriers_event.dart';
import 'package:tap_console/models/courier.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/services/couriers_api_service.dart';

Courier _courier({
  String id = 'c1',
  String name = 'Merdan',
  bool isActive = true,
  int activeDeliveries = 0,
}) {
  return Courier(
    id: id,
    userId: 'u-$id',
    phone: '+99365000001',
    name: name,
    vehicleType: CourierVehicle.bike,
    isActive: isActive,
    isAvailable: activeDeliveries == 0,
    activeDeliveries: activeDeliveries,
  );
}

CourierDelivery _run({
  String id = 'd1',
  DeliveryRunStatus status = DeliveryRunStatus.assigned,
}) {
  return CourierDelivery(
    id: id,
    orderId: 'o-$id',
    status: status,
    assignedAt: DateTime(2026, 9, 19),
  );
}

/// Answers whatever the test sets up, and records what the bloc asked for.
class _FakeCouriersApi extends CouriersApiService {
  List<Courier> couriers = const [];
  List<CourierDelivery> deliveries = const [];
  List<DeliveryOrderBrief> waiting = const [];

  int reads = 0;
  String? assignedOrderId;
  String? assignedCourierId;
  String? movedRunId;
  DeliveryRunStatus? movedTo;
  String? movedReason;
  String? deletedCourierId;
  Object? throwOnWrite;
  Object? throwOnRead;

  @override
  Future<List<Courier>> fetchCouriers({bool includeInactive = true}) async {
    if (throwOnRead != null) throw throwOnRead!;
    reads++;
    return couriers;
  }

  @override
  Future<List<CourierDelivery>> fetchDeliveries() async => deliveries;

  @override
  Future<List<DeliveryOrderBrief>> fetchUnassigned() async => waiting;

  @override
  Future<Courier> createCourier({
    required String phone,
    required CourierVehicle vehicleType,
    String? username,
  }) async {
    if (throwOnWrite != null) throw throwOnWrite!;
    return _courier(name: username ?? phone);
  }

  @override
  Future<CourierDelivery> assign({
    required String orderId,
    required String courierId,
  }) async {
    if (throwOnWrite != null) throw throwOnWrite!;
    assignedOrderId = orderId;
    assignedCourierId = courierId;
    return _run();
  }

  @override
  Future<CourierDelivery> setStatus(
    String deliveryId, {
    required DeliveryRunStatus status,
    String? failReason,
  }) async {
    if (throwOnWrite != null) throw throwOnWrite!;
    movedRunId = deliveryId;
    movedTo = status;
    movedReason = failReason;
    return _run(id: deliveryId, status: status);
  }

  @override
  Future<void> deleteCourier(String courierId) async {
    if (throwOnWrite != null) throw throwOnWrite!;
    deletedCourierId = courierId;
  }
}

void main() {
  late _FakeCouriersApi api;
  late CouriersBloc bloc;

  setUp(() {
    api = _FakeCouriersApi();
    bloc = CouriersBloc(apiService: api);
  });

  tearDown(() => bloc.close());

  Future<void> settle() => bloc.stream.firstWhere(
    (state) => !state.isLoading && !state.isSaving,
  );

  group('reading the tab', () {
    test('fills couriers, runs and the waiting list in one go', () async {
      api.couriers = [_courier()];
      api.deliveries = [_run()];
      api.waiting = [
        DeliveryOrderBrief.fromJson(const {
          'id': 'o1',
          'orderNumber': 12,
          'deliveryAddress': 'Oguzhan 12',
          'total': '85.50',
        }),
      ];

      bloc.add(const CouriersFetchAll());
      await settle();

      expect(bloc.state.couriers, hasLength(1));
      expect(bloc.state.deliveries, hasLength(1));
      expect(bloc.state.waiting.single.total, 85.5);
    });

    test('a failed read leaves a message and stops loading', () async {
      api.throwOnRead = Exception('Failed to fetch couriers: offline');

      bloc.add(const CouriersFetchAll());
      await settle();

      expect(bloc.state.isLoading, isFalse);
      expect(bloc.state.error, isNotNull);
      expect(bloc.state.couriers, isEmpty);
    });
  });

  group('splitting runs', () {
    test('keeps finished runs out of the ones still in the air', () async {
      api.deliveries = [
        _run(id: 'a'),
        _run(id: 'b', status: DeliveryRunStatus.pickedUp),
        _run(id: 'c', status: DeliveryRunStatus.delivered),
        _run(id: 'd', status: DeliveryRunStatus.failed),
      ];

      bloc.add(const CouriersFetchAll());
      await settle();

      expect(bloc.state.runsInFlight.map((r) => r.id), ['a', 'b']);
      expect(bloc.state.runsFinished.map((r) => r.id), ['c', 'd']);
    });

    test('only an active courier can be handed an order', () async {
      api.couriers = [
        _courier(id: 'c1'),
        _courier(id: 'c2', isActive: false),
      ];

      bloc.add(const CouriersFetchAll());
      await settle();

      expect(bloc.state.assignable.map((c) => c.id), ['c1']);
    });
  });

  group('writing', () {
    test('handing an order over re-reads the whole tab', () async {
      bloc.add(const CouriersFetchAll());
      await settle();
      final readsAfterLoad = api.reads;

      bloc.add(const CouriersAssign(orderId: 'o1', courierId: 'c1'));
      await settle();

      expect(api.assignedOrderId, 'o1');
      expect(api.assignedCourierId, 'c1');
      // The waiting list, the runs and the courier's load all move at once.
      expect(api.reads, greaterThan(readsAfterLoad));
    });

    test('a failed run carries its reason to the server', () async {
      bloc.add(
        const CouriersMoveRun(
          deliveryId: 'd1',
          status: DeliveryRunStatus.failed,
          failReason: 'nobody home',
        ),
      );
      await settle();

      expect(api.movedRunId, 'd1');
      expect(api.movedTo, DeliveryRunStatus.failed);
      expect(api.movedReason, 'nobody home');
    });

    test('taking a courier on closes the form', () async {
      bloc.add(const CouriersShowAddForm());
      // Opening the form emits on its own; settle() would return on that
      // state and the assertions below would race the write.
      await bloc.stream.first;
      expect(bloc.state.isShowingAddForm, isTrue);

      bloc.add(
        const CouriersCreate(
          phone: '+99365000009',
          username: 'Serdar',
          vehicleType: CourierVehicle.car,
        ),
      );
      await settle();

      expect(bloc.state.isShowingAddForm, isFalse);
    });

    test('a rejected write surfaces the message and leaves the form open', () async {
      api.throwOnWrite = Exception('This phone is already a courier');

      bloc.add(const CouriersShowAddForm());
      await bloc.stream.first;
      bloc.add(
        const CouriersCreate(
          phone: '+99365000001',
          username: 'Merdan',
          vehicleType: CourierVehicle.bike,
        ),
      );
      await settle();

      expect(bloc.state.error, contains('already a courier'));
      expect(bloc.state.isShowingAddForm, isTrue);
    });

    test('letting a courier go asks for that courier', () async {
      bloc.add(const CouriersDelete('c7'));
      await settle();

      expect(api.deletedCourierId, 'c7');
    });
  });
}

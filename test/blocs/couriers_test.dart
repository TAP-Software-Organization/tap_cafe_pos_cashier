import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/blocs/couriers/couriers_event.dart';
import 'package:tap_console/models/courier.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/services/couriers_api_service.dart';

Courier _courier({String id = 'c1', String name = 'Merdan'}) => Courier(
  id: id,
  phone: '+99365000001',
  name: name,
  vehicle: CourierVehicle.bike,
  isActive: true,
  isOnline: true,
  isAvailable: true,
);

/// Answers whatever the test set up, and records what the bloc asked for.
class _FakeCouriersApi extends CouriersApiService {
  List<Courier> couriers = const [];

  /// Per order, what the backend says its delivery leg looks like.
  final Map<String, CourierDelivery> deliveries = {};

  final List<String> readOrders = [];
  String? assignedOrderId;
  String? assignedCourierId;
  String? unassignedOrderId;
  Object? throwOnRead;
  Object? throwOnWrite;

  @override
  Future<List<Courier>> fetchCouriers() async {
    if (throwOnRead != null) throw throwOnRead!;
    return couriers;
  }

  @override
  Future<CourierDelivery> fetchForOrder(String orderId) async {
    if (throwOnRead != null) throw throwOnRead!;
    readOrders.add(orderId);
    return deliveries[orderId] ?? CourierDelivery(orderId: orderId);
  }

  @override
  Future<CourierDelivery> assign({
    required String orderId,
    required String courierId,
  }) async {
    if (throwOnWrite != null) throw throwOnWrite!;
    assignedOrderId = orderId;
    assignedCourierId = courierId;
    final delivery = CourierDelivery(
      orderId: orderId,
      status: DeliveryRunStatus.pendingAcceptance,
      courier: _courier(id: courierId),
    );
    deliveries[orderId] = delivery;
    return delivery;
  }

  @override
  Future<void> unassign(String orderId) async {
    if (throwOnWrite != null) throw throwOnWrite!;
    unassignedOrderId = orderId;
    deliveries[orderId] = CourierDelivery(
      orderId: orderId,
      status: DeliveryRunStatus.rejected,
    );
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

  Future<void> settle() =>
      bloc.stream.firstWhere((state) => !state.isLoading && !state.isSaving);

  group('the roster', () {
    test('is read for the picker', () async {
      api.couriers = [_courier()];

      bloc.add(const CouriersFetchAll());
      await settle();

      expect(bloc.state.couriers.single.name, 'Merdan');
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

  group('one order at a time', () {
    test('an order nobody carries is remembered as answered', () async {
      bloc.add(const CouriersLoadForOrder('o1'));
      await bloc.stream.firstWhere((state) => state.knows('o1'));

      // Knowing there is no courier is different from not having asked.
      expect(bloc.state.deliveryFor('o1')!.hasCourier, isFalse);
      expect(bloc.state.deliveryFor('o1')!.status, isNull);
    });

    test('the same order is not read twice', () async {
      bloc.add(const CouriersLoadForOrder('o1'));
      await bloc.stream.firstWhere((state) => state.knows('o1'));
      bloc.add(const CouriersLoadForOrder('o1'));
      await Future<void>.delayed(Duration.zero);

      expect(api.readOrders, ['o1']);
    });

    test('a forced read goes back to the server', () async {
      bloc.add(const CouriersLoadForOrder('o1'));
      await bloc.stream.firstWhere((state) => state.knows('o1'));
      bloc.add(const CouriersLoadForOrder('o1', force: true));
      await bloc.stream.first;

      expect(api.readOrders, ['o1', 'o1']);
    });
  });

  group('naming a courier', () {
    test('leaves the run waiting on the courier answer', () async {
      bloc.add(const CouriersAssign(orderId: 'o1', courierId: 'c1'));
      await settle();

      expect(api.assignedOrderId, 'o1');
      expect(api.assignedCourierId, 'c1');
      expect(
        bloc.state.deliveryFor('o1')!.status,
        DeliveryRunStatus.pendingAcceptance,
      );
    });

    test('a refusal from the server surfaces and changes nothing', () async {
      api.throwOnWrite = Exception('Not a delivery order');

      bloc.add(const CouriersAssign(orderId: 'o1', courierId: 'c1'));
      await settle();

      expect(bloc.state.error, contains('Not a delivery order'));
      expect(bloc.state.knows('o1'), isFalse);
    });

    test('taking the courier off re-reads what is left', () async {
      bloc.add(const CouriersAssign(orderId: 'o1', courierId: 'c1'));
      await settle();

      bloc.add(const CouriersUnassign('o1'));
      await settle();

      expect(api.unassignedOrderId, 'o1');
      expect(bloc.state.deliveryFor('o1')!.hasCourier, isFalse);
      expect(bloc.state.deliveryFor('o1')!.status, DeliveryRunStatus.rejected);
    });
  });

  group('hearing from the remote', () {
    test('a courier answering refreshes every card on screen', () async {
      bloc.add(const CouriersLoadForOrder('o1'));
      bloc.add(const CouriersLoadForOrder('o2'));
      await bloc.stream.firstWhere((state) => state.knows('o2'));
      api.readOrders.clear();

      // As if the courier accepted on their phone and it synced down.
      api.deliveries['o1'] = CourierDelivery(
        orderId: 'o1',
        status: DeliveryRunStatus.onTheRoad,
        courier: _courier(),
      );

      bloc.add(const CouriersRefreshKnown());
      await bloc.stream.firstWhere(
        (state) =>
            state.deliveryFor('o1')?.status == DeliveryRunStatus.onTheRoad,
      );

      expect(api.readOrders, containsAll(['o1', 'o2']));
    });

    test('never asks about an order it has not seen', () async {
      bloc.add(const CouriersRefreshKnown());
      await Future<void>.delayed(Duration.zero);

      expect(api.readOrders, isEmpty);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/utils/api_error_message.dart';
import 'package:tap_console/widgets/delivery_stage.dart';

import 'delivery_test_kit.dart';

/// «Оплачено курьером» (Rasul for Lounge Bar, 6 Dec 2026): the live delivery
/// list split in two, and «Закрыть все заказы» on the paid half.
void main() {
  group('splitCourierPaid', () {
    test('paid at pickup goes to its own list, the rest stays open', () {
      final waiting = deliveryOrder(id: 'w', paid: 120);
      final onTheWay = deliveryOrder(
        id: 'r',
        status: 'OUT_FOR_DELIVERY',
        paid: 120,
      );
      final toPay = deliveryOrder(id: 'p');
      final noCourier = deliveryOrder(id: 'n', status: 'PREPARING');
      final online = deliveryOrder(id: 'c', paymentMethod: 'CARD', paid: 135);
      final taken = deliveryOrder(id: 't', status: 'OUT_FOR_DELIVERY');
      final legacy = deliveryOrder(id: 'l', withCourierFields: false);

      final runs = {
        'w': run(DeliveryRunStatus.assigned, orderId: 'w'),
        'r': run(DeliveryRunStatus.onTheRoad, orderId: 'r'),
        'p': run(DeliveryRunStatus.assigned, orderId: 'p'),
        't': run(DeliveryRunStatus.onTheRoad, orderId: 't'),
      };
      final split = splitCourierPaid([
        toPay,
        waiting,
        noCourier,
        onTheWay,
        online,
        taken,
        legacy,
      ], (id) => runs[id]);

      expect(split.courierPaid.map((o) => o.id), ['w', 'r']);
      expect(
        split.open.map((o) => o.id),
        ['p', 'n', 'c', 't', 'l'],
        reason:
            'card paid online, unpaid runs and an old box stay in the '
            'open list',
      );
    });

    test('only the two courier-paid stages count', () {
      expect(DeliveryStage.values.where((s) => s.isPaidByCourier).toSet(), {
        DeliveryStage.paidWaiting,
        DeliveryStage.paidOnTheWay,
      });
    });
  });

  group('markDeliveredMany', () {
    test(
      'marks each delivered, pays nothing, keeps going past a refusal',
      () async {
        final api = _PickyOrdersApi({'b'});
        final provider = OrderProvider(ordersApiService: api);
        final orders = [
          deliveryOrder(id: 'a', number: 1, paid: 120),
          deliveryOrder(id: 'b', number: 2, paid: 120),
          deliveryOrder(id: 'c', number: 3, paid: 120),
        ];

        final result = await provider.markDeliveredMany(orders);

        expect(api.delivered, ['a', 'c']);
        expect(api.payments, isEmpty, reason: 'the courier already paid');
        expect(result.closed, 2);
        expect(result.failed.map((f) => f.order.orderNumber), [2]);
        expect(result.failed.single.error, isA<ApiRefusal>());
      },
    );

    test('an empty list does nothing', () async {
      final api = FakeOrdersApi();
      final provider = OrderProvider(ordersApiService: api);
      final result = await provider.markDeliveredMany(const []);
      expect(result.closed, 0);
      expect(result.failed, isEmpty);
      expect(api.delivered, isEmpty);
    });
  });
}

/// Refuses "Delivered" for the orders it is given, like a box that finds one
/// already cancelled.
class _PickyOrdersApi extends FakeOrdersApi {
  _PickyOrdersApi(this.refuse);

  final Set<String> refuse;

  @override
  Future<void> markDelivered({required String orderId}) async {
    if (refuse.contains(orderId)) {
      throw const ApiRefusal(
        'Failed to mark the delivery delivered',
        'This order is already closed or cancelled',
      );
    }
    return super.markDelivered(orderId: orderId);
  }
}

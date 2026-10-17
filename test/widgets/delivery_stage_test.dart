import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/widgets/delivery_stage.dart';

import 'delivery_test_kit.dart';

/// One row of the design table each (cashier-delivery-states.md §3): the
/// stage a delivery is drawn in, worked out from the order and its run.
void main() {
  group('deliveryStage', () {
    test('not a delivery: no stage, the card draws it as before', () {
      final dineIn = PosOrder.fromJson({
        'id': 'd1',
        'orderNumber': 1,
        'orderType': 'DINE_IN',
        'orderStatus': 'OPEN',
        'total': '10.00',
        'items': const [],
      });
      expect(deliveryStage(dineIn, null), isNull);
    });

    test('an older box sends no courierDue: no stage, the old card', () {
      final order = deliveryOrder(withCourierFields: false);
      expect(order.courierDue, isNull);
      expect(order.courierDueLeft, isNull);
      expect(order.paymentMethod, isNull);
      expect(isCourierPrepayDelivery(order), isFalse);
      expect(
        deliveryStage(order, run(DeliveryRunStatus.failed)),
        isNull,
        reason: 'even a failed run is drawn the old way for an old box',
      );
    });

    test('the box fields are read off the order', () {
      final order = deliveryOrder(paid: 50, paymentMethod: 'CASH');
      expect(order.courierDue, 120);
      expect(order.courierDueLeft, 70);
      expect(order.paymentMethod, 'CASH');
      expect(order.isCardPayment, isFalse);
    });

    test('cancelled', () {
      expect(
        deliveryStage(deliveryOrder(status: 'CANCELLED'), null),
        DeliveryStage.cancelled,
      );
    });

    test('delivered and paid, and closed', () {
      expect(
        deliveryStage(
          deliveryOrder(status: 'DELIVERED', paid: 120),
          run(DeliveryRunStatus.delivered),
        ),
        DeliveryStage.delivered,
      );
      expect(
        deliveryStage(deliveryOrder(status: 'CLOSED', paid: 120), null),
        DeliveryStage.delivered,
      );
    });

    test('delivered without the courier paying stays live as taken unpaid', () {
      expect(
        deliveryStage(
          deliveryOrder(status: 'DELIVERED'),
          run(DeliveryRunStatus.delivered),
        ),
        DeliveryStage.takenUnpaid,
      );
    });

    test('failed — the order is back at READY, the run says FAILED', () {
      for (final paid in [0.0, 120.0]) {
        expect(
          deliveryStage(
            deliveryOrder(paid: paid),
            run(DeliveryRunStatus.failed, failReason: 'NO_ANSWER'),
          ),
          DeliveryStage.failed,
        );
      }
    });

    test('paid online by card', () {
      final order = deliveryOrder(paid: 135, paymentMethod: 'CARD');
      expect(order.courierDue, 0);
      expect(
        deliveryStage(order, run(DeliveryRunStatus.assigned)),
        DeliveryStage.paidOnline,
      );
      expect(deliveryStage(order, null), DeliveryStage.paidOnline);
    });

    test('card, not paid yet: the courier owes nothing at any point', () {
      final order = deliveryOrder(paymentMethod: 'CARD');
      expect(order.courierDue, 0);
      expect(DeliveryMoney.of(order).toPay, 0);
      expect(DeliveryMoney.of(order).due, 0);
      expect(DeliveryMoney.of(order).paidByCourier, 0);
      expect(deliveryStage(order, run(null)), DeliveryStage.noCourier);
      expect(
        deliveryStage(order, run(DeliveryRunStatus.assigned)),
        DeliveryStage.cooking,
        reason: 'never "courier to pay"',
      );
      expect(
        deliveryStage(order, run(DeliveryRunStatus.onTheRoad)),
        DeliveryStage.cooking,
        reason: 'never "taken unpaid"',
      );
    });

    test('card at the door, delivered and not paid: stays live', () {
      final stage = deliveryStage(
        deliveryOrder(paymentMethod: 'CARD', status: 'DELIVERED'),
        run(DeliveryRunStatus.delivered),
      );
      expect(stage, DeliveryStage.deliveredAwaitingCard);
      expect(stage!.isActive, isTrue);
      expect(stage.urgency, DeliveryStage.takenUnpaid.urgency);
      // The run alone saying delivered is enough.
      expect(
        deliveryStage(
          deliveryOrder(paymentMethod: 'CARD', status: 'OUT_FOR_DELIVERY'),
          run(DeliveryRunStatus.delivered),
        ),
        DeliveryStage.deliveredAwaitingCard,
      );
    });

    test('card at the door, delivered and paid: history', () {
      expect(
        deliveryStage(
          deliveryOrder(paymentMethod: 'CARD', status: 'DELIVERED', paid: 135),
          run(DeliveryRunStatus.delivered),
        ),
        DeliveryStage.delivered,
      );
      expect(
        deliveryStage(
          deliveryOrder(paymentMethod: 'CARD', status: 'CLOSED', paid: 135),
          null,
        ),
        DeliveryStage.delivered,
      );
    });

    test('card: a stale order still asking for money is not believed', () {
      final stale = PosOrder.fromJson({
        'id': 'o9',
        'orderNumber': 9,
        'orderType': 'DELIVERY',
        'orderStatus': 'READY',
        'paymentMethod': 'CARD',
        'total': '135.00',
        'deliveryFee': '15.00',
        'courierDue': '120.00',
        'courierDueLeft': '120.00',
        'items': const [],
      });
      expect(DeliveryMoney.of(stale).toPay, 0);
      expect(
        deliveryStage(stale, run(DeliveryRunStatus.assigned, orderId: 'o9')),
        DeliveryStage.cooking,
      );
    });

    test('paid by the courier and on the road', () {
      final order = deliveryOrder(status: 'OUT_FOR_DELIVERY', paid: 120);
      expect(
        deliveryStage(order, run(DeliveryRunStatus.onTheRoad)),
        DeliveryStage.paidOnTheWay,
      );
      expect(
        deliveryStage(
          deliveryOrder(paid: 120),
          run(DeliveryRunStatus.pickedUp),
        ),
        DeliveryStage.paidOnTheWay,
      );
    });

    test('paid by the courier, food not collected yet', () {
      expect(
        deliveryStage(
          deliveryOrder(status: 'COOKING', paid: 120),
          run(DeliveryRunStatus.assigned),
        ),
        DeliveryStage.paidWaiting,
      );
    });

    test(
      'free delivery: the courier pays the whole total and it is prepaid',
      () {
        final order = deliveryOrder(fee: 0, paid: 135);
        expect(order.courierDue, 135);
        expect(order.courierDueLeft, 0);
        expect(
          deliveryStage(order, run(DeliveryRunStatus.assigned)),
          DeliveryStage.paidWaiting,
        );
      },
    );

    test('on the road without paying', () {
      expect(
        deliveryStage(deliveryOrder(), run(DeliveryRunStatus.onTheRoad)),
        DeliveryStage.takenUnpaid,
      );
      // The order status alone is enough when the run has not been read.
      expect(
        deliveryStage(deliveryOrder(status: 'OUT_FOR_DELIVERY'), null),
        DeliveryStage.takenUnpaid,
      );
    });

    test('ready with a courier named: the courier is to pay', () {
      for (final status in [
        DeliveryRunStatus.pendingAcceptance,
        DeliveryRunStatus.assigned,
      ]) {
        expect(
          deliveryStage(deliveryOrder(), run(status)),
          DeliveryStage.courierToPay,
        );
      }
    });

    test('part-paid is not prepaid: the rest is still to take', () {
      final order = deliveryOrder(paid: 50);
      expect(
        deliveryStage(order, run(DeliveryRunStatus.assigned)),
        DeliveryStage.courierToPay,
      );
      expect(DeliveryMoney.of(order).toPay, 70);
      expect(DeliveryMoney.of(order).fromGuest, 85);
    });

    test('still cooking with a courier named', () {
      expect(
        deliveryStage(
          deliveryOrder(status: 'COOKING'),
          run(DeliveryRunStatus.assigned),
        ),
        DeliveryStage.cooking,
      );
    });

    test('no courier, a rejected one, or the run not read yet', () {
      expect(
        deliveryStage(deliveryOrder(), run(null)),
        DeliveryStage.noCourier,
      );
      expect(
        deliveryStage(deliveryOrder(), run(DeliveryRunStatus.rejected)),
        DeliveryStage.noCourier,
      );
      expect(deliveryStage(deliveryOrder(), null), DeliveryStage.noCourier);
    });

    test('money: X, X0 and Y as the box sends them', () {
      final money = DeliveryMoney.of(deliveryOrder());
      expect(money.toPay, 120);
      expect(money.due, 120);
      expect(money.fee, 15);
      expect(money.fromGuest, 135);
      expect(money.courierHasPaidSomething, isFalse);
    });
  });

  test('urgency puts failed runs first and history last', () {
    final sorted = [...DeliveryStage.values]
      ..sort((a, b) => a.urgency - b.urgency);
    expect(sorted.first, DeliveryStage.failed);
    expect(
      sorted.sublist(1, 3),
      containsAll([
        DeliveryStage.takenUnpaid,
        DeliveryStage.deliveredAwaitingCard,
      ]),
    );
    expect(sorted[3], DeliveryStage.courierToPay);
    expect(sorted.last, DeliveryStage.cancelled);
    expect(DeliveryStage.delivered.isHistory, isTrue);
    expect(DeliveryStage.paidOnTheWay.isActive, isTrue);
  });
}

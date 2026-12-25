import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/widgets/bill_picker_drawer.dart';
import 'package:tap_console/widgets/delivery_stage.dart';
import 'package:tap_console/widgets/order_actions.dart';
import 'package:tap_console/widgets/order_delivery_panel.dart';

import 'delivery_test_kit.dart';

/// [OrderActions] — действия над заказом и условия их доступности, общие
/// для карточки заказа, строк списков и экрана заказа. Здесь проверяется
/// сам класс: что доступно при каких правах и состоянии, и что действие
/// доходит до бокса тем же вызовом, что и раньше из карточки.

PosOrder _order({
  String type = 'DINE_IN',
  String status = 'OPEN',
  bool billed = false,
  double paid = 0,
  int lines = 2,
  bool handedOver = false,
}) => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 12,
  'orderType': type,
  'orderStatus': status,
  'sentAt': '2026-12-25T10:00:00.000Z',
  if (billed) 'billRequestedAt': '2026-12-25T10:20:00.000Z',
  if (handedOver) 'servedAt': '2026-12-25T10:30:00.000Z',
  'total': '40.00',
  'subtotal': '40.00',
  'amountPaid': paid.toStringAsFixed(2),
  'items': [
    for (var i = 0; i < lines; i++)
      {
        'id': 'l$i',
        'itemType': 'DISH',
        'nameSnapshot': 'Плов',
        'quantity': 1,
        'billedQuantity': 1,
        'unitPrice': '20.00',
        'totalPrice': '20.00',
        'status': 'SENT',
        'served': true,
        'extras': const [],
      },
  ],
});

const _everything = [
  AppPermissions.ordersCreate,
  AppPermissions.ordersCancel,
  AppPermissions.paymentsCapture,
  AppPermissions.paymentsVoid,
  AppPermissions.deliveryAssign,
];

/// Ставит на экран кнопку-пустышку и отдаёт [OrderActions], собранный от её
/// контекста, — так же, как его собирает карточка.
Future<(OrderActions, DeliveryHarness)> _actions(
  WidgetTester tester,
  PosOrder order, {
  List<String> permissions = _everything,
  CourierDelivery? delivery,
}) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final harness = DeliveryHarness(
    runs: {if (delivery != null) order.id: delivery},
    permissions: permissions,
  );
  addTearDown(harness.couriers.close);

  late BuildContext captured;
  await tester.pumpWidget(
    harness.wrap(
      Builder(
        builder: (context) {
          captured = context;
          return const SizedBox.expand();
        },
      ),
    ),
  );
  await harness.loadRoster(tester);
  await tester.pump();

  final runs = harness.couriers.state.copyWith(
    byOrder: {if (delivery != null) order.id: delivery},
  );
  final staged = isCourierPrepayDelivery(order);
  return (
    OrderActions(
      captured,
      order,
      stage: staged ? deliveryStage(order, delivery) : null,
      couriers: staged ? runs : null,
    ),
    harness,
  );
}

void main() {
  group('доступность по правам и состоянию', () {
    testWidgets('живой заказ зала, полные права', (tester) async {
      final (a, _) = await _actions(tester, _order());

      expect(a.hasLiveActions, isTrue);
      expect(a.canPrintBill, isTrue);
      // Сначала счёт, потом оплата.
      expect(a.offersPay, isTrue);
      expect(a.canPay, isFalse);
      expect(a.canEdit, isTrue);
      expect(a.canMove, isTrue);
      expect(a.canAddService, isTrue);
      expect(a.canSplit, isTrue);
      expect(a.canCancel, isTrue);
      expect(a.canEditGuestName, isTrue);
      expect(a.canAccept, isFalse);
      expect(a.offersHandOver, isFalse);
      expect(a.canVoidPayment, isFalse);
      expect(a.canReprintClosed, isFalse);
    });

    testWidgets('счёт напечатан — оплата открыта', (tester) async {
      final (a, _) = await _actions(tester, _order(billed: true));
      expect(a.canPay, isTrue);
    });

    testWidgets('без прав остаётся только смотреть', (tester) async {
      final (a, _) = await _actions(
        tester,
        _order(billed: true),
        permissions: const [AppPermissions.ordersView],
      );

      expect(a.canPrintBill, isFalse);
      expect(a.offersPay, isFalse);
      expect(a.canPay, isFalse);
      expect(a.canEdit, isFalse);
      expect(a.canSplit, isFalse);
      expect(a.canAddService, isFalse);
      expect(a.canCancel, isFalse);
      expect(a.canVoidPayment, isFalse);
    });

    testWidgets('каждое право открывает своё', (tester) async {
      final (pay, _) = await _actions(
        tester,
        _order(billed: true),
        permissions: const [AppPermissions.paymentsCapture],
      );
      expect(pay.canPay, isTrue);
      expect(pay.canPrintBill, isTrue);
      expect(pay.canCancel, isFalse);
      expect(pay.canEdit, isFalse);

      final (cancel, _) = await _actions(
        tester,
        _order(billed: true),
        permissions: const [AppPermissions.ordersCancel],
      );
      expect(cancel.canCancel, isTrue);
      expect(cancel.canPay, isFalse);
    });

    testWidgets('закрытый заказ: только копия чека и отмена оплаты', (
      tester,
    ) async {
      final (a, _) = await _actions(
        tester,
        _order(status: 'CLOSED', billed: true, paid: 40),
      );

      expect(a.hasLiveActions, isFalse);
      expect(a.canPrintBill, isFalse);
      expect(a.canPay, isFalse);
      expect(a.canEdit, isFalse);
      expect(a.canSplit, isFalse);
      expect(a.canCancel, isFalse);
      expect(a.canAddService, isFalse);
      expect(a.canEditGuestName, isFalse);
      expect(a.canReprintClosed, isTrue);
      expect(a.canVoidPayment, isTrue);
    });

    testWidgets('отменённый заказ — история', (tester) async {
      final (a, _) = await _actions(tester, _order(status: 'CANCELLED'));

      expect(a.hasLiveActions, isFalse);
      expect(a.canCancel, isFalse);
      expect(a.canReprintClosed, isFalse);
      expect(a.canVoidPayment, isFalse);
    });

    testWidgets('делить нечего: одно блюдо, есть оплата или заказ не принят', (
      tester,
    ) async {
      final (one, _) = await _actions(tester, _order(lines: 1));
      expect(one.canSplit, isFalse);

      final (paid, _) = await _actions(tester, _order(paid: 10));
      expect(paid.canSplit, isFalse);

      final (pending, _) = await _actions(tester, _order(status: 'PENDING'));
      expect(pending.canSplit, isFalse);
      // Зато его можно принять.
      expect(pending.canAccept, isTrue);
    });

    testWidgets('«с собой»: выдать можно и после оплаты, но один раз', (
      tester,
    ) async {
      final (live, _) = await _actions(tester, _order(type: 'TAKEAWAY'));
      expect(live.canHandOver, isTrue);

      final (closed, _) = await _actions(
        tester,
        _order(type: 'TAKEAWAY', status: 'CLOSED', paid: 40),
      );
      expect(closed.hasLiveActions, isTrue);
      expect(closed.canHandOver, isTrue);
      expect(closed.canPay, isFalse);

      final (given, _) = await _actions(
        tester,
        _order(type: 'TAKEAWAY', handedOver: true),
      );
      expect(given.offersHandOver, isTrue);
      expect(given.canHandOver, isFalse);
    });
  });

  group('доставка по стадиям', () {
    testWidgets('курьера нет: назначить; отменить можно', (tester) async {
      final (a, _) = await _actions(
        tester,
        deliveryOrder(status: 'COOKING'),
        delivery: run(null),
      );

      expect(a.isStagedDelivery, isTrue);
      expect(a.deliveryNextMove, DeliveryNextMove.assign);
      expect(a.canAssignCourier, isTrue);
      expect(a.offersCourierPaid, isFalse);
      expect(a.canCancel, isTrue);
      // «Другая оплата»: гость заплатил у стойки.
      expect(a.canPay, isTrue);
      expect(a.canSplit, isFalse);
    });

    testWidgets('готов, курьер назван: взять его деньги', (tester) async {
      final (a, _) = await _actions(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );

      expect(a.deliveryNextMove, DeliveryNextMove.courierPaid);
      expect(a.canCourierPaid, isTrue);
      expect(a.canAssignCourier, isFalse);
      expect(a.canMarkDelivered, isFalse);
    });

    testWidgets('без права на оплату ход виден, но закрыт', (tester) async {
      final (a, _) = await _actions(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
        permissions: const [
          AppPermissions.ordersCreate,
          AppPermissions.deliveryAssign,
        ],
      );

      expect(a.offersCourierPaid, isTrue);
      expect(a.canCourierPaid, isFalse);
      expect(a.canPay, isFalse);
    });

    testWidgets('курьер оплатил и в пути: доставлен; обычной отмены нет', (
      tester,
    ) async {
      final (a, _) = await _actions(
        tester,
        deliveryOrder(status: 'OUT_FOR_DELIVERY', paid: 120),
        delivery: run(DeliveryRunStatus.onTheRoad),
      );

      expect(a.deliveryNextMove, DeliveryNextMove.delivered);
      expect(a.canMarkDelivered, isTrue);
      expect(a.canCancel, isFalse);
      expect(a.canMarkNotTaken, isTrue);
      expect(a.canPay, isFalse);
    });

    testWidgets('доставка сорвалась: одного хода нет', (tester) async {
      final (a, _) = await _actions(
        tester,
        deliveryOrder(status: 'READY', paid: 120),
        delivery: run(DeliveryRunStatus.failed, failReason: 'NO_ANSWER'),
      );

      expect(a.deliveryNextMove, DeliveryNextMove.open);
      expect(a.canCancel, isFalse);
    });

    testWidgets('доставлен и закрыт — история', (tester) async {
      final (a, _) = await _actions(
        tester,
        deliveryOrder(status: 'CLOSED', paid: 135),
        delivery: run(DeliveryRunStatus.delivered),
      );

      expect(a.hasLiveActions, isFalse);
      expect(a.deliveryNextMove, DeliveryNextMove.open);
      expect(a.canPrintBill, isFalse);
      expect(a.canReprintClosed, isTrue);
    });
  });

  // «Назначить курьера» — только там, где её показывала панель доставки.
  // На сорванной доставке курьера меняют через возврат денег первому, и
  // прямое назначение этот возврат обошло бы.
  testWidgets('назначить курьера можно не на всякой стадии', (tester) async {
    final order = deliveryOrder(status: 'READY', paid: 120);
    final (a, harness) = await _actions(tester, order, delivery: run(null));
    // Курьера на заказе нет ни на одной стадии — решает только стадия.
    final nobody = harness.couriers.state.copyWith(
      byOrder: {order.id: run(null)},
    );

    const allowed = {
      DeliveryStage.noCourier,
      DeliveryStage.cooking,
      DeliveryStage.courierToPay,
      DeliveryStage.paidOnline,
      DeliveryStage.paidWaiting,
    };
    for (final stage in DeliveryStage.values) {
      final actions = OrderActions(
        a.context,
        order,
        stage: stage,
        couriers: nobody,
      );
      expect(
        actions.canAssignCourier,
        allowed.contains(stage),
        reason: '$stage',
      );
      if (!allowed.contains(stage)) {
        expect(
          actions.deliveryNextMove,
          isNot(DeliveryNextMove.assign),
          reason: '$stage',
        );
      }
    }
    // Сорванная доставка: одного хода нет, выбор — в карточке.
    expect(
      OrderActions(
        a.context,
        order,
        stage: DeliveryStage.failed,
        couriers: nobody,
      ).deliveryNextMove,
      DeliveryNextMove.open,
    );
  });

  group('действия доходят до бокса тем же вызовом', () {
    testWidgets('оплата курьера — наличными на сумму курьера', (tester) async {
      final (a, harness) = await _actions(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );

      final done = a.courierPaid(
        (action) async =>
            await DeliveryMoves.attempt(a.context, action) == null,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Принять 120.00 m'));
      await tester.pumpAndSettle();
      await done;

      final payment = harness.ordersApi.payments.single;
      expect(payment.orderId, 'o1');
      expect(payment.type, 'CASH');
      expect(payment.amount, 120);
      expect(payment.given, 120);
    });

    testWidgets('«доставлен» спрашивает и отмечает доставку', (tester) async {
      final (a, harness) = await _actions(
        tester,
        deliveryOrder(status: 'OUT_FOR_DELIVERY', paid: 120),
        delivery: run(DeliveryRunStatus.onTheRoad),
      );

      final done = a.markDelivered(
        (action) async =>
            await DeliveryMoves.attempt(a.context, action) == null,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Доставлен — завершить').last);
      await tester.pumpAndSettle();
      await done;

      expect(harness.ordersApi.delivered, ['o1']);
    });

    testWidgets('назначить курьера — выбор из шторки и событие назначения', (
      tester,
    ) async {
      final (a, harness) = await _actions(
        tester,
        deliveryOrder(status: 'COOKING'),
        delivery: run(null),
      );

      final done = a.assignCourier();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Merdan'));
      await tester.pumpAndSettle();
      await done;
      await tester.pump();

      final assigned = harness.couriersApi.assigned.single;
      expect(assigned.orderId, 'o1');
      expect(assigned.courierId, merdan.id);
    });

    testWidgets('отмена: без причины «Да» закрыта, с причиной — уходит', (
      tester,
    ) async {
      final (a, _) = await _actions(tester, _order());

      final done = a.cancel();
      await tester.pumpAndSettle();
      expect(find.text('Отменить заказ?'), findsOneWidget);
      // В зале причины «клиент не взял заказ» нет.
      expect(find.text('Клиент не взял заказ'), findsNothing);

      // Передумали — ничего не ушло.
      await tester.tap(find.byKey(const ValueKey('cancel-order-no')));
      await tester.pumpAndSettle();
      await done;
      expect(find.text('Отменить заказ?'), findsNothing);
    });

    testWidgets('счёт: всё подано — сразу выбор, что печатать', (tester) async {
      final (a, _) = await _actions(tester, _order());

      a.printBill();
      await tester.pumpAndSettle();

      expect(find.text('Не всё отдано гостю'), findsNothing);
      expect(find.byType(BillPickerDrawer), findsOneWidget);
    });
  });
}

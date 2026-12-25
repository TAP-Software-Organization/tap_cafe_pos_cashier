import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/utils/api_error_message.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/order_courier_block.dart';
import 'package:tap_console/widgets/pos_order_card.dart';

import 'delivery_test_kit.dart';

/// The delivery card's money buttons: the courier pays at pickup, and a
/// failed run's food comes back with the courier's money going back too.
Future<DeliveryHarness> _pump(
  WidgetTester tester,
  PosOrder order, {
  CourierDelivery? delivery,
  List<String> permissions = fullCashier,
  bool expanded = true,
}) async {
  tester.view.physicalSize = const Size(1280, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final harness = DeliveryHarness(
    runs: {if (delivery != null) order.id: delivery},
    permissions: permissions,
  );
  addTearDown(harness.couriers.close);

  await tester.pumpWidget(
    harness.wrap(
      SingleChildScrollView(
        child: PosOrderCard(
          order: order,
          expanded: expanded,
          onToggleExpanded: expanded ? null : () {},
        ),
      ),
    ),
  );
  // The card asks for its run after the first frame; let it land.
  await tester.pump();
  await tester.pump();
  await harness.loadRoster(tester);
  await tester.pump();
  return harness;
}

/// Кнопка панели — таблетка. Чёрная (`selected`) — подсказка следующего
/// шага, прежняя «главная»; обычная стеклянная — прежняя контурная.
GlassPill _button(WidgetTester tester, String key) =>
    tester.widget<GlassPill>(find.byKey(ValueKey(key)));

void main() {
  group('courier paid', () {
    testWidgets('confirms, then takes X in cash into the shift', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );

      // Ready with a courier named: the money button is the main one.
      expect(find.text('Готов · ждёт оплаты курьера'), findsOneWidget);
      expect(_button(tester, 'courier-paid').tone, GlassPillTone.selected);
      expect(find.text('Курьер оплатил 120.00 m'), findsOneWidget);
      expect(find.text('С гостя возьмёт 135.00 m'), findsOneWidget);
      // The general "Pay" is gone for a cash delivery.
      expect(find.text('Оплатить'), findsNothing);
      expect(find.text('Другая оплата'), findsOneWidget);
      // Nothing paid yet: it can still be cancelled.
      expect(find.text('Отмена'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('courier-paid')));
      await tester.pumpAndSettle();
      expect(find.text('Принять 120.00 m от курьера?'), findsOneWidget);
      expect(
        find.textContaining(
          'Наличными, в текущую смену. Merdan возьмёт с гостя 135.00 m.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Принять 120.00 m'));
      await tester.pumpAndSettle();

      expect(harness.ordersApi.payments, hasLength(1));
      final payment = harness.ordersApi.payments.single;
      expect(payment.orderId, 'o1');
      expect(payment.amount, 120);
      expect(payment.type, 'CASH');
      expect(payment.given, 120);
    });

    testWidgets('backing out of the dialog takes nothing', (tester) async {
      final harness = await _pump(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      await tester.tap(find.byKey(const ValueKey('courier-paid')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отмена').last);
      await tester.pumpAndSettle();
      expect(harness.ordersApi.payments, isEmpty);
    });

    testWidgets('before READY it is offered too, outlined', (tester) async {
      await _pump(
        tester,
        deliveryOrder(status: 'COOKING'),
        delivery: run(DeliveryRunStatus.assigned),
      );
      expect(_button(tester, 'courier-paid').tone, GlassPillTone.glass);
      // Changing the courier is still possible while nothing is paid.
      expect(find.byKey(const ValueKey('delivery-reassign')), findsOneWidget);
    });

    testWidgets('the box refusing is said in its words, under the button', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      harness.ordersApi.failWith = const ApiRefusal(
        'Failed to pay order',
        'No open shift',
      );

      await tester.tap(find.byKey(const ValueKey('courier-paid')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Принять 120.00 m'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('delivery-error')), findsOneWidget);
      expect(find.text('No open shift'), findsOneWidget);
    });

    // Прежний порядок: слова отказа — сразу, а «занято» — пока список не
    // перечитан (вдруг бокс деньги всё-таки взял).
    testWidgets('the refusal is said at once, busy lasts through the re-read', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      harness.ordersApi.failWith = const ApiRefusal(
        'Failed to pay order',
        'No open shift',
      );
      harness.ordersApi.fetchGate = Completer<void>();

      await tester.tap(find.byKey(const ValueKey('courier-paid')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Принять 120.00 m'));
      await tester.pumpAndSettle();

      // Список ещё читается, а отказ уже написан.
      expect(find.text('No open shift'), findsOneWidget);
      expect(_button(tester, 'courier-paid').onPressed, isNull);

      harness.ordersApi.fetchGate!.complete();
      await tester.pumpAndSettle();

      expect(find.text('No open shift'), findsOneWidget);
      expect(_button(tester, 'courier-paid').onPressed, isNotNull);
    });

    testWidgets('a request that never arrived says try again', (tester) async {
      final harness = await _pump(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      harness.ordersApi.failWith = Exception('Connection refused');

      await tester.tap(find.byKey(const ValueKey('courier-paid')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Принять 120.00 m'));
      await tester.pumpAndSettle();

      expect(
        find.text('Не прошло, деньги не записаны. Повторите.'),
        findsOneWidget,
      );
    });

    testWidgets('without the right to take payments: greyed, with why', (
      tester,
    ) async {
      await _pump(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
        permissions: const [
          AppPermissions.ordersCreate,
          AppPermissions.deliveryAssign,
        ],
      );
      expect(_button(tester, 'courier-paid').onPressed, isNull);
      expect(find.text('Нужно право принимать оплату'), findsOneWidget);
    });

    testWidgets('taken without paying: warning, and the courier owes X', (
      tester,
    ) async {
      await _pump(
        tester,
        deliveryOrder(status: 'OUT_FOR_DELIVERY'),
        delivery: run(DeliveryRunStatus.onTheRoad),
      );
      expect(find.text('Забрал без оплаты'), findsWidgets);
      expect(find.text('Merdan должен 120.00 m'), findsOneWidget);
      expect(_button(tester, 'courier-paid').tone, GlassPillTone.selected);
      // The courier has set off: nothing to reassign, nothing to cancel.
      expect(find.byKey(const ValueKey('delivery-reassign')), findsNothing);
      expect(find.text('Отмена'), findsNothing);
    });

    testWidgets('once paid, no money button and no cancel', (tester) async {
      await _pump(
        tester,
        deliveryOrder(status: 'COOKING', paid: 120),
        delivery: run(DeliveryRunStatus.assigned),
      );
      expect(find.byKey(const ValueKey('courier-paid')), findsNothing);
      expect(find.text('Оплачено курьером'), findsWidgets);
      expect(find.text('120.00 m · ждёт заказ'), findsOneWidget);
      expect(find.text('Отмена'), findsNothing);
      expect(find.byKey(const ValueKey('delivery-reassign')), findsNothing);
    });
  });

  group('delivered, said at the till', () {
    // The bug (Rasul, 4 Dec 2026): a delivery the courier paid for stayed
    // "Оплачено курьером" for good — nothing on the till could finish it.
    testWidgets('paid, waiting for the food: confirms, then tells the box', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        deliveryOrder(paid: 120),
        delivery: run(DeliveryRunStatus.assigned),
      );
      expect(find.text('Оплачено курьером'), findsWidgets);
      expect(
        find.text('Если курьер не отметил доставку в приложении'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('delivery-delivered')));
      await tester.pumpAndSettle();
      expect(find.text('Заказ доставлен?'), findsOneWidget);
      await tester.tap(find.text('Доставлен — завершить').last);
      await tester.pumpAndSettle();

      expect(harness.ordersApi.delivered, ['o1']);
    });

    testWidgets('paid and on the road: offered too', (tester) async {
      await _pump(
        tester,
        deliveryOrder(status: 'OUT_FOR_DELIVERY', paid: 120),
        delivery: run(DeliveryRunStatus.onTheRoad),
      );
      expect(find.byKey(const ValueKey('delivery-delivered')), findsOneWidget);
    });

    testWidgets('backing out tells the box nothing', (tester) async {
      final harness = await _pump(
        tester,
        deliveryOrder(paid: 120),
        delivery: run(DeliveryRunStatus.assigned),
      );
      await tester.tap(find.byKey(const ValueKey('delivery-delivered')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отмена').last);
      await tester.pumpAndSettle();
      expect(harness.ordersApi.delivered, isEmpty);
    });

    testWidgets('an older box without the route: says to update it', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        deliveryOrder(paid: 120),
        delivery: run(DeliveryRunStatus.assigned),
      );
      harness.ordersApi.failWith = const BoxTooOld('mark delivered');

      await tester.tap(find.byKey(const ValueKey('delivery-delivered')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Доставлен — завершить').last);
      await tester.pumpAndSettle();

      expect(
        find.text('Бокс устарел — обновите его, чтобы отмечать доставку здесь'),
        findsOneWidget,
      );
    });

    testWidgets('a courier still to pay: no "delivered", the money first', (
      tester,
    ) async {
      await _pump(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
      );
      expect(find.byKey(const ValueKey('delivery-delivered')), findsNothing);
    });
  });

  group('failed run', () {
    final failed = run(
      DeliveryRunStatus.failed,
      failReason: 'WRONG_ADDRESS',
      failedAt: DateTime(2026, 10, 17, 12, 5),
    );

    testWidgets('food back: confirms, refunds the courier and cancels', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        deliveryOrder(paid: 120),
        delivery: failed,
      );

      expect(find.text('Не доставлен · Неверный адрес'), findsWidgets);
      expect(
        find.text('Вернуть курьеру 120.00 m, заказ отменится'),
        findsOneWidget,
      );
      // "Еда вернулась" replaces the cancel button.
      expect(find.text('Отмена'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('food-returned')));
      await tester.pumpAndSettle();
      expect(find.text('Вернуть курьеру 120.00 m?'), findsOneWidget);
      await tester.tap(find.text('Вернуть 120.00 m'));
      await tester.pumpAndSettle();

      expect(harness.ordersApi.returns, [(orderId: 'o1', cancel: true)]);
    });

    testWidgets('food back when the courier never paid just cancels', (
      tester,
    ) async {
      final harness = await _pump(tester, deliveryOrder(), delivery: failed);
      expect(
        find.text('Курьер не платил — просто отменить заказ'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('food-returned')));
      await tester.pumpAndSettle();
      expect(find.text('Отменить заказ?'), findsOneWidget);
      await tester.tap(find.text('Отменить заказ'));
      await tester.pumpAndSettle();
      expect(harness.ordersApi.returns, [(orderId: 'o1', cancel: true)]);
    });

    testWidgets('another courier: the first gets their money back first', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        deliveryOrder(paid: 120),
        delivery: failed,
      );

      await tester.tap(find.byKey(const ValueKey('failed-reassign')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aman'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Вернуть 120.00 m курьеру Merdan? '
          'Новый курьер заплатит при получении.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Вернуть 120.00 m'));
      await tester.pumpAndSettle();

      expect(harness.ordersApi.returns, [(orderId: 'o1', cancel: false)]);
      expect(harness.couriersApi.assigned, [(orderId: 'o1', courierId: 'c2')]);
    });

    testWidgets('the same courier again: no money moves', (tester) async {
      final harness = await _pump(
        tester,
        deliveryOrder(paid: 120),
        delivery: failed,
      );

      await tester.tap(find.byKey(const ValueKey('failed-reassign')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Merdan').last);
      await tester.pumpAndSettle();

      expect(harness.ordersApi.returns, isEmpty);
      expect(harness.couriersApi.assigned, [(orderId: 'o1', courierId: 'c1')]);
    });

    testWidgets('whoever takes payments may press both (Rasul, 17 Oct)', (
      tester,
    ) async {
      // A plain cashier: capture, no void and no refund.
      await _pump(
        tester,
        deliveryOrder(paid: 120),
        delivery: failed,
        permissions: const [
          AppPermissions.paymentsCapture,
          AppPermissions.deliveryAssign,
        ],
      );
      expect(_button(tester, 'food-returned').onPressed, isNotNull);
      expect(_button(tester, 'failed-reassign').onPressed, isNotNull);
      expect(find.text('Нужно право принимать оплату'), findsNothing);
    });

    testWidgets('void or refund alone is enough too', (tester) async {
      await _pump(
        tester,
        deliveryOrder(paid: 120),
        delivery: failed,
        permissions: const [
          AppPermissions.paymentsRefund,
          AppPermissions.deliveryAssign,
        ],
      );
      expect(_button(tester, 'food-returned').onPressed, isNotNull);
      expect(_button(tester, 'failed-reassign').onPressed, isNotNull);
    });

    testWidgets('without any money right: both greyed, with why', (
      tester,
    ) async {
      await _pump(
        tester,
        deliveryOrder(paid: 120),
        delivery: failed,
        permissions: const [
          AppPermissions.ordersCreate,
          AppPermissions.deliveryAssign,
        ],
      );
      expect(_button(tester, 'food-returned').onPressed, isNull);
      expect(_button(tester, 'failed-reassign').onPressed, isNull);
      expect(find.text('Нужно право принимать оплату'), findsNWidgets(2));
    });

    testWidgets('the folded card still says why in its badge', (tester) async {
      await _pump(
        tester,
        deliveryOrder(paid: 120),
        delivery: run(DeliveryRunStatus.failed, failReason: 'NO_ANSWER'),
        expanded: false,
      );
      expect(
        find.byKey(const ValueKey('delivery-stage-badge')),
        findsOneWidget,
      );
      expect(find.text('Не доставлен · Не отвечает'), findsOneWidget);
    });
  });

  group('cancelling', () {
    testWidgets('part-paid: no cancel, the box would refuse it', (
      tester,
    ) async {
      await _pump(
        tester,
        deliveryOrder(paid: 50),
        delivery: run(DeliveryRunStatus.assigned),
      );
      // Still owes the rest, and the till still asks for it…
      expect(find.text('Курьер оплатил 70.00 m'), findsOneWidget);
      // …but with money on the order the only way out is "Еда вернулась".
      expect(find.text('Отмена'), findsNothing);
    });

    testWidgets('unpaid before READY: cancel stays', (tester) async {
      await _pump(
        tester,
        deliveryOrder(status: 'COOKING'),
        delivery: run(DeliveryRunStatus.assigned),
      );
      expect(find.text('Отмена'), findsOneWidget);
    });

    /// Самая частая причина отменить доставку — гость не взял трубку или
    /// отказался у двери. Готовым ответом, первым в ряду.
    testWidgets('cancelling offers «Клиент не взял заказ» first', (
      tester,
    ) async {
      await _pump(
        tester,
        deliveryOrder(status: 'COOKING'),
        delivery: run(DeliveryRunStatus.assigned),
      );
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();

      expect(find.text('Отменить заказ?'), findsOneWidget);
      final noShow = find.text('Клиент не взял заказ');
      expect(noShow, findsOneWidget);
      // First chip: before the guest-changed-mind one, reading the rows
      // left to right and top to bottom.
      final first = tester.getTopLeft(noShow);
      final next = tester.getTopLeft(find.text('Передумал'));
      expect(
        first.dy < next.dy ? -1.0 : first.dx,
        lessThan(first.dy < next.dy ? 0.0 : next.dx),
      );

      await tester.tap(noShow);
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(TextField, 'Клиент не взял заказ'),
        findsOneWidget,
      );
    });
  });

  /// Не все курьеры пользуются приложением, а «не доставлен» отмечало только
  /// оно. Курьер без приложения заплатил, уехал, вернулся с едой — касса
  /// говорит «Клиент не взял заказ» сама.
  group('the guest did not take it, said at the till', () {
    testWidgets('paid by the courier: gives the money back and cancels', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        deliveryOrder(paid: 120),
        delivery: run(DeliveryRunStatus.assigned),
      );
      // No ordinary cancel once the courier has paid — this instead.
      expect(find.text('Отмена'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('delivery-not-taken')));
      await tester.pumpAndSettle();

      expect(find.text('Клиент не взял заказ?'), findsOneWidget);
      expect(find.textContaining('Курьеру вернётся 120.00 m'), findsOneWidget);
      await tester.tap(find.text('Отменить заказ'));
      await tester.pumpAndSettle();

      expect(harness.ordersApi.notTakenOrders, ['o1']);
    });

    testWidgets('not offered before the courier is involved', (tester) async {
      await _pump(
        tester,
        deliveryOrder(status: 'COOKING'),
        delivery: run(DeliveryRunStatus.assigned),
      );
      // The ordinary cancel is there, with the reason among its presets.
      expect(find.byKey(const ValueKey('delivery-not-taken')), findsNothing);
    });

    testWidgets('not for someone who cannot give money back', (tester) async {
      await _pump(
        tester,
        deliveryOrder(paid: 120),
        delivery: run(DeliveryRunStatus.assigned),
        permissions: const [AppPermissions.ordersCreate],
      );
      expect(find.byKey(const ValueKey('delivery-not-taken')), findsNothing);
    });
  });

  group('paid by card', () {
    testWidgets('the courier pays nothing: no money button', (tester) async {
      await _pump(
        tester,
        deliveryOrder(paymentMethod: 'CARD'),
        delivery: run(DeliveryRunStatus.assigned),
      );
      expect(find.byKey(const ValueKey('courier-paid')), findsNothing);
      expect(find.textContaining('Курьер оплатил'), findsNothing);
      expect(find.text('Курьер платит кафе'), findsNothing);
    });

    testWidgets('delivered, card not on the till: take it, by card', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        deliveryOrder(paymentMethod: 'CARD', status: 'DELIVERED'),
        delivery: run(DeliveryRunStatus.delivered),
      );

      expect(find.text('Доставлен · ждёт оплаты картой'), findsWidgets);
      expect(
        find.byKey(const ValueKey('delivery-history')),
        findsNothing,
        reason: 'not history while the money is not in',
      );
      expect(find.text('Другая оплата'), findsOneWidget);
      expect(find.text('Отмена'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('card-received')));
      await tester.pumpAndSettle();
      expect(find.text('Принять 135.00 m картой?'), findsOneWidget);
      await tester.tap(find.text('Принять 135.00 m'));
      await tester.pumpAndSettle();

      expect(harness.ordersApi.payments, hasLength(1));
      final payment = harness.ordersApi.payments.single;
      expect(payment.amount, 135);
      expect(payment.type, 'CARD');
      expect(payment.given, isNull);
    });

    testWidgets('the card button says the whole total under it', (
      tester,
    ) async {
      await _pump(
        tester,
        deliveryOrder(paymentMethod: 'CARD', status: 'DELIVERED'),
        delivery: run(DeliveryRunStatus.delivered),
      );
      final button = tester.widget<GlassPill>(
        find.byKey(const ValueKey('card-received')),
      );
      expect(button.label, 'Оплата картой получена');
      expect(find.text('135.00 m — вся сумма заказа'), findsOneWidget);
      expect(button.tone, GlassPillTone.selected);
    });

    testWidgets('card button without the right to take payments: greyed', (
      tester,
    ) async {
      await _pump(
        tester,
        deliveryOrder(paymentMethod: 'CARD', status: 'DELIVERED'),
        delivery: run(DeliveryRunStatus.delivered),
        permissions: const [AppPermissions.ordersCreate],
      );
      expect(_button(tester, 'card-received').onPressed, isNull);
      expect(find.text('Нужно право принимать оплату'), findsOneWidget);
    });

    testWidgets('food back after a failed run gives nothing back', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        deliveryOrder(paymentMethod: 'CARD', paid: 135),
        delivery: run(DeliveryRunStatus.failed, failReason: 'REFUSED'),
      );
      expect(
        find.text('Курьер не платил — просто отменить заказ'),
        findsOneWidget,
      );
      expect(find.textContaining('0.00 m, заказ'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('food-returned')));
      await tester.pumpAndSettle();
      expect(find.text('Отменить заказ?'), findsOneWidget);
      expect(find.textContaining('Вернуть'), findsNothing);
      await tester.tap(find.text('Отменить заказ'));
      await tester.pumpAndSettle();
      expect(harness.ordersApi.returns, [(orderId: 'o1', cancel: true)]);
    });
  });

  testWidgets('delivered is history: one line, no buttons', (tester) async {
    await _pump(
      tester,
      deliveryOrder(status: 'CLOSED', paid: 120),
      delivery: run(
        DeliveryRunStatus.delivered,
        deliveredAt: DateTime(2026, 10, 17, 12, 40),
      ),
    );
    expect(find.byKey(const ValueKey('delivery-history')), findsOneWidget);
    expect(
      find.text('Merdan · оплатил 120.00 m · доставлен 12:40'),
      findsOneWidget,
    );
    // Одна кнопка — копия чека закрытого заказа (6 дек 2026).
    // У панели доставки кнопок нет вовсе; единственная на карточке —
    // стеклянная таблетка копии чека.
    expect(find.byType(DsButton), findsNothing);
    expect(find.byKey(const ValueKey('courier-paid')), findsNothing);
    expect(find.byKey(const ValueKey('delivery-delivered')), findsNothing);
    expect(find.byType(GlassPill), findsOneWidget);
    expect(find.byKey(const ValueKey('order-reprint-closed')), findsOneWidget);
  });

  testWidgets('an older box: the delivery card is exactly as before', (
    tester,
  ) async {
    await _pump(
      tester,
      deliveryOrder(withCourierFields: false),
      delivery: run(DeliveryRunStatus.assigned),
    );
    expect(find.byType(OrderCourierBlock), findsOneWidget);
    expect(find.byKey(const ValueKey('courier-paid')), findsNothing);
    expect(find.byKey(const ValueKey('delivery-stage-badge')), findsNothing);
    expect(find.text('Оплатить'), findsOneWidget);
  });
}

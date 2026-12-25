import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/widgets/order_courier_block.dart';
import 'package:tap_console/widgets/order_delivery_panel.dart';
import 'package:tap_console/widgets/pos_order_card.dart';

import 'delivery_test_kit.dart';

/// «В принятых заказах почему-то неактивна кнопка назначить курьера»
/// (Расул, 4 дек).
///
/// Касса предлагала курьера только по sentAt. Бокс отдаёт принятый заказ
/// кухне мгновением позже, чем отвечает на «Принять», — и в ответе, и в
/// ORDER_UPDATED заказ ещё OPEN без sentAt, а бокс до 1.1.1 потом молчит.
/// Касса держала эту копию, и у принятой доставки «Назначить» не было.
Future<DeliveryHarness> _pump(WidgetTester tester, PosOrder order) async {
  tester.view.physicalSize = const Size(1280, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final harness = DeliveryHarness();
  addTearDown(harness.couriers.close);

  await tester.pumpWidget(
    harness.wrap(
      SingleChildScrollView(child: PosOrderCard(order: order, expanded: true)),
    ),
  );
  await tester.pump();
  await tester.pump();
  await harness.loadRoster(tester);
  await tester.pump();
  return harness;
}

final _assign = find.byKey(const ValueKey('delivery-assign'));

void main() {
  group('an accepted delivery the kitchen is about to get', () {
    testWidgets('offers "Назначить", pressable', (tester) async {
      await _pump(tester, deliveryOrder(status: 'OPEN', inTheKitchen: false));

      expect(_assign, findsOneWidget);
      expect(tester.widget<GlassPanelPill>(_assign).onPressed, isNotNull);
      expect(tester.widget<GlassPanelPill>(_assign).busy, isFalse);
    });

    testWidgets('and pressing it names the courier', (tester) async {
      final harness = await _pump(
        tester,
        deliveryOrder(status: 'OPEN', inTheKitchen: false),
      );

      await tester.tap(_assign);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Merdan'));
      await tester.pumpAndSettle();
      // Окно курьера: отметить строку, потом «Назначить».
      await tester.tap(find.byKey(const ValueKey('courier-pick-confirm')));
      await tester.pumpAndSettle();

      expect(harness.couriersApi.assigned.single.courierId, merdan.id);
    });

    testWidgets('from an older box the courier block is there too', (
      tester,
    ) async {
      await _pump(
        tester,
        deliveryOrder(
          status: 'OPEN',
          inTheKitchen: false,
          withCourierFields: false,
        ),
      );

      expect(find.byType(OrderCourierBlock), findsOneWidget);
    });
  });

  group('still not before anyone has answered it', () {
    testWidgets('a guest request at PENDING', (tester) async {
      await _pump(
        tester,
        deliveryOrder(status: 'PENDING', inTheKitchen: false),
      );

      expect(_assign, findsNothing);
    });

    testWidgets('older box, PENDING', (tester) async {
      await _pump(
        tester,
        deliveryOrder(
          status: 'PENDING',
          inTheKitchen: false,
          withCourierFields: false,
        ),
      );

      expect(find.byType(OrderCourierBlock), findsNothing);
    });
  });

  group('readyForCourier', () {
    test('an order that came by sync with nothing accepted here', () {
      final order = PosOrder.fromJson({
        'id': 'o9',
        'orderNumber': 9,
        'orderType': 'DELIVERY',
        'orderStatus': 'OPEN',
        'total': '20.00',
        'items': [
          {
            'id': 'i1',
            'itemType': 'DISH',
            'nameSnapshot': 'Plov',
            'quantity': 1,
            'unitPrice': '20.00',
            'totalPrice': '20.00',
            'extras': const [],
          },
        ],
      });
      expect(order.readyForCourier, isFalse);
    });

    test('the kitchen has it', () {
      expect(deliveryOrder(status: 'COOKING').readyForCourier, isTrue);
    });
  });
}

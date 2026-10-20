@Tags(['preview'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/widgets/pos_order_card.dart';

import '../widgets/delivery_test_kit.dart';

/// Every stage of a delivery order card, side by side — the courier pays at
/// pickup, the order closes once delivered. A picture to look at; the tests
/// in test/widgets/delivery_*_test.dart hold the behaviour.
///
///   Look at it:  flutter test --tags preview --run-skipped
///   Redraw it:   flutter test --tags preview --run-skipped --update-goldens
Future<void> _loadFonts() async {
  final loader = FontLoader('InterDisplay');
  for (final path in const [
    'assets/fonts/inter/InterDisplay-Regular.ttf',
    'assets/fonts/inter/InterDisplay-Medium.ttf',
    'assets/fonts/inter/InterDisplay-SemiBold.ttf',
    'assets/fonts/inter/InterDisplay-Bold.ttf',
  ]) {
    loader.addFont(
      File(path).readAsBytes().then((b) => ByteData.view(b.buffer)),
    );
  }
  await loader.load();

  for (
    var dir = File(Platform.resolvedExecutable).parent;
    dir.path != dir.parent.path;
    dir = dir.parent
  ) {
    final icons = File('${dir.path}/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final glyphs = FontLoader('MaterialIcons');
      glyphs.addFont(icons.readAsBytes().then((b) => ByteData.view(b.buffer)));
      await glyphs.load();
      break;
    }
  }
}

typedef _Case = ({String title, PosOrder order, CourierDelivery? run});

List<_Case> _cases() {
  final now = DateTime.now();
  var n = 100;
  _Case c(
    String title,
    String status,
    DeliveryRunStatus? runStatus, {
    double paid = 0,
    String? paymentMethod,
    String? failReason,
    String? cancelledReason,
    DateTime? pickedUpAt,
    DateTime? deliveredAt,
    DateTime? failedAt,
    bool known = true,
  }) {
    n++;
    final id = 'o$n';
    return (
      title: title,
      order: deliveryOrder(
        id: id,
        number: n,
        status: status,
        paid: paid,
        paymentMethod: paymentMethod,
        cancelledReason: cancelledReason,
      ),
      run: known
          ? run(
              runStatus,
              orderId: id,
              failReason: failReason,
              pickedUpAt: pickedUpAt,
              deliveredAt: deliveredAt,
              failedAt: failedAt,
            )
          : null,
    );
  }

  return [
    c('0 · noCourier', 'COOKING', null),
    c('1 · cooking', 'COOKING', DeliveryRunStatus.assigned),
    c('2 · courierToPay', 'READY', DeliveryRunStatus.assigned),
    c('2! · takenUnpaid', 'OUT_FOR_DELIVERY', DeliveryRunStatus.onTheRoad),
    c('3a · paidWaiting', 'READY', DeliveryRunStatus.assigned, paid: 120),
    c(
      '3 · paidOnTheWay',
      'OUT_FOR_DELIVERY',
      DeliveryRunStatus.onTheRoad,
      paid: 120,
      pickedUpAt: now.subtract(const Duration(minutes: 12)),
    ),
    c(
      '6 · paidOnline',
      'READY',
      DeliveryRunStatus.assigned,
      paid: 135,
      paymentMethod: 'CARD',
    ),
    c(
      '5 · failed (courier paid)',
      'READY',
      DeliveryRunStatus.failed,
      paid: 120,
      failReason: 'WRONG_ADDRESS',
      failedAt: DateTime(2026, 10, 17, 12, 5),
    ),
    c(
      '4! · delivered, card at the door not on the till',
      'DELIVERED',
      DeliveryRunStatus.delivered,
      paymentMethod: 'CARD',
      deliveredAt: DateTime(2026, 10, 17, 12, 50),
    ),
    c(
      '4 · delivered (history)',
      'CLOSED',
      DeliveryRunStatus.delivered,
      paid: 120,
      deliveredAt: DateTime(2026, 10, 17, 12, 40),
    ),
    c(
      'cancelled after food came back',
      'CANCELLED',
      DeliveryRunStatus.failed,
      failReason: 'NO_ANSWER',
      cancelledReason: 'Доставка не удалась — еда вернулась (NO_ANSWER)',
    ),
  ];
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('delivery order card, every stage', (tester) async {
    const columnWidth = 760.0;
    tester.view.physicalSize = const Size(columnWidth * 2 + 72, 4300);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final cases = _cases();
    final harness = DeliveryHarness(
      runs: {
        for (final c in cases)
          if (c.run != null) c.order.id: c.run!,
      },
    );
    addTearDown(harness.couriers.close);

    Widget tile(_Case c) => SizedBox(
      width: columnWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            c.title,
            style: AppStyle.labelSm.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: 6),
          PosOrderCard(order: c.order),
        ],
      ),
    );

    await tester.pumpWidget(
      harness.wrap(
        SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Wrap(
            spacing: 24,
            runSpacing: 24,
            children: [for (final c in cases) tile(c)],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('delivery_states.png'),
    );

    // The "on the way N min" ticker lives in the panel; take it down.
    await tester.pumpWidget(const SizedBox());
  });
}

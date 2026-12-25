import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/utils/glass_layout.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/utils/tokens.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/menu_product_card.dart';

import '../support/glass_order_demo.dart';
import '../support/order_tiles_kit.dart';
import '../widgets/delivery_test_kit.dart';

/// Экран заказа с плитками на трёх окнах кассы: ничего не переполняется,
/// колонка плиток листается, а возврат прижат к низу. Кегль подписей плиток
/// проверяет `order_tiles_labels_test.dart` — ему нужен настоящий шрифт.
///
/// Переполнение в тесте — исключение, поэтому «экран построился и ничего не
/// бросил» и есть проверка, что всё поместилось.

Finder _key(String key) => find.byKey(ValueKey(key));

void main() {
  for (final size in glassOrderSizes) {
    final at = '${size.width.toInt()}×${size.height.toInt()}';
    final g = GlassLayout.forWidth(size.width);

    for (final MapEntry(key: name, value: demo) in orderTileCases.entries) {
      testWidgets('$name — помещается в $at', (tester) async {
        await openOrderTiles(
          tester,
          demo.order(),
          delivery: demo.run(),
          size: size,
        );
        expect(tester.takeException(), isNull);

        // Возврат — нижней плиткой у правого нижнего угла экрана.
        final back = tester.getRect(_key('order-glass-back'));
        expect(back.right, closeTo(size.width - g.screenPad, 0.5));
        expect(back.bottom, closeTo(size.height - g.screenPad, 0.5));
        expect(back.width, g.actionTileWidth);

        // С дописанным блюдом и открытой панелью «Детали».
        await tester.tap(find.byType(MenuProductCard).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(_key('order-glass-row-phone'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(_key('order-glass-details-done'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('семь плиток: колонка листается, возврат на месте, $at', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        tileOrder(billed: true, paid: 10),
        size: size,
      );
      final column = find.byType(GlassActionColumn);
      final scroll = tester.state<ScrollableState>(
        find.descendant(of: column, matching: find.byType(Scrollable)),
      );
      // Семь плиток с зазорами против места над возвратом: на 1366×768 и
      // 1138×710 не входят, на 1024×768 (плитки 80 px) входят впритык.
      final room =
          size.height -
          AppLayout.headerHeight -
          g.screenPad -
          g.actionTileHeight -
          AppSpace.g3;
      final needed = 7 * g.actionTileHeight + 6 * AppSpace.g3;
      expect(
        scroll.position.maxScrollExtent,
        closeTo(needed > room ? needed - room : 0, 0.5),
      );

      final backBefore = tester.getRect(_key('order-glass-back'));
      // Последняя плитка под краем — докручивается и нажимается.
      await tester.ensureVisible(_key('order-tile-cancel'));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, needed > room ? greaterThan(0) : 0);
      expect(tester.getRect(_key('order-glass-back')), backBefore);
      expect(
        tester.getRect(_key('order-tile-cancel')).bottom,
        lessThanOrEqualTo(backBefore.top),
      );
      await tester.tap(_key('order-tile-cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Отменить заказ?'), findsOneWidget);
    });

    testWidgets('шесть плиток доставки стоят без прокрутки, $at', (
      tester,
    ) async {
      // Столько плиток у доставки с ходом стадии — и столько входит в
      // колонку 1366×768. Седьмой («Детали») места уже нет.
      await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
        size: size,
      );
      final column = find.byType(GlassActionColumn);
      expect(
        find.descendant(of: column, matching: find.byType(GlassActionTile)),
        findsNWidgets(7),
        reason: 'шесть действий и возврат',
      );
      final scroll = tester.state<ScrollableState>(
        find.descendant(of: column, matching: find.byType(Scrollable)),
      );
      expect(scroll.position.maxScrollExtent, 0);
    });

    testWidgets('полоса: длинное имя гостя не теснит заголовок, $at', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        deliveryOrder().copyWithName(orderTileLongName),
        delivery: run(DeliveryRunStatus.assigned),
        size: size,
      );
      expect(tester.takeException(), isNull);

      final pill = tester.getRect(_key('order-tile-guest'));
      expect(pill.width, lessThanOrEqualTo(g.narrow ? 200 : 260));
      expect(pill.right, lessThan(size.width - g.screenPad));

      // Заголовок полосы виден целиком: ему хватает места слева от таблетки.
      final title = find.textContaining('Доставка № 7', findRichText: true);
      expect(title, findsOneWidget);
      final painter = TextPainter(
        text: TextSpan(text: 'Доставка № 7', style: AppStyle.title),
        textDirection: TextDirection.ltr,
      )..layout();
      addTearDown(painter.dispose);
      final bar = tester.getRect(title);
      expect(bar.width, greaterThanOrEqualTo(painter.width));
      expect(bar.right, lessThanOrEqualTo(pill.left));
    });
  }
}

extension on PosOrder {
  /// Тот же заказ с другим именем гостя.
  PosOrder copyWithName(String name) => PosOrder.fromJson({
    'id': id,
    'orderNumber': orderNumber,
    'orderType': orderType,
    'orderStatus': orderStatus,
    'sentAt': sentAt?.toIso8601String(),
    'deliveryAddress': deliveryAddress,
    'customerName': name,
    'total': total.toStringAsFixed(2),
    'subtotal': subtotal.toStringAsFixed(2),
    'deliveryFee': deliveryFee.toStringAsFixed(2),
    'amountPaid': amountPaid.toStringAsFixed(2),
    'courierDue': courierDue?.toStringAsFixed(2),
    'courierDueLeft': courierDueLeft?.toStringAsFixed(2),
    'items': const <Object>[],
  });
}

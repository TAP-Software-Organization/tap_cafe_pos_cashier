import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/courier_delivery.dart';
import 'package:tap_console/utils/glass_layout.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/glass_order_demo.dart';
import '../support/order_tiles_kit.dart';
import '../support/preview_fonts.dart';
import '../widgets/delivery_test_kit.dart';

/// Подписи плиток экрана заказа читаются: целиком и не мельче 13 px.
///
/// Со шрифтом кассы, а не с квадратиками Ahem: у тех каждая буква шириной в
/// кегль, и «Разделить» в плитку не входит вовсе.

Finder _key(String key) => find.byKey(ValueKey(key));

/// Кегль, которым подпись плитки видна на экране: перенесённая на две
/// строки пишется своим кеглем, однострочная может быть ужата `FittedBox`.
double _shownSize(WidgetTester tester, Finder tile) {
  final text = find.descendant(of: tile, matching: find.byType(Text)).first;
  final paragraph = tester.renderObject<RenderParagraph>(text);
  expect(
    paragraph.didExceedMaxLines,
    isFalse,
    reason: 'подпись обрезана: ${tester.widget<Text>(text).data}',
  );
  final size = tester.widget<Text>(text).style!.fontSize!;
  final fitted = find.ancestor(of: text, matching: find.byType(FittedBox));
  if (fitted.evaluate().isEmpty) return size;
  final shown = tester.getSize(fitted.first).width;
  final natural = paragraph.size.width;
  return natural <= shown ? size : size * shown / natural;
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final size in glassOrderSizes) {
    final at = '${size.width.toInt()}×${size.height.toInt()}';
    final g = GlassLayout.forWidth(size.width);

    for (final MapEntry(key: name, value: demo) in orderTileCases.entries) {
      testWidgets('$name — подписи плиток не мельче 13 px, $at', (
        tester,
      ) async {
        await openOrderTiles(
          tester,
          demo.order(),
          delivery: demo.run(),
          size: size,
        );
        expect(tester.takeException(), isNull);

        final tiles = find.byType(GlassActionTile);
        expect(tiles, findsWidgets);
        for (var i = 0; i < tiles.evaluate().length; i++) {
          final tile = tiles.at(i);
          expect(
            _shownSize(tester, tile),
            greaterThanOrEqualTo(GlassActionTile.twoLineLabelSize),
            reason: tester.widget<GlassActionTile>(tile).label,
          );
        }
      });
    }

    testWidgets('длинные подписи плиток — в две строки кеглем 13, $at', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        tileOrder(billed: true, paid: 10),
        size: size,
      );
      final label = find.descendant(
        of: _key('order-tile-void'),
        matching: find.text('Отменить оплату'),
      );
      expect(tester.widget<Text>(label).style!.fontSize, 13);
      expect(tester.widget<Text>(label).maxLines, 2);
      final paragraph = tester.renderObject<RenderParagraph>(label);
      expect(paragraph.didExceedMaxLines, isFalse);
      // Две строки, а не одна ужатая.
      expect(paragraph.size.height, greaterThan(13 * 1.5));
      // Плитка от этого не выросла.
      expect(
        tester.getSize(_key('order-tile-void')).height,
        g.actionTileHeight,
      );
      // Короткая подпись осталась в строку обычным кеглем.
      final short = find.descendant(
        of: _key('order-tile-bill'),
        matching: find.text('Счёт'),
      );
      expect(tester.widget<Text>(short).style!.fontSize, 14);
    });

    testWidgets('«Курьер оплатил» и «Карта получена» — в две строки, $at', (
      tester,
    ) async {
      await openOrderTiles(
        tester,
        deliveryOrder(),
        delivery: run(DeliveryRunStatus.assigned),
        size: size,
      );
      final paid = find.descendant(
        of: _key('order-tile-courier-paid'),
        matching: find.text('Курьер оплатил'),
      );
      expect(tester.widget<Text>(paid).style!.fontSize, 13);
      expect(
        tester.renderObject<RenderParagraph>(paid).didExceedMaxLines,
        isFalse,
      );
    });
  }
}

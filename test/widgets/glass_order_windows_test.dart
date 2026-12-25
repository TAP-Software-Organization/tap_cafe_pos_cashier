import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/glass_order_demo.dart';
import '../support/glass_order_windows.dart';

/// Окна заказа в облике «Стекло» на трёх окнах кассы: окно открылось и
/// ничего не бросило — значит, всё поместилось (переполнение в тесте —
/// исключение).
void main() {
  for (final size in glassOrderSizes) {
    final at = '${size.width.toInt()}×${size.height.toInt()}';
    for (final name in glassOrderWindows.keys) {
      testWidgets('окно «$name» помещается в $at', (tester) async {
        await pumpGlassWindow(tester, size: size, name: name);
        expect(tester.takeException(), isNull);
        expect(find.byType(DsDrawerSheet), findsOneWidget);
      });
    }

    testWidgets('«Разделить» с выбранной подачей помещается в $at', (
      tester,
    ) async {
      await pumpGlassWindow(tester, size: size, name: 'split');
      await tester.tap(find.byKey(const ValueKey('split-round-1')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Одна главная кнопка на окно, и теперь она живая.
      final confirm = tester.widget<GlassPrimaryButton>(
        find.byType(GlassPrimaryButton),
      );
      expect(confirm.onPressed, isNotNull);
    });

    testWidgets('«Пересадить»: выбор «Доставка» с адресом помещается в $at', (
      tester,
    ) async {
      await pumpGlassWindow(tester, size: size, name: 'move');
      await tester.tap(find.text('Доставка'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Без адреса пересаживать в доставку нельзя — как и раньше.
      final move = tester.widget<GlassPrimaryButton>(
        find.byType(GlassPrimaryButton),
      );
      expect(move.onPressed, isNull);
    });
  }
}

@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/pay_glass_support.dart';
import '../support/preview_fonts.dart';
import '../support/shift_glass_support.dart';

/// Открытие и закрытие смены — снимки для сравнения с макетами
/// `GlassShiftOpen.png` и `GlassShift.png` (правая карточка «Пересчёт кассы»).
///
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens test/preview/shift_glass_preview_test.dart
void main() {
  setUpAll(loadPreviewFonts);

  Future<void> type(WidgetTester tester, String keys) async {
    for (final k in keys.split('')) {
      await tester.tap(
        find.descendant(of: find.byType(GlassNumpad), matching: find.text(k)),
      );
    }
    await tester.pumpAndSettle();
  }

  for (final size in const [glassWide, glassNarrow]) {
    final tag = sizeTag(size);

    testWidgets('открыть смену, $tag', (tester) async {
      await pumpShiftDialogs(tester, size, softShadows: true);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await type(tester, '1380');
      await glassSnap(tester, 'shift_glass_open_$tag.png');
    });

    testWidgets('закрыть смену со сверкой, $tag', (tester) async {
      await pumpShiftDialogs(
        tester,
        size,
        shift: shiftWithDrawer(),
        softShadows: true,
      );
      await tester.tap(find.text('close'));
      await tester.pumpAndSettle();
      await type(tester, '5360');
      await tester.tap(find.byKey(const ValueKey('counted-card')));
      await tester.pumpAndSettle();
      await type(tester, '4730');
      await glassSnap(tester, 'shift_glass_close_$tag.png');
    });
  }

  testWidgets('закрыть смену, расшифровка раскрыта, 1366', (tester) async {
    await pumpShiftDialogs(
      tester,
      glassWide,
      shift: shiftWithDrawer(),
      softShadows: true,
    );
    await tester.tap(find.text('close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ожидается в кассе'));
    await tester.pumpAndSettle();
    await glassSnap(tester, 'shift_glass_close_breakdown_1366.png');
  });
}

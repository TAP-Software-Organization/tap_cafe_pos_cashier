@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/glass_order_windows.dart';
import '../support/preview_fonts.dart';

/// Окна заказа в облике «Стекло» картинками — сравнить глазами с макетами
/// `GlassMove.png`, `GlassSplit.png`, `GlassBill.png`, `GlassCourier.png`,
/// `GlassVoid.png`, `GlassTableTime.png`.
///
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens
///                 test/preview/glass_window_preview_test.dart
const _wide = Size(1366, 768);
const _narrow = Size(1024, 768);

/// Снимает экран в файл и возвращает тени как были: тест, который оставил
/// отладочную переменную изменённой, Flutter считает упавшим.
Future<void> _snap(String file) async {
  try {
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  } finally {
    debugDisableShadows = true;
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final name in glassOrderWindows.keys) {
    for (final (size, tag) in const [(_wide, '1366'), (_narrow, '1024')]) {
      testWidgets('окно «$name», $tag', (tester) async {
        // В тестах тени рисуются без размытия; снимку нужны мягкие.
        debugDisableShadows = false;
        try {
          await pumpGlassWindow(tester, size: size, name: name);
          await glassWindowPose[name]?.call(tester);
          await tester.pumpAndSettle();
        } catch (_) {
          debugDisableShadows = true;
          rethrow;
        }
        await _snap('glass_window_${name}_$tag.png');
      });
    }
  }
}

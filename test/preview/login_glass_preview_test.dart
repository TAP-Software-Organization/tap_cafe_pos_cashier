@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/login_glass_support.dart';
import '../support/pay_glass_support.dart';
import '../support/preview_fonts.dart';

/// Вход — снимки для сравнения с макетом `GlassLogin.png`.
///
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens test/preview/login_glass_preview_test.dart
void main() {
  setUpAll(loadPreviewFonts);

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Zakazet',
      packageName: 'com.tap.console',
      version: '1.6.79',
      buildNumber: '102',
      buildSignature: '',
    );
  });

  for (final size in const [glassWide, glassNarrow]) {
    final tag = sizeTag(size);

    testWidgets('первый запуск, $tag', (tester) async {
      await pumpFirstRun(tester, size, softShadows: true);
      await tester.enterText(find.byType(TextField).first, '65123456');
      await tester.enterText(find.byType(TextField).last, 'hunter2');
      await tester.tap(find.byKey(const ValueKey('setup-understood')));
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await glassSnap(tester, 'login_glass_first_run_$tag.png');
    });

    testWidgets('первый запуск: телефон цифровой панелью, $tag', (
      tester,
    ) async {
      addTearDown(GlassKeyboardController.instance.hide);
      await pumpFirstRun(tester, size, softShadows: true);
      await tester.tap(find.byType(GlassTextField).first);
      await tester.pumpAndSettle();
      await glassSnap(tester, 'login_glass_first_run_numpad_$tag.png');
    });

    testWidgets('вход по PIN, $tag', (tester) async {
      await pumpLogin(tester, size, softShadows: true);
      for (final d in '651234561234'.split('')) {
        await tester.tap(find.widgetWithText(InkWell, d).first);
        await tester.pump();
      }
      await tester.pumpAndSettle();
      await glassSnap(tester, 'login_glass_pin_$tag.png');
    });
  }

  testWidgets('вход по паролю, 1366', (tester) async {
    await pumpLogin(tester, glassWide, softShadows: true);
    await tester.tap(find.text('Войти по паролю'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '65123456');
    await tester.enterText(find.byType(TextField).last, 'hunter2');
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await glassSnap(tester, 'login_glass_password_1366.png');
  });

  testWidgets('вход по паролю: клавиатура открыта, 1024', (tester) async {
    addTearDown(GlassKeyboardController.instance.hide);
    await pumpLogin(tester, glassNarrow, softShadows: true);
    await tester.tap(find.text('Войти по паролю'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '65123456');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(GlassTextField).last);
    await tester.pumpAndSettle();
    for (final ch in ['п', 'а', 'р', 'о']) {
      await tester.tap(
        find
            .descendant(of: find.byType(GlassKeyboard), matching: find.text(ch))
            .last,
      );
    }
    await tester.pumpAndSettle();
    await glassSnap(tester, 'login_glass_password_keyboard_1024.png');
    GlassKeyboardController.instance.hide();
    await tester.pumpAndSettle();
  });
}

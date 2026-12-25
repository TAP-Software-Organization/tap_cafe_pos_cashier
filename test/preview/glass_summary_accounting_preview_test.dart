@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/accounting/accounting_tab_screen.dart';
import 'package:tap_console/screens/summary_tab_screen.dart';
import 'package:tap_console/utils/glass_prefs.dart';

import '../support/glass_summary_acc_fixture.dart';
import '../support/preview_fonts.dart';

/// «Сводка» и «Бухгалтерия» «Стекла» картинками — сравнить с
/// `GlassSummary.png`, `GlassAccounting.png`, `GlassAcc*.png`.
///
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens
///                 test/preview/glass_summary_accounting_preview_test.dart
const _wide = Size(1366, 768);
const _narrow = Size(1024, 768);

Future<void> _snap(String file) async {
  try {
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  } finally {
    debugDisableShadows = true;
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  for (final (size, tag) in const [(_wide, '1366'), (_narrow, '1024')]) {
    testWidgets('сводка, $tag', (tester) async {
      debugDisableShadows = false;
      await pumpGlassSummary(tester, size: size);
      await _snap('glass_summary_$tag.png');
    });

    testWidgets('сводка, пролистана до кухни, $tag', (tester) async {
      debugDisableShadows = false;
      await pumpGlassSummary(tester, size: size);
      await tester.drag(
        find.descendant(
          of: find.byType(SummaryTabScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      await _snap('glass_summary_scrolled_$tag.png');
    });

    for (final section in AccSection.values) {
      testWidgets('бухгалтерия ${section.name}, $tag', (tester) async {
        debugDisableShadows = false;
        await pumpGlassAccounting(tester, size: size, section: section);
        await _snap('glass_acc_${section.name}_$tag.png');
      });
    }

    testWidgets('бухгалтерия, новый расход, $tag', (tester) async {
      debugDisableShadows = false;
      await pumpGlassAccounting(tester, size: size);
      await tester.tap(find.byKey(const ValueKey('acc-add-expense')));
      await tester.pumpAndSettle();
      await _snap('glass_acc_expense_new_$tag.png');
    });
  }
}

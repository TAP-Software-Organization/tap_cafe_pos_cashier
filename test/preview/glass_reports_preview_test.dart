@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/reports/reports_tab_screen.dart';
import 'package:tap_console/utils/glass_prefs.dart';

import '../support/glass_reports_fixture.dart';
import '../support/preview_fonts.dart';

/// Отчёты «Стекла» картинками, на подставном боксе с цифрами макетов —
/// чтобы сравнить глазами с `GlassReports.png`, `GlassRep*.png`.
///
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens
///                 test/preview/glass_reports_preview_test.dart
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
    for (final s in ReportSection.values) {
      testWidgets('отчёт ${s.name}, $tag', (tester) async {
        debugDisableShadows = false;
        await pumpGlassReports(
          tester,
          size: size,
          // «Общий отчёт» открыт за текущую смену: бокс отдаёт её одну.
          answers: s == ReportSection.complex
              ? glassReportAnswersOneShift()
              : null,
        );
        if (s != ReportSection.sales) await openGlassReport(tester, s);
        await _snap('glass_rep_${s.name}_$tag.png');
      });
    }

    testWidgets('общий отчёт, низ: касса с внесением и изъятием, $tag', (
      tester,
    ) async {
      debugDisableShadows = false;
      await pumpGlassReports(
        tester,
        size: size,
        answers: glassReportAnswersOneShift(
          cashIn: '500.00',
          cashOut: '2000.00',
          expected: '6780.00',
        ),
      );
      await openGlassReport(tester, ReportSection.complex);
      await tester.ensureVisible(find.byKey(const ValueKey('complex-till')));
      await tester.pumpAndSettle();
      await _snap('glass_rep_complex_till_$tag.png');
    });

    for (final (view, name) in const [
      ('Остатки', 'balances'),
      ('Приход', 'receipts'),
      ('Инвентаризация', 'counts'),
      ('Движения', 'movements'),
      ('Списания', 'waste'),
    ]) {
      testWidgets('склад, $name, $tag', (tester) async {
        debugDisableShadows = false;
        await pumpGlassReports(tester, size: size);
        await openGlassReport(tester, ReportSection.stock);
        await openStockView(tester, view);
        await _snap('glass_rep_stock_${name}_$tag.png');
      });
    }

    testWidgets('блюда одной категории, $tag', (tester) async {
      debugDisableShadows = false;
      await pumpGlassReports(tester, size: size);
      await openGlassReport(tester, ReportSection.dishes);
      await tester.tap(find.text('Шашлыки').first);
      await tester.pumpAndSettle();
      await _snap('glass_rep_dishes_category_$tag.png');
    });

    testWidgets('продажи по каналам, $tag', (tester) async {
      debugDisableShadows = false;
      await pumpGlassReports(tester, size: size);
      if (find.text('По каналам').hitTestable().evaluate().isEmpty) {
        await tester.tap(find.text('Ещё').last);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('По каналам').hitTestable().last);
      await tester.pumpAndSettle();
      await _snap('glass_rep_sales_channels_$tag.png');
    });

    testWidgets('продажи по часам, $tag', (tester) async {
      debugDisableShadows = false;
      await pumpGlassReports(tester, size: size);
      if (find.text('По часам').hitTestable().evaluate().isEmpty) {
        await tester.tap(find.text('Ещё').last);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('По часам').hitTestable().last);
      await tester.pumpAndSettle();
      await _snap('glass_rep_sales_hours_$tag.png');
    });
  }
}

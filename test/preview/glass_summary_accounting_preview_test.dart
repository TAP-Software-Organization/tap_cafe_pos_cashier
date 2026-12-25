@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/models/report_json.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/accounting/accounting_tab_screen.dart';
import 'package:tap_console/utils/glass_prefs.dart';

import '../support/accounting_fake_box.dart';
import '../support/glass_summary_acc_fixture.dart';
import '../support/preview_fonts.dart';

/// «Сводка» и «Бухгалтерия» «Стекла» картинками — сравнить с
/// `GlassSummary.png`, `GlassAccounting.png`, `GlassAcc*.png`.
///
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens
///                 test/preview/glass_summary_accounting_preview_test.dart
const _wide = Size(1366, 768);
const _narrow = Size(1024, 768);

/// Месяц с излишком в кассе: слагаемые неотрицательные, равенство со
/// знаками. С недостачей (общий набор) полоса — ряд чисел без знаков.
class _Surplus extends AccFakeBox {
  @override
  Future<ReportJson> request(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, dynamic>? body,
  }) async {
    if (method == 'GET' && path == '/accounting/profit') {
      calls.add((method, path, query, body));
      return ReportJson({
        ...profit,
        'totals': line(25000, 9200, 9580, cashDiff: 20),
      });
    }
    return super.request(method, path, query: query, body: body);
  }
}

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

    for (final section in AccSection.values) {
      testWidgets('бухгалтерия ${section.name}, $tag', (tester) async {
        debugDisableShadows = false;
        await pumpGlassAccounting(tester, size: size, section: section);
        if (section == AccSection.payroll) {
          // Как на макете: сотрудник выбран, плитки действуют на него.
          await tester.tap(find.text('Аманов Мерет').first);
          await tester.pumpAndSettle();
        }
        await _snap('glass_acc_${section.name}_$tag.png');
      });
    }

    testWidgets('зарплата, никто не выбран, $tag', (tester) async {
      debugDisableShadows = false;
      await pumpGlassAccounting(
        tester,
        size: size,
        section: AccSection.payroll,
      );
      await _snap('glass_acc_payroll_none_$tag.png');
    });

    testWidgets('прибыль, излишек в кассе: равенство со знаками, $tag', (
      tester,
    ) async {
      debugDisableShadows = false;
      await pumpGlassAccounting(
        tester,
        size: size,
        section: AccSection.profit,
        box: _Surplus(),
      );
      await _snap('glass_acc_profit_signs_$tag.png');
    });

    testWidgets('бухгалтерия, новый расход, $tag', (tester) async {
      debugDisableShadows = false;
      await pumpGlassAccounting(tester, size: size);
      await tester.tap(find.byKey(const ValueKey('acc-add-expense')));
      await tester.pumpAndSettle();
      await _snap('glass_acc_expense_new_$tag.png');
    });
  }
}

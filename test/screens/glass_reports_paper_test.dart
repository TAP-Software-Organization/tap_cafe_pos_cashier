import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/printing/paper.dart';
import 'package:tap_console/printing/report_paper.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/reports/report_kit.dart';
import 'package:tap_console/screens/reports/reports_tab_screen.dart';
import 'package:tap_console/utils/glass_prefs.dart';

import '../support/glass_reports_fixture.dart';

/// Печатный лист каждого отчёта — слово в слово тот, что был до перекладки
/// экранов на «Стекло».
///
/// Экран отчёта можно раскладывать как угодно, лист при этом меняться не
/// должен: он собирается из прежнего набора виджетов, который лежит в дереве
/// невидимым. Здесь лист каждого раздела записан текстом в
/// `test/screens/paper/<раздел>.txt` и сверяется с тем, что печать собирает
/// сейчас.
///
/// Лист поменяли намеренно — перезаписать:
///   UPDATE_PAPER=1 flutter test test/screens/glass_reports_paper_test.dart
String paperText(List<PaperBlock> blocks) {
  final out = StringBuffer();
  for (final b in blocks) {
    switch (b) {
      case PaperTitle t:
        out.writeln('## ${t.text}');
      case PaperFacts f:
        out.writeln('FACTS');
        for (final (label, value) in f.items) {
          out.writeln('  $label = $value');
        }
      case PaperTable t:
        out.writeln(
          'TABLE${t.headless ? ' headless' : ''}'
          '${t.bold.isEmpty ? '' : ' bold=${(t.bold.toList()..sort()).join(',')}'}',
        );
        out.writeln(
          '  cols: ${[for (final c in t.columns) '${c.label}/${c.flex}${c.numeric ? 'n' : ''}'].join(' | ')}',
        );
        for (final r in t.rows) {
          out.writeln('  ${r.join(' | ')}');
        }
        if (t.totals != null) out.writeln('  = ${t.totals!.join(' | ')}');
    }
  }
  return out.toString();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  final update = Platform.environment['UPDATE_PAPER'] == '1';

  for (final s in ReportSection.values) {
    testWidgets('лист отчёта «${s.name}» прежний', (tester) async {
      await pumpGlassReports(tester, size: const Size(1366, 768));
      if (s != ReportSection.sales) await openGlassReport(tester, s);
      final body = find.byKey(ValueKey(s));
      expect(body, findsOneWidget);
      final text = paperText(harvestPaper(tester.element(body)));
      final file = File('test/screens/paper/${s.name}.txt');
      if (update) {
        file.parent.createSync(recursive: true);
        file.writeAsStringSync(text);
        return;
      }
      expect(text, isNotEmpty);
      expect(text, file.readAsStringSync(), reason: 'лист «${s.name}»');
    });
  }

  // Блюда одной категории: свой лист — цифры категории и её таблица.
  testWidgets('лист категории блюд прежний', (tester) async {
    await pumpGlassReports(tester, size: const Size(1366, 768));
    await openGlassReport(tester, ReportSection.dishes);
    await tester.tap(find.text('Шашлыки').first);
    await tester.pumpAndSettle();
    final body = find.byType(RpBody, skipOffstage: false).last;
    final text = paperText(harvestPaper(tester.element(body)));
    final file = File('test/screens/paper/dishes_category.txt');
    if (update) {
      file.writeAsStringSync(text);
      return;
    }
    expect(text, isNotEmpty);
    expect(text, file.readAsStringSync());
  });
}

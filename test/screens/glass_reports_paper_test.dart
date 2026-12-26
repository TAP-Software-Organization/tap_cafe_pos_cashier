import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/printing/paper.dart';
import 'package:tap_console/printing/report_paper.dart';
import 'package:tap_console/providers/language_provider.dart';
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
/// Лист берётся боевым путём: тест жмёт «Печать» и перехватывает то, что
/// ушло бы в окно печати, — заголовок, подпись периода и блоки листа.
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

/// Нажать «Печать» и вернуть лист текстом: заголовок, период, блоки.
Future<String> printedPaper(WidgetTester tester) async {
  String? got;
  debugPaperTap = (title, period, blocks) {
    got = '# $title\n# $period\n${paperText(blocks)}';
  };
  addTearDown(() => debugPaperTap = null);
  await tester.tap(find.text('Печать').hitTestable().last);
  await tester.pumpAndSettle();
  debugPaperTap = null;
  expect(got, isNotNull, reason: 'печать ничего не отправила');
  return got!;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  final update = Platform.environment['UPDATE_PAPER'] == '1';

  void check(String name, String text) {
    final file = File('test/screens/paper/$name.txt');
    if (update) {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(text);
      return;
    }
    expect(text, isNotEmpty);
    // На Windows git выдаёт эталон с концами строк \r\n: сравниваем текст
    // листа, а не то, как файл лёг на диск.
    final expected = file.readAsStringSync().replaceAll('\r\n', '\n');
    expect(text, expected, reason: 'лист «$name»');
  }

  for (final s in ReportSection.values) {
    testWidgets('лист отчёта «${s.name}» прежний', (tester) async {
      await pumpGlassReports(tester, size: const Size(1366, 768));
      if (s != ReportSection.sales) await openGlassReport(tester, s);
      check(s.name, await printedPaper(tester));
    });
  }

  // Склад: у каждого из шести видов свой лист (оборотная ведомость — лист
  // раздела выше). Эталоны сняты до перекладки экрана «Склад» на «Стекло».
  for (final (view, name) in const [
    ('Остатки', 'balances'),
    ('Приход', 'receipts'),
    ('Инвентаризация', 'counts'),
    ('Движения', 'movements'),
    ('Списания', 'waste'),
  ]) {
    testWidgets('лист склада «$name» прежний', (tester) async {
      await pumpGlassReports(tester, size: const Size(1366, 768));
      await openGlassReport(tester, ReportSection.stock);
      await openStockView(tester, view);
      check('stock_$name', await printedPaper(tester));
    });
  }

  // Блюда одной категории: свой лист — заголовок с названием категории,
  // период, цифры категории и её таблица. Печатается той же «Печатью».
  testWidgets('лист категории блюд прежний', (tester) async {
    await pumpGlassReports(tester, size: const Size(1366, 768));
    await openGlassReport(tester, ReportSection.dishes);
    await tester.tap(find.text('Шашлыки').first);
    await tester.pumpAndSettle();
    check('dishes_category', await printedPaper(tester));
  });
}

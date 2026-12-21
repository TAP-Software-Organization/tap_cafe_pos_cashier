// Печать отчётов на A4.
//
// Лист собирается из того самого отчёта, который кассир видит на экране: мы
// обходим его виджеты и забираем данные, а не строим бумажную копию каждого
// отчёта отдельно. Иначе одиннадцать отчётов означали бы одиннадцать вторых
// описаний, которые расходятся с первыми при первой же правке — и печать
// тихо врала бы о выручке (Расул, 21 дек 2026).
//
// Поэтому новый отчёт печатается сам, ничего для этого не делая: достаточно
// того, что он собран из общих кирпичей report_kit.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;

import '../screens/reports/report_kit.dart';
import 'paper.dart';

/// Кусок листа: заголовок, таблица или строка показателей.
sealed class PaperBlock {
  const PaperBlock();
}

/// Заголовок раздела — то же, что подпись панели на экране.
class PaperTitle extends PaperBlock {
  const PaperTitle(this.text);
  final String text;
}

/// Показатели: выручка, чеки, средний чек. На бумаге это строка пар, а не
/// плитки: плитки хороши пальцу, а глазу на листе нужна строка.
class PaperFacts extends PaperBlock {
  const PaperFacts(this.items);
  final List<(String label, String value)> items;
}

/// Таблица отчёта как есть: те же колонки, те же строки.
class PaperTable extends PaperBlock {
  const PaperTable({required this.columns, required this.rows, this.totals});

  final List<PaperCol> columns;
  final List<List<String>> rows;
  final List<String>? totals;
}

/// Текст ячейки отчёта.
///
/// Ячейка бывает строкой или виджетом: число жирным, две строки с подписью.
/// Каждый такой виджет свой текст хранит, и бумаге нужен именно он. Чужой
/// виджет, которого мы не знаем, даёт пустую ячейку — пустое место честнее
/// слова «Instance of».
String rpCellText(Object? cell) => switch (cell) {
  null => '',
  String s => s,
  RpStrong s => s.text,
  // Подпись идёт следом за главным: «Стол 5 · 19:12» — на экране это две
  // строки, на бумаге одна ячейка, и терять половину нельзя.
  RpTwoLine t =>
    t.sub == null || t.sub!.isEmpty ? t.main : '${t.main} · ${t.sub}',
  Text t => t.data ?? '',
  _ => '',
};

/// Собирает лист из отчёта, который сейчас на экране.
///
/// Обходим живое дерево, а не описание: отчёт приходит с бокса и строится
/// после загрузки, так что в описании его ещё нет — там один крутящийся
/// кружок.
///
/// Данные берём из самих виджетов, не из нарисованных строк: экран рисует
/// первую сотню строк журнала и кнопку «ещё», а в виджете лежат все. Лист и
/// нужен тогда, когда журнал смотрят целиком.
List<PaperBlock> harvestPaper(BuildContext context) {
  final blocks = <PaperBlock>[];
  final facts = <(String, String)>[];

  void flushFacts() {
    if (facts.isEmpty) return;
    blocks.add(PaperFacts(List.of(facts)));
    facts.clear();
  }

  void walk(Element element) {
    switch (element.widget) {
      case RpPanel p:
        flushFacts();
        blocks.add(PaperTitle(p.title));
      case RpTable t:
        flushFacts();
        blocks.add(
          PaperTable(
            columns: [
              for (final c in t.columns)
                PaperCol(c.label, flex: c.flex, numeric: c.numeric),
            ],
            rows: [
              for (final row in t.rows)
                [for (final cell in row) rpCellText(cell)],
            ],
            totals: t.totals == null
                ? null
                : [for (final cell in t.totals!) cell ?? ''],
          ),
        );
        // Внутрь таблицы не идём: её строки мы уже забрали, а под ней лежат
        // те же числа, разложенные по ячейкам.
        return;
      case RpKpi k:
        facts.add((k.label, k.value));
        return;
      case RpEmpty _:
        // Пустой раздел так и остаётся пустым: заголовок уже сказал, чего
        // именно нет.
        return;
      case _:
        break;
    }
    element.visitChildren(walk);
  }

  context.visitChildElements(walk);
  flushFacts();
  return blocks;
}

/// Лист отчёта.
///
/// Вертится, когда колонок больше шести: таблица журнала на книжном листе
/// сжимает названия в столбик по букве. Решаем по самой широкой таблице —
/// лист один, и вертеть его по частям нельзя.
Future<Uint8List> reportPdf({
  required Paper paper,
  required String title,
  required String cafe,
  required List<PaperBlock> blocks,
  String? period,
  String? printedBy,
  String? locale,
}) {
  final widest = blocks.whereType<PaperTable>().fold<int>(
    0,
    (n, t) => t.columns.length > n ? t.columns.length : n,
  );

  return paper.buildPages(
    head: PaperHead(
      title: title,
      cafe: cafe,
      subtitle: period,
      printedBy: printedBy,
      locale: locale,
    ),
    landscape: widest > 6,
    content: (p) => [
      for (final (i, block) in blocks.indexed)
        ..._paint(p, block, first: i == 0),
    ],
  );
}

List<pw.Widget> _paint(Paper paper, PaperBlock block, {required bool first}) {
  switch (block) {
    case PaperTitle t:
      return [
        // Перед заголовком воздух, но не на самом верху листа: там его уже
        // дала шапка.
        if (!first) pw.SizedBox(height: 14),
        pw.Text(t.text, style: paper.titleStyle),
        pw.SizedBox(height: 6),
      ];
    case PaperFacts f:
      return [
        if (!first) pw.SizedBox(height: 10),
        // Показатели идут строкой и переносятся, как слова: их бывает три, а
        // бывает восемь, и колонки под них не напасёшься.
        pw.Wrap(
          spacing: 18,
          runSpacing: 6,
          children: [
            for (final (label, value) in f.items)
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Text(label, style: paper.mutedStyle),
                  pw.Text(value, style: paper.strongStyle),
                ],
              ),
          ],
        ),
        pw.SizedBox(height: 10),
      ];
    case PaperTable t:
      // Пустую таблицу на бумагу не выносим: строка «ничего нет» под
      // заголовком говорит то же, не притворяясь таблицей.
      if (t.rows.isEmpty) {
        return [pw.Text('—', style: paper.bodyStyle), pw.SizedBox(height: 4)];
      }
      return [paper.tableOf(t.columns, t.rows, t.totals)];
  }
}

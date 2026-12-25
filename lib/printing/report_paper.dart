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

import '../widgets/ds/ds_badge.dart';

import '../screens/reports/report_kit.dart';
import 'paper.dart';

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
  // Значок — это буква в кружке: класс ABC, состояние заказа. На бумаге
  // кружок не нужен, буква нужна.
  DsBadge b => b.label,
  // Обёртки вокруг ячейки — подсказка при наведении, выравнивание, отступ.
  // На бумаге они ничего не значат, а число внутри значит всё: без этого
  // «Погашено» в долгах печаталось пустым столбцом.
  Tooltip t => rpCellText(t.child),
  Padding t => rpCellText(t.child),
  Align t => rpCellText(t.child),
  Expanded t => rpCellText(t.child),
  Flexible t => rpCellText(t.child),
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
  final lines = <(String, String, bool)>[];

  void flushLines() {
    if (lines.isEmpty) return;
    // Строки идут подряд и читаются вместе — это одна таблица, а не десяток
    // отдельных. Названий у колонок нет: строка сама себя объясняет.
    blocks.add(
      PaperTable(
        columns: const [
          PaperCol('', flex: 7),
          PaperCol('', flex: 3, numeric: true),
        ],
        rows: [
          for (final (label, value, _) in lines) [label, value],
        ],
        bold: {
          for (final (i, line) in lines.indexed)
            if (line.$3) i,
        },
        headless: true,
      ),
    );
    lines.clear();
  }

  void flushFacts() {
    flushLines();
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
      case RpLine l:
        // Подпункт на бумаге остаётся подпунктом: без отступа «из них
        // картой» встаёт вровень со своим итогом.
        lines.add((l.indent ? '    ${l.label}' : l.label, l.value, l.strong));
        return;
      case RpBarList b:
        // Полоски на бумаге не нужны: их длину всё равно читают по числу
        // рядом. Доля остаётся — ради неё на полоски и смотрят.
        flushFacts();
        final sum = b.rows.fold<double>(0, (s, r) => s + r.value.abs());
        blocks.add(
          PaperTable(
            columns: const [
              PaperCol('', flex: 8),
              PaperCol('', flex: 3, numeric: true),
              PaperCol('', flex: 2, numeric: true),
            ],
            rows: [
              for (final r in b.rows) ...[
                [
                  r.sub == null ? r.label : '${r.label} · ${r.sub}',
                  b.format(r.value),
                  sum == 0 ? '' : '${(r.value.abs() / sum * 100).round()}%',
                ],
                // Папка на бумаге всегда раскрыта: разворачивать нечего, а
                // лист без её категорий — половина ответа. Доля считается от
                // папки, как и на экране.
                for (final c in r.children)
                  [
                    '    ${c.sub == null ? c.label : '${c.label} · ${c.sub}'}',
                    b.format(c.value),
                    r.value == 0
                        ? ''
                        : '${(c.value.abs() / r.value.abs() * 100).round()}%',
                  ],
              ],
            ],
            // Колонки без названий: серая полоса над ними читается как
            // потерянные заголовки, а их никогда и не было.
            headless: true,
          ),
        );
        return;
      case RpColumns c:
        // Столбики по дням — это ряд «день: сколько»; на листе он читается
        // таблицей, и каждый день виден числом, а не высотой.
        flushFacts();
        blocks.add(
          PaperTable(
            columns: const [
              PaperCol('', flex: 6),
              PaperCol('', flex: 4, numeric: true),
            ],
            rows: [
              for (final d in c.data)
                [d.label, (c.figure ?? rpPaperMoney)(d.value)],
            ],
            headless: true,
          ),
        );
        return;
      case RpEmpty _:
        flushLines();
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
  flushLines();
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
        ...paintBlock(p, block, first: i == 0),
    ],
  );
}

/// Тестам: что ушло бы на печать — заголовок, подпись периода и блоки листа.
/// Пока задано, печать отдаёт лист сюда и окна предпросмотра не открывает.
void Function(String title, String period, List<PaperBlock> blocks)?
debugPaperTap;

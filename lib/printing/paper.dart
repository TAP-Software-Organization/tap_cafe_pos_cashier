// Бумажные документы кассы: A4 для обычного принтера.
//
// Чековая лента отвечает на вопрос смены — сколько денег в ящике, — и живёт
// в боксе, командами ESC/POS. Эти документы отвечают на другие вопросы:
// сколько товара на полке, что привёз поставщик, что подписал кладовщик. Их
// носят, в них пишут ручкой и их подшивают, поэтому они лист, а не лента
// (Расул, 21 дек 2026).

import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Язык даты на бумаге. Туркменского в intl нет, и дата на нём вышла бы
/// английской — для туркменской кассы ближе русский месяц, который в
/// Туркменистане читают все.
String paperLocale(String? language) => switch (language) {
  'en' => 'en',
  _ => 'ru',
};

/// Шапка любого нашего листа: кто, что и когда.
class PaperHead {
  const PaperHead({
    required this.title,
    required this.cafe,
    this.subtitle,
    this.printedBy,
    this.locale,
  });

  /// Язык кассы: на нём и пишется дата. Без него intl берёт английский, и
  /// под русским заголовком стояло бы «21 December 2026».
  final String? locale;

  /// Название документа: «Ведомость инвентаризации».
  final String title;

  /// Чьё это кафе — его и спросят, если лист потеряется.
  final String cafe;

  /// Склад, период, поставщик — то, что уточняет заголовок.
  final String? subtitle;

  /// Кто печатал. На документе, который понесут в зал, это важнее времени
  /// печати: спрашивать будут с человека.
  final String? printedBy;
}

/// Колонка таблицы на бумаге. Ширина в долях, как на экране, но числа
/// прижаты вправо — столбик цифр читают по последней цифре, не по первой.
class PaperCol {
  const PaperCol(this.label, {this.flex = 2, this.numeric = false});

  final String label;
  final int flex;
  final bool numeric;
}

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
  const PaperTable({
    required this.columns,
    required this.rows,
    this.totals,
    this.bold = const {},
    this.headless = false,
  });

  final List<PaperCol> columns;
  final List<List<String>> rows;
  final List<String>? totals;

  /// Номера строк, которые выделены: итоги среди слагаемых.
  final Set<int> bold;

  /// Таблица без шапки — когда колонки без названий и строка сама себя
  /// объясняет: «Наличными … 4254.40».
  final bool headless;
}

/// Готовый лист: шрифт, поля, шапка на каждой странице, номера страниц.
///
/// Шрифт берём свой, не встроенный в PDF: встроенные знают латиницу и
/// ломают кириллицу с туркменскими буквами — «Сюзьма» и «Çörek» на бумаге
/// превратились бы в пустые квадраты.
class Paper {
  Paper._(this._regular, this._bold);

  final pw.Font _regular;
  final pw.Font _bold;

  static Paper? _loaded;

  /// Шрифты читаются с диска один раз на запуск: кассир печатает ведомость
  /// по многу раз за инвентаризацию, и каждый раз ждать мегабайта незачем.
  static Future<Paper> load() async {
    final cached = _loaded;
    if (cached != null) return cached;
    // Названия месяцев по-русски intl держит отдельно и загружает по
    // требованию: без этого «21 декабря» вышло бы «21 December», а на
    // неизвестной локали формат и вовсе падает.
    await initializeDateFormatting('ru');
    final regular = await rootBundle.load(
      'assets/fonts/inter/InterDisplay-Regular.ttf',
    );
    final bold = await rootBundle.load(
      'assets/fonts/inter/InterDisplay-SemiBold.ttf',
    );
    final paper = Paper._(pw.Font.ttf(regular), pw.Font.ttf(bold));
    _loaded = paper;
    return paper;
  }

  pw.TextStyle get _cell => pw.TextStyle(font: _regular, fontSize: 9);
  pw.TextStyle get _cellBold => pw.TextStyle(font: _bold, fontSize: 9);

  /// Один документ: шапка, таблица, подпись.
  ///
  /// [signatures] — строки для подписей внизу последней страницы. Пустой
  /// список значит, что лист никто не заверяет: отчёт для себя подписи не
  /// просит, а ведомость без неё ничего не стоит.
  Future<Uint8List> build({
    required PaperHead head,
    required List<PaperCol> columns,
    required List<List<String>> rows,
    List<String>? totals,
    List<String> signatures = const [],
    String? note,
    bool landscape = false,
  }) {
    final doc = pw.Document(title: head.title);
    final at = DateFormat(
      'd MMMM yyyy, HH:mm',
      paperLocale(head.locale),
    ).format(DateTime.now());

    doc.addPage(
      pw.MultiPage(
        pageFormat: landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 24, 24, 28),
        // Шапка повторяется на каждой странице: ведомость на тридцать
        // позиций уходит на второй лист, и без неё второй лист — это
        // безымянный столбик цифр.
        header: (context) => _header(head, at, context),
        footer: (context) => _footer(context),
        build: (context) => [
          _table(columns, rows, totals),
          if (note != null && note.trim().isNotEmpty) ...[
            pw.SizedBox(height: 10),
            pw.Text(note.trim(), style: _cell),
          ],
          if (signatures.isNotEmpty) _signatures(signatures),
        ],
      ),
    );

    return doc.save();
  }

  /// Лист из нескольких разделов: показатели, заголовки и таблицы подряд.
  /// Так печатается отчёт, где на одном листе и выручка плитками, и две-три
  /// таблицы под своими подписями.
  ///
  /// Что именно рисовать, говорит вызывающий: бумага знает про поля, шапку
  /// и страницы, а про устройство отчёта не знает — иначе лист с накладной
  /// тянул бы за собой весь report_kit.
  Future<Uint8List> buildPages({
    required PaperHead head,
    required List<pw.Widget> Function(Paper paper) content,
    bool landscape = false,
  }) async {
    final doc = pw.Document(title: head.title);
    final at = DateFormat(
      'd MMMM yyyy, HH:mm',
      paperLocale(head.locale),
    ).format(DateTime.now());

    doc.addPage(
      pw.MultiPage(
        pageFormat: landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 24, 24, 28),
        header: (context) => _header(head, at, context),
        footer: (context) => _footer(context),
        build: (context) => content(this),
      ),
    );

    return doc.save();
  }

  /// Стили и таблица для тех, кто собирает свой лист: вид у всех наших
  /// документов один, где бы их ни собирали.
  pw.TextStyle get bodyStyle => _cell;
  pw.TextStyle get strongStyle => _cellBold;
  pw.TextStyle get titleStyle => pw.TextStyle(font: _bold, fontSize: 12);
  pw.TextStyle get mutedStyle =>
      pw.TextStyle(font: _regular, fontSize: 8, color: PdfColors.grey700);

  /// Подписи для листа, собранного по частям.
  pw.Widget signaturesOf(List<String> names) => _signatures(names);

  pw.Widget tableOf(
    List<PaperCol> columns,
    List<List<String>> rows,
    List<String>? totals, {
    Set<int> bold = const {},
    bool headless = false,
  }) => _table(columns, rows, totals, bold: bold, headless: headless);

  pw.Widget _header(PaperHead head, String at, pw.Context context) {
    // На второй и дальше страницах — одна строка: что за документ и чей.
    // Полная шапка там отнимала бы четверть листа ради того, что уже
    // прочитали на первом.
    if (context.pageNumber > 1) {
      return pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 8),
        child: pw.Text('${head.title} · ${head.cafe}', style: _cell),
      );
    }

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 12),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(head.cafe, style: pw.TextStyle(font: _bold, fontSize: 11)),
          pw.SizedBox(height: 2),
          pw.Text(head.title, style: pw.TextStyle(font: _bold, fontSize: 15)),
          if (head.subtitle != null) ...[
            pw.SizedBox(height: 2),
            pw.Text(head.subtitle!, style: _cell),
          ],
          pw.SizedBox(height: 6),
          pw.Text(
            head.printedBy == null
                ? 'Напечатано $at'
                : 'Напечатано $at · ${head.printedBy}',
            style: pw.TextStyle(
              font: _regular,
              fontSize: 8,
              color: PdfColors.grey700,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Divider(height: 1, thickness: 0.7, color: PdfColors.grey600),
        ],
      ),
    );
  }

  pw.Widget _footer(pw.Context context) => pw.Container(
    alignment: pw.Alignment.centerRight,
    margin: const pw.EdgeInsets.only(top: 8),
    child: pw.Text(
      '${context.pageNumber} / ${context.pagesCount}',
      style: pw.TextStyle(
        font: _regular,
        fontSize: 8,
        color: PdfColors.grey700,
      ),
    ),
  );

  pw.Widget _table(
    List<PaperCol> columns,
    List<List<String>> rows,
    List<String>? totals, {
    Set<int> bold = const {},
    bool headless = false,
  }) {
    final widths = <int, pw.TableColumnWidth>{
      for (var i = 0; i < columns.length; i++)
        i: pw.FlexColumnWidth(columns[i].flex.toDouble()),
    };

    return pw.Table(
      columnWidths: widths,
      border: pw.TableBorder.all(width: 0.5, color: PdfColors.grey500),
      children: [
        if (!headless)
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey200),
            children: [
              for (final c in columns) _cellBox(c.label, c.numeric, bold: true),
            ],
          ),
        for (final (n, row) in rows.indexed)
          pw.TableRow(
            children: [
              for (var i = 0; i < columns.length; i++)
                _cellBox(
                  i < row.length ? row[i] : '',
                  columns[i].numeric,
                  bold: bold.contains(n),
                ),
            ],
          ),
        if (totals != null)
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey100),
            children: [
              for (var i = 0; i < columns.length; i++)
                _cellBox(
                  i < totals.length ? totals[i] : '',
                  columns[i].numeric,
                  bold: true,
                ),
            ],
          ),
      ],
    );
  }

  /// Ячейка. Высота задана снизу, а не жёстко: в графу для записи должна
  /// влезать цифра, написанная ручкой, а не только напечатанная.
  pw.Widget _cellBox(String text, bool numeric, {bool bold = false}) =>
      pw.Container(
        constraints: const pw.BoxConstraints(minHeight: 18),
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        alignment: numeric ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
        child: pw.Text(
          text,
          style: bold ? _cellBold : _cell,
          textAlign: numeric ? pw.TextAlign.right : pw.TextAlign.left,
        ),
      );

  /// Подписи: линия и подпись под ней, как в бумажной ведомости. Линия
  /// длиной во всю колонку — на ней пишут фамилию, а не ставят галочку.
  pw.Widget _signatures(List<String> names) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 24),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final name in names) ...[
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  height: 0.7,
                  color: PdfColors.grey600,
                  margin: const pw.EdgeInsets.only(bottom: 3, right: 16),
                ),
                pw.Text(
                  name,
                  style: pw.TextStyle(
                    font: _regular,
                    fontSize: 8,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

List<pw.Widget> paintBlock(
  Paper paper,
  PaperBlock block, {
  required bool first,
}) {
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
      return [
        paper.tableOf(
          t.columns,
          t.rows,
          t.totals,
          bold: t.bold,
          headless: t.headless,
        ),
      ];
  }
}

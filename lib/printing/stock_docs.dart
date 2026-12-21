// Складские документы на бумаге: ведомость инвентаризации и накладная
// прихода. Оба листа существуют потому, что склад считают и принимают
// руками, вдали от кассы: по полкам ходят с бумагой, а не с монитором.

import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/receiving.dart';
import 'paper.dart';

/// Число для бумаги: без хвоста из нулей, которых никто не пишет ручкой.
/// «2» вместо «2.000», но «0.5» остаётся «0.5».
String paperQty(num value) {
  final text = value.toStringAsFixed(3);
  final trimmed = text
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
  return trimmed.isEmpty ? '0' : trimmed;
}

/// Раздел ведомости: категория склада и её позиции.
class StocktakeGroup {
  const StocktakeGroup({required this.title, required this.lines});

  /// Название категории, как она подписана на экране. Пустое — позиции без
  /// категории: их не бывает много, но считать их всё равно надо.
  final String title;
  final List<CountLine> lines;
}

/// Ведомость инвентаризации: с чем кладовщик идёт к полкам.
///
/// Позиции разложены по категориям, каждая своей таблицей под своим
/// заголовком: по складу ходят полками, а не сплошным списком, и «молочное»
/// считают, стоя у холодильника (Расул, 21 дек 2026). Какие категории
/// печатать, решают при печати — считают обычно часть склада, а не весь.
///
/// [withExpected] — печатать ли учётный остаток. Решает кассир при каждой
/// печати, и у обоих ответов своя правда: с остатком считать быстрее, без
/// остатка — честнее, потому что не видно, какую цифру «надо» получить.
Future<Uint8List> stocktakeSheetPdf({
  required Paper paper,
  required String cafe,
  required String place,
  required List<StocktakeGroup> groups,
  required String language,

  /// Подпись единицы на языке кассы: «г», а не «G». Коды живут в базе, а в
  /// руках у кладовщика должен быть тот же текст, что на экране.
  required String Function(String code) unitLabel,
  bool withExpected = true,
  String? printedBy,
}) {
  final columns = <PaperCol>[
    const PaperCol('№', flex: 1),
    const PaperCol('Позиция', flex: 8),
    const PaperCol('Ед.', flex: 2),
    if (withExpected) const PaperCol('По учёту', flex: 3, numeric: true),
    // Пустая графа — это и есть смысл листа: в неё пишут то, что увидели
    // на полке.
    const PaperCol('Фактически', flex: 3, numeric: true),
  ];

  // Номера сквозные через все категории: ведомость одна, и «позиций 48»
  // внизу должно сходиться с последним номером.
  var number = 0;
  final blocks = <PaperBlock>[];
  for (final group in groups) {
    if (group.lines.isEmpty) continue;
    if (group.title.isNotEmpty) blocks.add(PaperTitle(group.title));
    blocks.add(
      PaperTable(
        columns: columns,
        rows: [
          for (final line in group.lines)
            [
              '${++number}',
              _name(line, language),
              unitLabel(line.unit),
              if (withExpected) paperQty(line.expectedQty),
              '',
            ],
        ],
      ),
    );
  }

  return paper.buildPages(
    head: PaperHead(
      title: 'Ведомость инвентаризации',
      cafe: cafe,
      subtitle: 'Склад: $place · позиций: $number',
      printedBy: printedBy,
      locale: language,
    ),
    content: (p) => [
      for (final (i, block) in blocks.indexed)
        ...paintBlock(p, block, first: i == 0),
      pw.SizedBox(height: 10),
      pw.Text(
        'Пересчитанное вписывайте в графу «Фактически». '
        'Пустая строка значит, что позицию не считали, а не что её нет.',
        style: p.bodyStyle,
      ),
      p.signaturesOf(const ['Считал', 'Проверил', 'Дата']),
    ],
  );
}

/// Накладная прихода: что привёз поставщик и на какую сумму.
///
/// Лист подписывают обе стороны, поэтому в нём есть всё, о чём спорят:
/// количество, цена за единицу и сумма строкой, а не только итог.
Future<Uint8List> receivingNotePdf({
  required Paper paper,
  required String cafe,
  required List<ReceivedLine> lines,
  String? supplier,
  String? number,
  DateTime? date,
  String? printedBy,
  String? locale,
}) {
  final columns = <PaperCol>[
    const PaperCol('№', flex: 1),
    const PaperCol('Позиция', flex: 7),
    const PaperCol('Ед.', flex: 2),
    const PaperCol('Кол-во', flex: 3, numeric: true),
    const PaperCol('Цена', flex: 3, numeric: true),
    const PaperCol('Сумма', flex: 3, numeric: true),
  ];

  var total = 0.0;
  final rows = <List<String>>[];
  for (final (i, line) in lines.indexed) {
    final sum = line.qty * line.price;
    total += sum;
    rows.add([
      '${i + 1}',
      line.name,
      line.unit,
      paperQty(line.qty),
      line.price.toStringAsFixed(2),
      sum.toStringAsFixed(2),
    ]);
  }

  final parts = <String>[
    if (supplier != null && supplier.trim().isNotEmpty) supplier.trim(),
    if (number != null && number.trim().isNotEmpty)
      'накладная № ${number.trim()}',
    DateFormat(
      'd MMMM yyyy',
      paperLocale(locale),
    ).format(date ?? DateTime.now()),
  ];

  return paper.build(
    head: PaperHead(
      title: 'Накладная прихода',
      cafe: cafe,
      subtitle: parts.join(' · '),
      printedBy: printedBy,
      locale: locale,
    ),
    columns: columns,
    rows: rows,
    // Итог стоит под колонкой суммы, а не отдельной строкой внизу: глаз
    // складывает столбик сверху вниз и там же ждёт ответа.
    totals: ['', 'Итого', '', '', '', total.toStringAsFixed(2)],
    signatures: const ['Сдал', 'Принял', 'Дата'],
  );
}

/// Название позиции на языке кассы: кладовщик читает ведомость на том же
/// языке, на котором видит склад на экране.
String _name(CountLine line, String language) => switch (language) {
  'ru' => line.nameRu ?? line.nameEn,
  'tk' || 'tm' => line.nameTm ?? line.nameEn,
  _ => line.nameEn,
};

/// Строка принятого товара — ровно то, что нужно бумаге, без внутренних
/// идентификаторов приёмки.
class ReceivedLine {
  const ReceivedLine({
    required this.name,
    required this.unit,
    required this.qty,
    required this.price,
  });

  final String name;
  final String unit;
  final double qty;
  final double price;
}

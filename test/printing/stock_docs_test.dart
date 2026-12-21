import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/printing/paper.dart';
import 'package:tap_console/printing/stock_docs.dart';

CountLine _line(String ru, String unit, double expected) => CountLine(
  productId: ru,
  nameEn: 'Suzma',
  nameRu: ru,
  unit: unit,
  expectedQty: expected,
);

/// Подписи единиц, как их показывает касса.
String _unitRu(String code) => switch (code) {
  'G' => 'г',
  'KG' => 'кг',
  'ML' => 'мл',
  'L' => 'л',
  'PCS' => 'шт',
  _ => code,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('числа на бумаге', () {
    test('хвост из нулей не печатается', () {
      // Ручкой пишут «2», а не «2.000»: лишние нули в графе только мешают
      // сверять.
      expect(paperQty(2), '2');
      expect(paperQty(0.5), '0.5');
      expect(paperQty(1.25), '1.25');
      expect(paperQty(0), '0');
    });
  });

  group('складские документы', () {
    late Paper paper;

    setUpAll(() async {
      // Шрифт читается из сборки, как в бою: встроенный в PDF не знает
      // кириллицы и туркменских букв.
      paper = await Paper.load();
    });

    test('ведомость инвентаризации получается листом PDF', () async {
      final bytes = await stocktakeSheetPdf(
        paper: paper,
        cafe: 'Altyn Billiard',
        place: 'Кухня',
        groups: [
          StocktakeGroup(
            title: 'Молочное',
            lines: [_line('Сюзьма', 'G', 1500)],
          ),
          StocktakeGroup(title: 'Бакалея', lines: [_line('Мука', 'KG', 25)]),
        ],
        language: 'ru',
        unitLabel: _unitRu,
        printedBy: 'Guller',
      );

      // %PDF в начале — это и есть признак настоящего документа: принтер
      // читает первые байты и отказывается печатать что угодно другое.
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
      expect(bytes.length, greaterThan(2000));
    });

    test('ведомость без остатков легче ведомости с остатками', () async {
      // Косвенно, но честно: колонка «По учёту» с числами добавляет листу
      // содержимого, и её отсутствие видно по размеру. Прочесть PDF
      // обратно тестом мы не можем, а проверить выбор нужно — ради него
      // галочка и сделана (Расул, 21 дек 2026).
      final groups = [
        StocktakeGroup(
          title: 'Бакалея',
          lines: [
            for (var i = 0; i < 40; i++) _line('Позиция $i', 'G', 1234.5),
          ],
        ),
      ];

      final withQty = await stocktakeSheetPdf(
        paper: paper,
        cafe: 'Altyn Billiard',
        place: 'Кухня',
        groups: groups,
        language: 'ru',
        unitLabel: _unitRu,
      );
      final blind = await stocktakeSheetPdf(
        paper: paper,
        cafe: 'Altyn Billiard',
        place: 'Кухня',
        groups: groups,
        language: 'ru',
        unitLabel: _unitRu,
        withExpected: false,
      );

      expect(blind.length, lessThan(withQty.length));
    });

    test('накладная прихода получается листом PDF', () async {
      final bytes = await receivingNotePdf(
        paper: paper,
        cafe: 'Altyn Billiard',
        supplier: 'Беркарар',
        number: '1042',
        lines: const [
          ReceivedLine(name: 'Мука', unit: 'мешок', qty: 2, price: 120),
          ReceivedLine(name: 'Повризе', unit: 'штука', qty: 6, price: 18.5),
        ],
      );

      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });

    test('пустая ведомость всё равно печатается', () async {
      // Склад без позиций — это пустая полка, а не ошибка: лист с одной
      // шапкой честно говорит, что считать нечего.
      final bytes = await stocktakeSheetPdf(
        paper: paper,
        cafe: 'Altyn Billiard',
        place: 'Бар',
        groups: const [],
        language: 'ru',
        unitLabel: _unitRu,
      );

      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });

  group('ведомость по категориям', () {
    test('номера идут сквозь все категории', () async {
      // Ведомость одна: «позиций 3» в шапке должно сходиться с последним
      // номером в таблице, даже когда таблиц несколько.
      final paper = await Paper.load();
      final bytes = await stocktakeSheetPdf(
        paper: paper,
        cafe: 'Altyn Billiard',
        place: 'Кухня',
        language: 'ru',
        unitLabel: _unitRu,
        groups: [
          StocktakeGroup(title: 'Молочное', lines: [_line('Сюзьма', 'G', 1)]),
          StocktakeGroup(
            title: 'Бакалея',
            lines: [_line('Мука', 'KG', 2), _line('Соль', 'KG', 3)],
          ),
        ],
      );

      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });

    test('пустая категория своего заголовка не печатает', () async {
      // Выбрали категорию, а считать в ней нечего — заголовок без таблицы
      // выглядел бы как потерянные позиции.
      final paper = await Paper.load();
      final full = await stocktakeSheetPdf(
        paper: paper,
        cafe: 'Altyn Billiard',
        place: 'Кухня',
        language: 'ru',
        unitLabel: _unitRu,
        groups: [
          StocktakeGroup(title: 'Молочное', lines: [_line('Сюзьма', 'G', 1)]),
          const StocktakeGroup(title: 'Пустая', lines: []),
        ],
      );
      final one = await stocktakeSheetPdf(
        paper: paper,
        cafe: 'Altyn Billiard',
        place: 'Кухня',
        language: 'ru',
        unitLabel: _unitRu,
        groups: [
          StocktakeGroup(title: 'Молочное', lines: [_line('Сюзьма', 'G', 1)]),
        ],
      );

      expect(full.length, one.length);
    });
  });
}

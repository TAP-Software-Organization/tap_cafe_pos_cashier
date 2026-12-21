import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/printing/paper.dart';
import 'package:tap_console/widgets/ds/ds_badge.dart';
import 'package:tap_console/printing/report_paper.dart';
import 'package:tap_console/screens/reports/report_kit.dart';

/// Отчёт, собранный из тех же кирпичей, что и настоящие: плитки сверху,
/// панель с таблицей под ними.
Widget _report() => RpBody(
  children: [
    const RpKpiGrid(
      children: [
        RpKpi(label: 'Выручка', value: '5714.92'),
        RpKpi(label: 'Чеков', value: '68'),
      ],
    ),
    RpPanel(
      title: 'Отменённые заказы',
      child: RpTable(
        columns: const [
          RpCol('Заказ'),
          RpCol('Причина', flex: 4),
          RpCol('Сумма', numeric: true),
        ],
        rows: const [
          [RpStrong('№24'), 'test', '23.00'],
          [RpStrong('№18'), 'гость передумал', '150.00'],
        ],
        totals: const ['Итого', null, '173.00'],
      ),
    ),
  ],
);

Future<List<PaperBlock>> _harvest(WidgetTester tester, Widget child) async {
  late BuildContext inner;
  LanguageProvider.instance.setLanguage('ru');
  await tester.pumpWidget(
    ChangeNotifierProvider<LanguageProvider>.value(
      value: LanguageProvider.instance,
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Builder(
              builder: (context) {
                inner = context;
                return child;
              },
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return harvestPaper(inner);
}

void main() {
  group('лист отчёта собирается из того, что на экране', () {
    testWidgets('плитки, заголовок и таблица попадают на лист', (tester) async {
      final blocks = await _harvest(tester, _report());

      expect(blocks.length, 3);
      expect(blocks[0], isA<PaperFacts>());
      expect(
        (blocks[0] as PaperFacts).items,
        containsAll(const [('Выручка', '5714.92'), ('Чеков', '68')]),
      );
      expect((blocks[1] as PaperTitle).text, 'Отменённые заказы');

      final table = blocks[2] as PaperTable;
      expect(table.columns.map((c) => c.label), ['Заказ', 'Причина', 'Сумма']);
      expect(table.rows.first, ['№24', 'test', '23.00']);
      // Пустая ячейка итогов остаётся пустой, а не словом «null».
      expect(table.totals, ['Итого', '', '173.00']);
    });

    testWidgets('числа в жирных ячейках не теряются', (tester) async {
      // Ячейка бывает виджетом, а не строкой: номер заказа печатают жирным.
      // Текст у виджета свой, и бумаге нужен именно он.
      final blocks = await _harvest(tester, _report());
      final table = blocks.whereType<PaperTable>().single;

      expect(table.rows.map((r) => r.first), ['№24', '№18']);
    });

    testWidgets('отчёт целиком, а не первая сотня строк', (tester) async {
      // Экран рисует сотню строк и кнопку «ещё», а на лист идут все: ради
      // этого журнал и печатают (Расул, 21 дек 2026).
      final blocks = await _harvest(
        tester,
        RpTable(
          columns: const [RpCol('Заказ')],
          rows: [
            for (var i = 0; i < 250; i++) ['№$i'],
          ],
        ),
      );

      expect((blocks.single as PaperTable).rows.length, 250);
    });

    testWidgets('пока отчёт грузится, печатать нечего', (tester) async {
      // Пустой список — это сигнал экрану сказать «ещё не загрузилось», а не
      // напечатать лист с одной шапкой.
      final blocks = await _harvest(
        tester,
        const Center(child: CircularProgressIndicator()),
      );

      expect(blocks, isEmpty);
    });
  });

  group('текст ячейки', () {
    test('две строки склеиваются в одну ячейку', () {
      // На экране «Стол 5» и под ним время; на бумаге ячейка одна, и терять
      // половину нельзя.
      expect(rpCellText(const RpTwoLine('Стол 5', '19:12')), 'Стол 5 · 19:12');
      expect(rpCellText(const RpTwoLine('Стол 5', null)), 'Стол 5');
    });

    test('значок отдаёт свою букву', () {
      // Класс ABC нарисован буквой в кружке. На листе кружок не нужен, а
      // буква нужна: без неё первая колонка выходит пустой.
      expect(rpCellText(const DsBadge(label: 'A')), 'A');
    });

    test('подсказка отдаёт то, что под ней', () {
      // В долгах сумма погашения завёрнута в подсказку со списком оплат.
      // Без разбора обёртки столбец «Погашено» печатался пустым.
      expect(
        rpCellText(
          const Tooltip(message: '12.12 · 50.00', child: Text('50.00')),
        ),
        '50.00',
      );
    });

    test('чужой виджет даёт пустую ячейку', () {
      // Пустое место честнее, чем «Instance of SomeWidget» в отчёте
      // владельца.
      expect(rpCellText(const Icon(Icons.print)), '');
    });
  });

  group('лист', () {
    testWidgets('отчёт печатается листом PDF', (tester) async {
      final blocks = await _harvest(tester, _report());
      final paper = await Paper.load();

      final bytes = await reportPdf(
        paper: paper,
        title: 'Отмены',
        cafe: 'Altyn Billiard',
        blocks: blocks,
        period: '18 декабря',
        printedBy: 'Guller',
        locale: 'ru',
      );

      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });

  group('полоски и столбики', () {
    testWidgets('список полосок печатается таблицей с долями', (tester) async {
      // Полоску на бумаге читают по числу рядом, а не по длине. Доля —
      // единственное, ради чего на полоски смотрят, и она должна остаться.
      final blocks = await _harvest(
        tester,
        RpBody(
          children: const [
            RpPanel(
              title: 'Откуда выручка',
              child: RpBarList(
                rows: [
                  RpBar(label: 'Зал', value: 750, sub: '12 чеков'),
                  RpBar(label: 'С собой', value: 250),
                ],
              ),
            ),
          ],
        ),
      );
      final table = blocks.whereType<PaperTable>().single;
      expect(table.rows.length, 2);
      expect(table.rows[0][0], 'Зал · 12 чеков');
      expect(table.rows[0][2], '75%');
      expect(table.rows[1][2], '25%');
    });

    testWidgets('папка печатается со своими категориями, без сворачивания', (
      tester,
    ) async {
      final blocks = await _harvest(
        tester,
        RpBody(
          children: const [
            RpPanel(
              title: 'По категориям',
              child: RpBarList(
                rows: [
                  RpBar(
                    label: 'Напитки',
                    value: 250,
                    sub: '20 шт',
                    children: [
                      RpBar(label: 'Кофе', value: 150, sub: '10 шт'),
                      RpBar(label: 'Газировка', value: 100, sub: '10 шт'),
                    ],
                  ),
                  RpBar(label: 'Горячее', value: 50, sub: '10 шт'),
                ],
              ),
            ),
          ],
        ),
      );
      final table = blocks.whereType<PaperTable>().single;
      // На бумаге разворачивать нечего: папка и её категории идут подряд,
      // категории — с отступом.
      expect(table.rows.map((r) => r[0]).toList(), [
        'Напитки · 20 шт',
        '    Кофе · 10 шт',
        '    Газировка · 10 шт',
        'Горячее · 10 шт',
      ]);
      // Доля папки — от всего листа, доля категории — от своей папки.
      expect(table.rows[0][2], '83%');
      expect(table.rows[1][2], '60%');
      expect(table.rows[3][2], '17%');
    });

    testWidgets('столбики по дням печатаются строками', (tester) async {
      final blocks = await _harvest(
        tester,
        RpBody(
          children: const [
            RpPanel(
              title: 'Выручка по дням',
              child: RpColumns(
                data: [
                  RpColumn(label: '17.12', value: 420),
                  RpColumn(label: '18.12', value: 580),
                ],
              ),
            ),
          ],
        ),
      );
      final table = blocks.whereType<PaperTable>().single;
      expect(table.rows.map((r) => r[0]), ['17.12', '18.12']);
    });
  });

  group('строки отчёта кассы', () {
    testWidgets('идущие подряд строки становятся одной таблицей', (
      tester,
    ) async {
      // Из таких строк собран весь отчёт кассы за смену. Раньше печать их не
      // знала, и под заголовком смены на листе было пусто.
      final blocks = await _harvest(
        tester,
        RpBody(
          children: const [
            RpPanel(
              title: 'Смена 20.12',
              child: Column(
                children: [
                  RpLine('Наличными', '4254.40'),
                  RpLine('из них картой', '2722.00', indent: true),
                  RpLine('Итого', '6976.40', strong: true),
                ],
              ),
            ),
          ],
        ),
      );

      final table = blocks.whereType<PaperTable>().single;
      expect(table.headless, isTrue);
      expect(table.rows.length, 3);
      expect(table.rows[1][0], '    из них картой');
      // Итог выделен: иначе он теряется среди своих же слагаемых.
      expect(table.bold, {2});
    });
  });
}

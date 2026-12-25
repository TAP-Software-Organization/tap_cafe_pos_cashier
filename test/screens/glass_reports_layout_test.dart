import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/printing/paper.dart';
import 'package:tap_console/printing/report_paper.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/reports/complex_report.dart';
import 'package:tap_console/screens/reports/reports_tab_screen.dart';
import 'package:tap_console/screens/reports/sales_report.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/glass_reports_fixture.dart';

/// Отчёты «Стекла» на трёх окнах кассы: ни один раздел не переполняется.
/// Переполнение Flutter считает ошибкой теста, так что «открылся и не
/// упал» и есть проверка.
const _sizes = [Size(1366, 768), Size(1138, 710), Size(1024, 768)];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  for (final size in _sizes) {
    final tag = '${size.width.round()}×${size.height.round()}';

    testWidgets('каждый раздел отчётов помещается, $tag', (tester) async {
      await pumpGlassReports(tester, size: size);
      for (final s in ReportSection.values) {
        await openGlassReport(tester, s);
        expect(tester.takeException(), isNull, reason: '$s');
        expect(find.text('Не удалось построить отчёт.'), findsNothing);
      }
    });

    testWidgets('вкладки «Продаж» помещаются, $tag', (tester) async {
      await pumpGlassReports(tester, size: size);
      for (final label in [
        'Откуда выручка',
        'По каналам',
        'По часам',
        'По дням недели',
        'Выручка по дням',
        'По дням',
      ]) {
        // В тестовом шрифте карточки выше, и вкладки уезжают под экран.
        final tabs = find.byKey(const ValueKey('sales-tabs'));
        await tester.ensureVisible(tabs);
        await tester.pumpAndSettle();
        final tab = find.descendant(of: tabs, matching: find.text(label));
        if (tab.hitTestable().evaluate().isEmpty) {
          // Не вошла в ряд — лежит в списке под последней таблеткой.
          await tester.tap(
            find.descendant(of: tabs, matching: find.byType(GlassPill)).last,
          );
          await tester.pumpAndSettle();
          expect(find.text(label), findsWidgets, reason: label);
          await tester.tap(find.text(label).last);
        } else {
          await tester.tap(tab.hitTestable().first);
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: label);
      }
    });

    testWidgets('склад и долги: каждый вид помещается, $tag', (tester) async {
      await pumpGlassReports(tester, size: size);
      await openGlassReport(tester, ReportSection.stock);
      for (final view in [
        'Остатки',
        'Приход',
        'Инвентаризация',
        'Движения',
        'Списания',
        'Оборотная ведомость',
      ]) {
        await openStockView(tester, view);
        expect(tester.takeException(), isNull, reason: view);
        // У вида — своё главное число (у «Движений» его нет) и таблица до
        // низа экрана.
        expect(
          find.byKey(const ValueKey('stock-hero')),
          view == 'Движения' ? findsNothing : findsOneWidget,
          reason: view,
        );
        expect(find.text('Не удалось построить отчёт.'), findsNothing);
        expect(find.text('Обновите бокс до 1.1.13'), findsNothing);
      }
      await openGlassReport(tester, ReportSection.debts);
      for (final view in ['Погашены', 'Все долги', 'Не погашены']) {
        await tester.tap(find.text(view));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: view);
      }
    });

    testWidgets('экран категории блюд помещается, $tag', (tester) async {
      await pumpGlassReports(tester, size: size);
      await openGlassReport(tester, ReportSection.dishes);
      await tester.tap(find.text('Шашлыки').first);
      await tester.pumpAndSettle();
      // Категория открыта в той же рамке: список отчётов и печать на
      // месте, назад — таблеткой «Все блюда».
      expect(find.text('Все блюда'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('report-section-dishes')),
        findsOneWidget,
      );
      expect(find.text('Печать'), findsOneWidget);
      expect(find.textContaining('доля считается внутри'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Все блюда'));
      await tester.pumpAndSettle();
      expect(find.text('Все блюда'), findsNothing);
      expect(find.text('По категориям'), findsOneWidget);
    });
  }

  for (final size in _sizes) {
    final tag = '${size.width.round()}×${size.height.round()}';
    testWidgets('доставка: три вкладки одной карточки, $tag', (tester) async {
      await pumpGlassReports(tester, size: size);
      await openGlassReport(tester, ReportSection.delivery);
      for (final (tab, key) in const [
        ('По дням', 'delivery-days'),
        ('По цене доставки', 'delivery-prices'),
        ('По курьерам', 'delivery-couriers'),
      ]) {
        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey('delivery-tabs')),
            matching: find.text(tab),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(ValueKey(key)), findsOneWidget, reason: tab);
        expect(tester.takeException(), isNull, reason: tab);
      }
    });

    testWidgets('долги: «Найти» ставит поле поиска в ряд фильтра, $tag', (
      tester,
    ) async {
      await pumpGlassReports(tester, size: size);
      await openGlassReport(tester, ReportSection.debts);
      expect(find.byKey(const ValueKey('debts-search')), findsNothing);
      expect(find.textContaining('Период здесь не действует'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('report-find')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('debts-search')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('«Время столов» — отчёт среди отчётов, на своих данных', (
    tester,
  ) async {
    await pumpGlassReports(tester, size: _sizes.last);
    await openGlassReport(tester, ReportSection.tableTime);
    expect(find.textContaining('Стол 1'), findsWidgets);
    expect(find.text('4410.00 m'), findsWidgets);
  });

  testWidgets('«Общий отчёт» на 1024: две карточки в ряд, на 1366 — три', (
    tester,
  ) async {
    for (final (size, third) in [(_sizes.last, false), (_sizes.first, true)]) {
      await pumpGlassReports(tester, size: size);
      await openGlassReport(tester, ReportSection.complex);
      final first = tester.getTopLeft(find.text('Оплаты')).dy;
      expect(tester.getTopLeft(find.text('Типы заказа')).dy, first);
      final guests = tester.getTopLeft(find.text('Заказы и гости')).dy;
      expect(guests == first, third, reason: '$size');
    }
  });

  testWidgets('таблица, которой тесно, листается вбок, имя стоит на месте', (
    tester,
  ) async {
    await pumpGlassReports(tester, size: _sizes.last);
    await openGlassReport(tester, ReportSection.staff);
    final side = find.byKey(const ValueKey('rg-table-sideways'));
    expect(side, findsWidgets);
    final name = find.text('Айна').first;
    final before = tester.getTopLeft(name).dx;
    await tester.drag(side.first, const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(name).dx, moreOrLessEquals(before, epsilon: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('подпись периода и таблицы — с тире, без стрелки', (
    tester,
  ) async {
    await pumpGlassReports(tester, size: _sizes.first);
    expect(find.textContaining('→'), findsNothing);
    expect(find.textContaining('25.12 09:02 – …'), findsOneWidget);
  });

  testWidgets('«Общий отчёт» стоит первым, но открываются «Продажи»', (
    tester,
  ) async {
    final box = await pumpGlassReports(tester, size: _sizes.first);
    final first = tester.getTopLeft(
      find.byKey(const ValueKey('report-section-complex')),
    );
    final sales = tester.getTopLeft(
      find.byKey(const ValueKey('report-section-sales')),
    );
    expect(first.dy, lessThan(sales.dy));
    // Заход во вкладку — один отчёт, как и раньше.
    // (Второй раз — когда бокс прислал смены и период стал текущей сменой.)
    expect(box.asked.map((a) => a.$1).toSet(), {'shifts', 'sales'});
  });

  testWidgets('«Общий отчёт» спрашивает только существующие отчёты', (
    tester,
  ) async {
    final box = await pumpGlassReports(tester, size: _sizes.first);
    box.asked.clear();
    await openGlassReport(tester, ReportSection.complex);
    expect(box.asked.map((a) => a.$1).toSet(), {
      'sales',
      'dishes',
      'staff',
      'cancellations',
      'debts',
      'shift-cash',
    });
    // За ту же смену, что и остальные отчёты.
    expect(box.asked.firstWhere((a) => a.$1 == 'sales').$2, {
      'shiftIds': 's-today',
    });
    expect(box.asked.firstWhere((a) => a.$1 == 'debts').$2, {'status': 'open'});
    expect(find.text('Оплаты'), findsOneWidget);
    expect(find.text('Типы заказа'), findsOneWidget);
    expect(find.text('Шашлык из баранины'), findsOneWidget);
    expect(find.text('Мерген'), findsOneWidget);
    expect(find.text('Отмены и долги'), findsOneWidget);
  });

  testWidgets('«Общий отчёт»: чего бокс не отдал, того на листе нет', (
    tester,
  ) async {
    final answers = glassReportAnswers()
      ..remove('dishes')
      ..remove('staff')
      ..remove('cancellations')
      ..remove('debts')
      ..remove('shift-cash');
    await pumpGlassReports(tester, size: _sizes.first, answers: answers);
    await openGlassReport(tester, ReportSection.complex);
    expect(find.text('Оплаты'), findsOneWidget);
    expect(find.text('Отмены и долги'), findsNothing);
    expect(find.text('Должно быть в кассе'), findsNothing);
    expect(find.text('Обновите бокс до 1.1.13'), findsNothing);
  });

  group('«Общий отчёт»: касса и недогруженные блоки', () {
    Map<String, Object> withShifts(int n) {
      final answers = glassReportAnswers();
      final cash = answers['shift-cash']! as Map<String, dynamic>;
      final all = cash['shifts'] as List;
      cash['shifts'] = [for (var i = 0; i < n; i++) all[i % all.length]];
      return answers;
    }

    List<String> paper(WidgetTester tester) => [
      for (final b in harvestPaper(tester.element(find.byType(ComplexBody))))
        if (b is PaperTitle)
          b.text
        else if (b is PaperTable)
          for (final r in b.rows) r.join(' | '),
    ];

    testWidgets('смен в периоде нет — «Кассы» нет ни на экране, ни на листе', (
      tester,
    ) async {
      await pumpGlassReports(
        tester,
        size: _sizes.first,
        answers: withShifts(0),
      );
      await openGlassReport(tester, ReportSection.complex);
      expect(find.text('Касса'), findsNothing);
      expect(find.text('Расходы из кассы'), findsNothing);
      expect(paper(tester), isNot(contains('Касса')));
    });

    // Знак равенства — отдельный текст в полосе «Касса».
    Finder op(String sign) => find.descendant(
      of: find.byKey(const ValueKey('complex-till')),
      matching: find.text(sign),
    );

    testWidgets('одна смена, деньги сходятся: равенство со знаками', (
      tester,
    ) async {
      await pumpGlassReports(
        tester,
        size: _sizes.first,
        answers: glassReportAnswersOneShift(),
      );
      await openGlassReport(tester, ReportSection.complex);
      final strip = find.byKey(const ValueKey('complex-till'));
      Finder inStrip(String text) =>
          find.descendant(of: strip, matching: find.text(text));
      // 1380 + 7200 − 300 = 8280: числа смены, без своих знаков.
      expect(inStrip('На открытие'), findsOneWidget);
      expect(inStrip('1380.00 m'), findsOneWidget);
      expect(inStrip('Наличные'), findsOneWidget);
      expect(inStrip('7200.00 m'), findsOneWidget);
      expect(inStrip('Расходы из кассы'), findsOneWidget);
      expect(inStrip('300.00 m'), findsOneWidget);
      expect(inStrip('Должно быть в кассе'), findsOneWidget);
      expect(inStrip('8280.00 m'), findsOneWidget);
      expect(op('+'), findsOneWidget);
      expect(op('−'), findsOneWidget);
      expect(op('='), findsOneWidget);
      // «Реальные деньги» в равенство не входят, но на экране стоят: за
      // чертой, правее итога равенства, без знака перед ними.
      expect(inStrip('Реальные деньги'), findsOneWidget);
      expect(inStrip('11930.00 m'), findsOneWidget);
      final divider = find.byKey(const ValueKey('complex-till-divider'));
      expect(divider, findsOneWidget);
      expect(
        tester.getTopLeft(inStrip('8280.00 m')).dx,
        lessThan(tester.getTopLeft(divider).dx),
      );
      expect(
        tester.getTopLeft(divider).dx,
        lessThan(tester.getTopLeft(inStrip('Реальные деньги')).dx),
      );
      // Чего в смене не было, того в равенстве нет.
      expect(inStrip('Внесения'), findsNothing);
      expect(inStrip('Изъятия'), findsNothing);
      // Лист — прежними строками.
      expect(paper(tester), contains('Должно быть в кассе | 8280.00 m'));
      // Те же числа у этой смены в отчёте «Касса и смены».
      await openGlassReport(tester, ReportSection.cash);
      expect(find.text('+1380.00 m'), findsOneWidget);
      expect(find.text('−300.00 m'), findsOneWidget);
      expect(find.text('8280.00 m'), findsWidgets);
    });

    testWidgets('одна смена с внесением и изъятием: они встают в равенство', (
      tester,
    ) async {
      // 1380 + 7200 + 500 − 300 − 2000 = 6780.
      await pumpGlassReports(
        tester,
        size: _sizes.last,
        answers: glassReportAnswersOneShift(
          cashIn: '500.00',
          cashOut: '2000.00',
          expected: '6780.00',
        ),
      );
      await openGlassReport(tester, ReportSection.complex);
      final strip = find.byKey(const ValueKey('complex-till'));
      for (final text in ['Внесения', '500.00 m', 'Изъятия', '2000.00 m']) {
        expect(
          find.descendant(of: strip, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      expect(op('+'), findsNWidgets(2));
      expect(op('−'), findsNWidgets(2));
      expect(op('='), findsOneWidget);
      // Шесть шагов и «Реальные деньги» в один ряд на 1024 не входят:
      // равенство перенесено на вторую строку, слева направо по порядку.
      Offset at(String text) => tester.getTopLeft(
        find.descendant(of: strip, matching: find.text(text)),
      );
      expect(at('Изъятия').dy, greaterThan(at('На открытие').dy + 20));
      expect(at('Наличные').dy, closeTo(at('На открытие').dy, 12));
      expect(at('Должно быть в кассе').dy, closeTo(at('Изъятия').dy, 12));
      expect(at('Реальные деньги').dy, closeTo(at('Изъятия').dy, 12));
      expect(at('Должно быть в кассе').dx, lessThan(at('Реальные деньги').dx));
      expect(tester.takeException(), isNull);
    });

    testWidgets('одна смена, числа не сходятся: знаков нет', (tester) async {
      // «Должно быть» закрытой смены записано при закрытии и может не
      // равняться сумме строк: равенство было бы неправдой.
      await pumpGlassReports(
        tester,
        size: _sizes.first,
        answers: glassReportAnswersOneShift(expected: '8300.00'),
      );
      await openGlassReport(tester, ReportSection.complex);
      expect(find.text('8300.00 m'), findsOneWidget);
      for (final sign in ['+', '−', '=']) {
        expect(op(sign), findsNothing, reason: sign);
      }
      // Без равенства «Реальные деньги» — обычная ячейка ряда, черты нет.
      expect(find.text('Реальные деньги'), findsOneWidget);
      expect(find.byKey(const ValueKey('complex-till-divider')), findsNothing);
    });

    testWidgets('одна смена без равенства: открытие и «должно быть» — её', (
      tester,
    ) async {
      await pumpGlassReports(
        tester,
        size: _sizes.first,
        answers: withShifts(1),
      );
      await openGlassReport(tester, ReportSection.complex);
      expect(find.text('В кассе на открытие'), findsOneWidget);
      expect(find.text('+1380.00 m'), findsOneWidget);
      // Расход — с минусом, как в отчёте «Касса».
      expect(find.text('−620.00 m'), findsOneWidget);
      // Из самой смены (8280), а не из суммы по периоду (13660).
      expect(find.text('Должно быть в кассе'), findsOneWidget);
      expect(find.text('8280.00 m'), findsOneWidget);
      expect(find.text('13660.00 m'), findsNothing);
      expect(paper(tester), contains('Должно быть в кассе | 8280.00 m'));
      // Внесения и изъятия этой смены в «должно быть» не сходятся — знаков
      // между числами нет.
      expect(op('='), findsNothing);
    });

    testWidgets('три смены: «должно быть в кассе» и «на открытие» не пишем', (
      tester,
    ) async {
      await pumpGlassReports(
        tester,
        size: _sizes.first,
        answers: withShifts(3),
      );
      await openGlassReport(tester, ReportSection.complex);
      expect(find.text('Касса'), findsOneWidget);
      expect(find.text('Должно быть в кассе'), findsNothing);
      expect(find.text('В кассе на открытие'), findsNothing);
      expect(find.text('13660.00 m'), findsNothing);
      expect(paper(tester).join('\n'), isNot(contains('Должно быть')));
      expect(op('+'), findsNothing);
      expect(op('='), findsNothing);
    });

    testWidgets('отчёт не загрузился — блок говорит об этом, и лист тоже', (
      tester,
    ) async {
      await pumpGlassReports(
        tester,
        size: _sizes.first,
        failing: const {'staff', 'shift-cash'},
      );
      await openGlassReport(tester, ReportSection.complex);
      // Карточка сотрудников стоит, но вместо строк — пометка.
      expect(find.text('Сотрудники'), findsWidgets);
      expect(find.text('Мерген'), findsNothing);
      expect(find.text('Не удалось построить отчёт.'), findsNWidgets(2));
      final sheet = paper(tester);
      expect(sheet, contains('Сотрудники'));
      expect(sheet, contains('Касса'));
      expect(
        sheet.where((l) => l.startsWith('Не удалось построить отчёт.')),
        hasLength(2),
      );
      // Остальное на месте.
      expect(find.text('Шашлык из баранины'), findsOneWidget);
    });

    testWidgets('не загрузились отмены — долги в той же карточке остались', (
      tester,
    ) async {
      await pumpGlassReports(
        tester,
        size: _sizes.first,
        failing: const {'cancellations'},
      );
      await openGlassReport(tester, ReportSection.complex);
      expect(find.text('Отмены: Не удалось построить отчёт.'), findsOneWidget);
      expect(find.text('Должны кафе'), findsOneWidget);
    });

    testWidgets('касса оплат не принимала — способ, который выбрал гость', (
      tester,
    ) async {
      final answers = glassReportAnswers();
      final sales = answers['sales']! as Map<String, dynamic>;
      sales['payments'] = <Object>[];
      sales['plannedPayments'] = [
        {'method': 'CASH', 'orders': 86, 'revenue': 12480},
      ];
      (sales['summary'] as Map<String, dynamic>)['deliveryFees'] = 0;
      await pumpGlassReports(tester, size: _sizes.first, answers: answers);
      await openGlassReport(tester, ReportSection.complex);
      expect(find.text('Способ оплаты (как выбрал гость)'), findsOneWidget);
      expect(find.text('Оплаты'), findsNothing);
      expect(find.text('Наличные'), findsWidgets);
      // Нулевая плата за доставку строкой не стоит.
      expect(find.text('Доставка, плата'), findsNothing);
    });
  });

  testWidgets('печать «Продаж»: закрытые вкладки на листе, порядок прежний', (
    tester,
  ) async {
    await pumpGlassReports(tester, size: _sizes.first);
    final blocks = harvestPaper(tester.element(find.byType(SalesReport)));
    // Сначала цифры — одиннадцать, в том же порядке, что были карточками.
    final facts = blocks.first as PaperFacts;
    expect(facts.items.map((f) => f.$1).toList(), [
      'Выручка',
      'Заказы',
      'Средний чек',
      'Гости',
      'Скидки',
      'Оплачено на кассе',
      'В долг',
      'Погашено долгов',
      'Получено денег',
      'Отменённые заказы',
      'За счёт заведения',
    ]);
    expect(facts.items.first.$2, '12480.00 m');
    // Потом панели: все девять, хотя на экране открыта одна вкладка.
    final l10n = lookupAppLocalizations(const Locale('ru'));
    expect(
      [
        for (final b in blocks)
          if (b is PaperTitle) b.text,
      ],
      [
        l10n.rpSources,
        l10n.rpChargesByService,
        l10n.rpDiscountsByService,
        l10n.rpRevenueByDay,
        l10n.reportGroupHours,
        l10n.reportGroupWeekdays,
        l10n.rpByChannel,
        l10n.rpPaymentsTaken,
        l10n.rpDayByDay,
      ],
    );
    // У каждой панели — своя таблица, сразу за заголовком.
    expect(blocks, hasLength(19));
    for (var i = 1; i < blocks.length; i += 2) {
      expect(blocks[i], isA<PaperTitle>());
      expect(blocks[i + 1], isA<PaperTable>());
    }
    // Каналы лежат на закрытой вкладке — и всё равно на листе.
    final channels =
        blocks[blocks.indexWhere(
                  (b) => b is PaperTitle && b.text == l10n.rpByChannel,
                ) +
                1]
            as PaperTable;
    expect(channels.rows.first.first, 'В зале · 58');
  });

  testWidgets('касса: «В кассе на открытие» — число бокса, как есть', (
    tester,
  ) async {
    await pumpGlassReports(tester, size: _sizes.first);
    await openGlassReport(tester, ReportSection.cash);
    // Справа открыта первая смена; вторая — по касанию в списке слева.
    final line = find.byKey(const ValueKey('shift-opening-cash'));
    expect(line, findsOneWidget);
    expect(
      find.descendant(of: line, matching: find.text('+1380.00 m')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('cash-shift-s-24')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: line, matching: find.text('+300.00 m')),
      findsOneWidget,
    );
  });

  for (final size in _sizes) {
    final tag = '${size.width.round()}×${size.height.round()}';
    testWidgets('касса: список слева, смена справа, вкладки, $tag', (
      tester,
    ) async {
      await pumpGlassReports(tester, size: size);
      await openGlassReport(tester, ReportSection.cash);
      // Список смен левее выбранной смены.
      final list = tester.getTopLeft(
        find.byKey(const ValueKey('cash-shift-s-today')),
      );
      final detail = tester.getTopLeft(
        find.byKey(const ValueKey('cash-tab-money')),
      );
      expect(list.dx, lessThan(detail.dx));
      // Открытая смена помечена, закрытая показывает ту же разницу, что в
      // шапке, — необъяснённую.
      expect(find.text('идёт'), findsOneWidget);
      expect(find.text('−20.00 m'), findsWidgets);
      // «Продажи» выбранной смены.
      await tester.tap(find.byKey(const ValueKey('cash-tab-sales')));
      await tester.pumpAndSettle();
      expect(find.text('Чеков'), findsOneWidget);
      expect(find.text('2 · 255.00 m · 5 порций'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // «По дням»: день и итог периода теми же тремя числами.
      await tester.tap(find.byKey(const ValueKey('cash-by-days')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cash-day-2026-12-24')), findsOneWidget);
      expect(find.text('23330.00 m'), findsWidgets);
      expect(find.byKey(const ValueKey('report-open-shift')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('cash-by-shifts')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('report-open-shift')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('период: один ряд, редкое — под «Выбрать…», $tag', (
      tester,
    ) async {
      final box = await pumpGlassReports(tester, size: size);
      expect(find.byKey(const ValueKey('report-period')), findsOneWidget);
      expect(find.text('По сменам'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('report-period-more')));
      await tester.pumpAndSettle();
      for (final item in [
        'Свой период',
        'Всё время',
        'Сегодня, календарный день',
        'Вчера, календарный день',
        'Выбрать смены',
      ]) {
        expect(find.text(item), findsOneWidget, reason: item);
      }
      await tester.tap(find.text('Сегодня, календарный день'));
      await tester.pumpAndSettle();
      expect(box.asked.last.$2.containsKey('from'), isTrue);
      // Выбранное из списка написано на самой таблетке.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('report-period-more')),
          matching: find.text('Сегодня, календарный день'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('касса: бокс без суммы на открытие — строки нет', (tester) async {
    final answers = glassReportAnswers();
    final cash = answers['shift-cash']! as Map<String, dynamic>;
    for (final s in cash['shifts'] as List) {
      (s as Map<String, dynamic>).remove('openingCash');
    }
    await pumpGlassReports(tester, size: _sizes.first, answers: answers);
    await openGlassReport(tester, ReportSection.cash);
    expect(find.byKey(const ValueKey('shift-opening-cash')), findsNothing);
    expect(find.text('В кассе на открытие'), findsNothing);
  });
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/models/dashboard_tab.dart';
import 'package:tap_console/models/report_json.dart';
import 'package:tap_console/printing/report_paper.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/reports/report_glass.dart';
import 'package:tap_console/screens/reports/reports_tab_screen.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/glass_reports_fixture.dart';
import '../support/glass_shell.dart';
import 'glass_reports_paper_test.dart' show printedPaper;

/// Находки проверки по отчётам «Стекла»: каждая — своим тестом.

const _size = Size(1366, 768);

String _iso(int d, int h, [int m = 0]) =>
    DateTime(2026, 12, d, h, m).toUtc().toIso8601String();

Map<String, Object> _copy(Map<String, Object> a) =>
    (jsonDecode(jsonEncode(a)) as Map<String, dynamic>).cast<String, Object>();

/// Бокс, который на один и тот же отчёт отвечает по-разному — смотря за
/// какую смену спросили.
class _ByShiftBox extends GlassReportsBox {
  _ByShiftBox({required this.other, this.fails = const {}});

  /// Ответы на вопрос про смену `s-24` (прошлую).
  final Map<String, Object> other;

  /// Отчёты, на которых бокс падает, когда спрошен про прошлую смену.
  final Set<String> fails;

  @override
  Future<ReportJson> fetchReport(
    String report, {
    Map<String, String> query = const {},
  }) async {
    if (query['shiftIds'] == 's-24') {
      if (fails.contains(report)) {
        asked.add((report, query));
        throw Exception('connection reset');
      }
      final a = other[report];
      if (a != null) {
        asked.add((report, query));
        return ReportJson(a as Map<String, dynamic>);
      }
    }
    return super.fetchReport(report, query: query);
  }
}

/// Бокс, который может придержать ответ: тест ловит экран, пока на нём
/// прежние цифры, и отпускает ответ сам.
class _SlowBox extends GlassReportsBox {
  bool hold = false;
  final held = <Completer<void>>[];

  @override
  Future<ReportJson> fetchReport(
    String report, {
    Map<String, String> query = const {},
  }) async {
    if (hold && report != 'shifts') {
      final gate = Completer<void>();
      held.add(gate);
      await gate.future;
    }
    return super.fetchReport(report, query: query);
  }

  void release() {
    hold = false;
    for (final g in held) {
      if (!g.isCompleted) g.complete();
    }
  }
}

Future<void> _pump(WidgetTester tester, GlassReportsBox box) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    shellApp(
      home: GlassShellDemo(
        key: UniqueKey(),
        selected: DashboardTab.reports,
        body: ReportsTabScreen(
          api: box,
          now: glassReportsNow,
          showTableTime: true,
          stockApi: GlassReportsStock(),
          tableTimeApi: GlassReportsTableTime(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _period(WidgetTester tester, String label) async {
  final row = find.byKey(const ValueKey('report-period'));
  final pill = find.descendant(of: row, matching: find.text(label));
  if (pill.hitTestable().evaluate().isEmpty) {
    await tester.tap(find.byKey(const ValueKey('report-period-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
  } else {
    await tester.tap(pill.hitTestable().first);
  }
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  group('открытая категория блюд и смена периода', () {
    Map<String, Object> yesterday({bool without = false}) {
      final a = _copy(glassReportAnswers());
      final dishes = a['dishes']! as Map<String, dynamic>;
      final items = (dishes['items'] as List).cast<Map<String, dynamic>>();
      final cats = (dishes['categories'] as List).cast<Map<String, dynamic>>();
      if (without) {
        items.removeWhere((r) => r['category'] == 'Шашлыки');
        cats.removeWhere((r) => r['category'] == 'Шашлыки');
      } else {
        for (final r in items) {
          if (r['category'] == 'Шашлыки') r['revenue'] = 1111;
        }
      }
      return {'dishes': dishes};
    }

    testWidgets('текущая смена → категория → прошлая: цифры и лист прошлой', (
      tester,
    ) async {
      await _pump(tester, _ByShiftBox(other: yesterday()));
      await openGlassReport(tester, ReportSection.dishes);
      await tester.tap(find.text('Шашлыки').first);
      await tester.pumpAndSettle();
      expect(find.text('3610.00 m'), findsWidgets);
      final today = await printedPaper(tester);
      expect(today, contains('3610.00 m'));

      await _period(tester, 'Прошлая');
      // Категория осталась открытой, но цифры — прошлой смены.
      expect(find.text('Шашлык из баранины'), findsWidgets);
      expect(find.text('1111.00 m'), findsWidgets);
      expect(find.text('3610.00 m'), findsNothing);
      final paper = await printedPaper(tester);
      expect(paper, startsWith('# Шашлыки\n# 24.12'));
      expect(paper, contains('1111.00 m'));
      expect(paper, isNot(contains('3610.00 m')));
    });

    testWidgets('категории в новых данных нет — она закрывается', (
      tester,
    ) async {
      await _pump(tester, _ByShiftBox(other: yesterday(without: true)));
      await openGlassReport(tester, ReportSection.dishes);
      await tester.tap(find.text('Шашлыки').first);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('dishes-categories')), findsNothing);

      await _period(tester, 'Прошлая');
      expect(find.byKey(const ValueKey('dishes-categories')), findsOneWidget);
      expect(find.text('Шашлык из баранины'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('«Касса и смены», по дням: пометка дня', () {
    Finder inDay(String day, String text) => find.descendant(
      of: find.byKey(ValueKey('cash-day-$day')),
      matching: find.text(text),
    );

    Future<void> openDays(WidgetTester tester, Map<String, Object> a) async {
      await pumpGlassReports(tester, size: const Size(1366, 768), answers: a);
      await openGlassReport(tester, ReportSection.cash);
      await tester.tap(find.byKey(const ValueKey('cash-by-days')));
      await tester.pumpAndSettle();
    }

    testWidgets('день без пересчёта помечен «не вводили», а не «сошлось»', (
      tester,
    ) async {
      // 25.12 — смена ещё идёт, наличные не пересчитывали; 24.12 пересчитан
      // с необъяснённой разницей −20.
      await openDays(tester, glassReportAnswers());
      expect(inDay('2026-12-25', 'не вводили'), findsOneWidget);
      expect(inDay('2026-12-25', 'сошлось'), findsNothing);
      // Ноль разницы у непересчитанного дня числом не стоит.
      expect(inDay('2026-12-25', '0.00 m'), findsNothing);
      expect(inDay('2026-12-24', '−20.00 m'), findsOneWidget);
      expect(inDay('2026-12-24', 'не вводили'), findsNothing);
    });

    testWidgets('пересчитанный день без разницы — «сошлось»', (tester) async {
      final a = glassReportAnswers();
      final cash = a['shift-cash']! as Map<String, dynamic>;
      final days = cash['days'] as List;
      days[1] = {
        ...days[1] as Map<String, dynamic>,
        'unexplained': {'cash': '0.00', 'card': '0.00', 'total': '0.00'},
      };
      await openDays(tester, a);
      expect(inDay('2026-12-24', 'сошлось'), findsOneWidget);
      expect(inDay('2026-12-24', 'не вводили'), findsNothing);
      // Соседний день по-прежнему не пересчитан.
      expect(inDay('2026-12-25', 'не вводили'), findsOneWidget);
    });

    testWidgets('пересчитана только карта — день уже не «не вводили»', (
      tester,
    ) async {
      final a = glassReportAnswers();
      final cash = a['shift-cash']! as Map<String, dynamic>;
      final days = cash['days'] as List;
      days[0] = {
        ...days[0] as Map<String, dynamic>,
        'counted': {'cash': null, 'card': '4730.00'},
        'unexplained': {'cash': '0.00', 'card': '0.00', 'total': '0.00'},
      };
      await openDays(tester, a);
      expect(inDay('2026-12-25', 'не вводили'), findsNothing);
      expect(inDay('2026-12-25', 'сошлось'), findsOneWidget);
    });
  });

  group('«Сегодня» и «Вчера» в кафе со сменами', () {
    Map<String, Object> night() {
      final a = glassReportAnswers();
      a['shifts'] = {
        'shifts': [
          // Ночная смена 18:00–02:00: открыта 24.12, на часах уже 25.12.
          {
            'id': 's-night',
            'status': 'OPEN',
            'openedAt': _iso(24, 18),
            'closedAt': null,
            'openedBy': {'id': 'u1', 'name': 'Айна'},
            'closedBy': null,
            'reconciled': false,
          },
          {
            'id': 's-day',
            'status': 'CLOSED',
            'openedAt': _iso(24, 9),
            'closedAt': _iso(24, 17, 50),
            'openedBy': {'id': 'u2', 'name': 'Мерген'},
            'closedBy': {'id': 'u2', 'name': 'Мерген'},
            'reconciled': true,
          },
          {
            'id': 's-23',
            'status': 'CLOSED',
            'openedAt': _iso(23, 18),
            'closedAt': _iso(24, 2),
            'openedBy': {'id': 'u1', 'name': 'Айна'},
            'closedBy': {'id': 'u1', 'name': 'Айна'},
            'reconciled': true,
          },
        ],
      };
      return a;
    }

    testWidgets('«Сегодня» — смены, открытые в день самой новой, по shiftIds', (
      tester,
    ) async {
      final box = GlassReportsBox(answers: night());
      await _pump(tester, box);
      box.asked.clear();
      await _period(tester, 'Сегодня');
      // Ночная смена не режется по полуночи: обе смены 24.12 целиком.
      final q = box.asked.lastWhere((a) => a.$1 == 'sales').$2;
      expect(q.keys, ['shiftIds']);
      expect(q['shiftIds']!.split(',').toSet(), {'s-night', 's-day'});
      expect(find.textContaining('смены за 24.12'), findsOneWidget);
    });

    testWidgets('«Вчера» — смены предыдущего дня, по shiftIds', (tester) async {
      final box = GlassReportsBox(answers: night());
      await _pump(tester, box);
      box.asked.clear();
      await _period(tester, 'Вчера');
      expect(box.asked.lastWhere((a) => a.$1 == 'sales').$2, {
        'shiftIds': 's-23',
      });
      expect(find.textContaining('смены за 23.12'), findsOneWidget);
    });

    testWidgets('«Вчера»: подпись говорит, что это смены и за какой день', (
      tester,
    ) async {
      final box = GlassReportsBox(answers: night());
      await _pump(tester, box);
      await _period(tester, 'Вчера');
      // Самая новая смена открыта 24.12 — «вчера» кафе это 23.12, хотя на
      // часах 25.12. Подпись называет день и то, что выбраны смены.
      final note = find.byKey(const ValueKey('report-period-note'));
      final text = tester.widget<Text>(note).data!;
      expect(text, startsWith('смены за 23.12'));
      expect(text, isNot(contains('календарный день')));
      // В ряду выбрана сама «Вчера», а не календарный день из списка.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('report-period-more')),
          matching: find.text('Вчера, календарный день'),
        ),
        findsNothing,
      );
    });

    testWidgets('«Вчера», а смен в тот день не было — календарное вчера, '
        'и подпись говорит об этом', (tester) async {
      final a = night();
      final list = (a['shifts']! as Map<String, dynamic>)['shifts'] as List;
      // Смена 23.12 убрана: перед днём самой новой смены (24.12) пусто.
      list.removeWhere((s) => (s as Map)['id'] == 's-23');
      final box = GlassReportsBox(answers: a);
      await _pump(tester, box);
      box.asked.clear();
      await _period(tester, 'Вчера');
      // Календарный день перед сегодняшним (на часах 25.12), по датам.
      expect(box.asked.lastWhere((x) => x.$1 == 'sales').$2, {
        'from': '2026-12-24',
        'to': '2026-12-24',
      });
      final note = find.byKey(const ValueKey('report-period-note'));
      expect(tester.widget<Text>(note).data, '24.12, календарный день');
      expect(find.textContaining('смены за'), findsNothing);
      // И в ряду выбрано то, что есть: календарное вчера под «Выбрать…».
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('report-period-more')),
          matching: find.text('Вчера, календарный день'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('календарный день остался под «Выбрать…» и подписан', (
      tester,
    ) async {
      final box = GlassReportsBox(answers: night());
      await _pump(tester, box);
      box.asked.clear();
      await _period(tester, 'Сегодня, календарный день');
      expect(box.asked.lastWhere((a) => a.$1 == 'sales').$2, {
        'from': '2026-12-25',
        'to': '2026-12-25',
      });
      expect(find.textContaining(', календарный день'), findsWidgets);

      box.asked.clear();
      await _period(tester, 'Вчера, календарный день');
      expect(box.asked.lastWhere((a) => a.$1 == 'sales').$2, {
        'from': '2026-12-24',
        'to': '2026-12-24',
      });
    });

    testWidgets('«7 дней» и «30 дней» — календарные from/to', (tester) async {
      final box = GlassReportsBox(answers: night());
      await _pump(tester, box);
      box.asked.clear();
      await _period(tester, '7 дней');
      expect(box.asked.lastWhere((a) => a.$1 == 'sales').$2, {
        'from': '2026-12-19',
        'to': '2026-12-25',
      });
    });
  });

  testWidgets('«Отчёты за смену» не ведут к смене, которой нет на экране', (
    tester,
  ) async {
    await _pump(tester, _ByShiftBox(other: const {}, fails: {'shift-cash'}));
    await openGlassReport(tester, ReportSection.cash);
    expect(find.byKey(const ValueKey('report-open-shift')), findsOneWidget);
    // Прошлую смену бокс не отдал: на экране ошибка, смены нет — и плитки,
    // которая открыла бы прежнюю, тоже.
    await _period(tester, 'Прошлая');
    expect(find.byKey(const ValueKey('report-open-shift')), findsNothing);
    // Раздел сменили — плитки нет и там.
    await _period(tester, 'Текущая смена');
    expect(find.byKey(const ValueKey('report-open-shift')), findsOneWidget);
    await openGlassReport(tester, ReportSection.dishes);
    expect(find.byKey(const ValueKey('report-open-shift')), findsNothing);
  });

  testWidgets('«Касса»: правило сверки у разницы, в списке та же разница', (
    tester,
  ) async {
    await _pump(tester, GlassReportsBox());
    await openGlassReport(tester, ReportSection.cash);
    await _period(tester, '7 дней');
    final rule = find.byKey(const ValueKey('shift-rule-hint'));
    // Правило видно и когда открыта смена.
    if (rule.evaluate().isEmpty) {
      await tester.tap(find.byKey(const ValueKey('cash-shift-s-24')));
      await tester.pumpAndSettle();
    }
    expect(rule, findsOneWidget);
    expect(
      tester.widget<Tooltip>(rule).message,
      startsWith('Необъяснённая разница'),
    );
    // У прошлой смены разница −70, из них −50 объяснено: в списке, как и в
    // шапке, стоит необъяснённая.
    final tile = find.byKey(const ValueKey('cash-shift-s-24'));
    if (tile.evaluate().isNotEmpty) {
      expect(
        find.descendant(of: tile, matching: find.textContaining('20.00')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tile, matching: find.textContaining('70.00')),
        findsNothing,
      );
    }
  });

  testWidgets('«Долги»: дата закрытия без платежей и последний платёж', (
    tester,
  ) async {
    final a = glassReportAnswers();
    final rows = ((a['debts']! as Map<String, dynamic>)['debts'] as List)
        .cast<Map<String, dynamic>>();
    // Закрыт без платежей (списан).
    rows[1]
      ..['remaining'] = '0.00'
      ..['closedAt'] = _iso(24, 21, 14);
    // Платежи пришли не по порядку: последний по дате — 23.12 картой.
    rows[0]['payments'] = [
      {'createdAt': _iso(23, 22), 'amount': '100.00', 'type': 'CARD'},
      {'createdAt': _iso(21, 12), 'amount': '50.00', 'type': 'CASH'},
    ];
    await _pump(tester, GlassReportsBox(answers: a));
    await openGlassReport(tester, ReportSection.debts);
    expect(find.text('погашен 24.12 21:14'), findsOneWidget);
    expect(find.text('платёж 23.12 · Карта'), findsOneWidget);
  });

  group('пока отчёт перезагружается', () {
    GlassActionTile tile(WidgetTester tester, String key) =>
        tester.widget<GlassActionTile>(find.byKey(ValueKey(key)));

    /// Несколько коротких кадров: запрос ушёл, ответа нет.
    Future<void> wait(WidgetTester tester) async {
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets('«Печать» выключена: старые цифры под новым периодом на '
        'лист не идут', (tester) async {
      final other = _copy(glassReportAnswers());
      ((other['sales']! as Map<String, dynamic>)['summary']
              as Map<String, dynamic>)['revenue'] =
          7777;
      final box = _SlowBox();
      await _pump(tester, box);
      expect(tile(tester, 'report-print').onPressed, isNotNull);
      final before = await printedPaper(tester);
      expect(before, isNot(contains('7777')));

      // Сменили период; бокс за него ещё не ответил.
      box.hold = true;
      box.answers['sales'] = other['sales']!;
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('report-period')),
          matching: find.text('Прошлая'),
        ),
      );
      await wait(tester);
      expect(box.held, isNotEmpty);
      // На экране прежние цифры, подпись периода уже новая — печати нет.
      expect(find.textContaining('24.12'), findsWidgets);
      expect(tile(tester, 'report-print').onPressed, isNull);
      var printed = 0;
      debugPaperTap = (title, period, blocks) => printed++;
      addTearDown(() => debugPaperTap = null);
      await tester.tap(
        find.byKey(const ValueKey('report-print')),
        warnIfMissed: false,
      );
      await wait(tester);
      expect(printed, 0);
      debugPaperTap = null;

      // Бокс ответил — печать вернулась и печатает новое.
      box.release();
      await tester.pumpAndSettle();
      expect(tile(tester, 'report-print').onPressed, isNotNull);
      expect(await printedPaper(tester), contains('7777'));
    });

    testWidgets('«Обновить» — то же: печать ждёт ответа', (tester) async {
      final box = _SlowBox();
      await _pump(tester, box);
      box.hold = true;
      await tester.tap(find.byKey(const ValueKey('report-refresh')));
      await wait(tester);
      expect(tile(tester, 'report-print').onPressed, isNull);
      box.release();
      await tester.pumpAndSettle();
      expect(tile(tester, 'report-print').onPressed, isNotNull);
    });

    testWidgets('«Часы» выключены вместе с печатью', (tester) async {
      final box = _SlowBox();
      await _pump(tester, box);
      await _period(tester, 'Сегодня, календарный день');
      expect(tile(tester, 'report-hours').onPressed, isNotNull);
      box.hold = true;
      await tester.tap(find.byKey(const ValueKey('report-refresh')));
      await wait(tester);
      expect(tile(tester, 'report-hours').onPressed, isNull);
      expect(tile(tester, 'report-print').onPressed, isNull);
      await tester.tap(
        find.byKey(const ValueKey('report-hours')),
        warnIfMissed: false,
      );
      await wait(tester);
      expect(find.byKey(const ValueKey('report-hours-apply')), findsNothing);
      box.release();
      await tester.pumpAndSettle();
      expect(tile(tester, 'report-hours').onPressed, isNotNull);
    });

    testWidgets('сменили раздел, не дождавшись, — печать нового раздела '
        'включается по его ответу', (tester) async {
      final box = _SlowBox();
      await _pump(tester, box);
      box.hold = true;
      await tester.tap(find.byKey(const ValueKey('report-refresh')));
      await wait(tester);
      // Прежний раздел ушёл с экрана, так и не дождавшись ответа.
      await openGlassReport(tester, ReportSection.staff, settle: false);
      expect(tile(tester, 'report-print').onPressed, isNull);
      box.release();
      await tester.pumpAndSettle();
      expect(tile(tester, 'report-print').onPressed, isNotNull);
      expect(await printedPaper(tester), contains('Сотрудники'));
    });
  });

  testWidgets('«Отмены»: счётчики вкладок и «Итого» — из итогов бокса', (
    tester,
  ) async {
    final a = glassReportAnswers();
    // Бокс прислал список не весь: строк в нём меньше, чем в итогах.
    ((a['cancellations']! as Map<String, dynamic>)['totals']
            as Map<String, dynamic>)['lines'] =
        31;
    await _pump(tester, GlassReportsBox(answers: a));
    await openGlassReport(tester, ReportSection.cancellations);
    final tabs = find.byKey(const ValueKey('cancel-kinds'));
    expect(
      find.descendant(of: tabs, matching: find.textContaining('31')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tabs, matching: find.textContaining('34')),
      findsOneWidget,
    );
    // «Итого» под списком: 255 + 160 + 45.
    final total = find.byKey(const ValueKey('cancel-total'));
    await tester.ensureVisible(total);
    expect(
      find.descendant(of: total, matching: find.text('460.00 m')),
      findsOneWidget,
    );
    expect(find.text('Итого'), findsOneWidget);
  });

  testWidgets('«Отмены»: старый бокс без итогов — счётчики по длине списка', (
    tester,
  ) async {
    final a = glassReportAnswers();
    final c = a['cancellations']! as Map<String, dynamic>;
    // Счётчиков в итогах нет вовсе; списки — как были: 3 позиции, 2 заказа,
    // 1 списание за счёт заведения.
    final totals = c['totals'] as Map<String, dynamic>;
    for (final k in ['lines', 'orders', 'writeOffs']) {
      totals.remove(k);
    }
    final lines = (c['items'] as List).length;
    final orders = (c['orders'] as List).length;
    final writeOffs = (c['writeOffs'] as List).length;
    expect([lines, orders, writeOffs], everyElement(greaterThan(0)));
    await _pump(tester, GlassReportsBox(answers: a));
    await openGlassReport(tester, ReportSection.cancellations);
    final pills = tester.widget<RgPills<int>>(
      find.byKey(const ValueKey('cancel-kinds')),
    );
    expect(
      [for (final p in pills.pills) p.count],
      ['${lines + orders + writeOffs}', '$lines', '$orders', '$writeOffs'],
    );
  });

  testWidgets('«Отмены»: бокс прислал ноль — стоит ноль, а не длина списка', (
    tester,
  ) async {
    final a = glassReportAnswers();
    final c = a['cancellations']! as Map<String, dynamic>;
    (c['totals'] as Map<String, dynamic>)['orders'] = 0;
    await _pump(tester, GlassReportsBox(answers: a));
    await openGlassReport(tester, ReportSection.cancellations);
    final pills = tester.widget<RgPills<int>>(
      find.byKey(const ValueKey('cancel-kinds')),
    );
    expect(pills.pills[2].count, '0');
  });

  testWidgets('«Отмены»: слагаемому — ширина по его подписи', (tester) async {
    await _pump(tester, GlassReportsBox());
    await openGlassReport(tester, ReportSection.cancellations);
    final parts = find.byKey(const ValueKey('cancel-parts'));
    double width(String label) => tester
        .getSize(
          find
              .ancestor(
                of: find.descendant(of: parts, matching: find.text(label)),
                matching: find.byType(Expanded),
              )
              .first,
        )
        .width;
    // «Отменённые заказы» длиннее «Снятых позиций» — и места ему больше;
    // поровну оно в свою треть не входило и обрезалось.
    expect(width('Отменённые заказы'), greaterThan(width('Снятые позиции')));
    expect(width('За счёт заведения'), greaterThan(width('Снятые позиции')));
  });

  testWidgets('«Отмены» на 1024: карточки своей высоты, список — до низа '
      'экрана', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      shellApp(
        home: GlassShellDemo(
          key: UniqueKey(),
          selected: DashboardTab.reports,
          body: ReportsTabScreen(
            api: GlassReportsBox(),
            now: glassReportsNow,
            stockApi: GlassReportsStock(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await openGlassReport(tester, ReportSection.cancellations);
    final hero = tester.getSize(find.byKey(const ValueKey('cancel-hero')));
    final why = tester.getSize(find.byKey(const ValueKey('cancel-why')));
    // Две причины — карточка на две строки, а не 196 px с пустотой.
    expect(hero.height, lessThan(196));
    expect(why.height, lessThan(140));
    // Список не уезжает под экран: его карточка кончается у нижнего поля,
    // отчёт целиком не листается.
    final list = find.ancestor(
      of: find.byKey(const ValueKey('cancel-kinds')),
      matching: find.byType(RgCard),
    );
    expect(tester.getBottomLeft(list.first).dy, closeTo(768 - 12, 1));
    expect(tester.getSize(list.first).height, greaterThanOrEqualTo(280));
    expect(tester.takeException(), isNull);
  });

  testWidgets('«Журнал»: роль словом, а не кодом', (tester) async {
    await _pump(tester, GlassReportsBox());
    await openGlassReport(tester, ReportSection.journal);
    expect(find.textContaining('Официант'), findsWidgets);
    expect(find.textContaining('WAITER'), findsNothing);
    expect(find.textContaining('CASHIER'), findsNothing);
  });

  testWidgets('«Блюда»: доли категорий на экране, строка — в зону касания', (
    tester,
  ) async {
    await _pump(tester, GlassReportsBox());
    await openGlassReport(tester, ReportSection.dishes);
    final card = find.byKey(const ValueKey('dishes-categories'));
    expect(
      find.descendant(of: card, matching: find.textContaining('%')),
      findsWidgets,
    );
    final row = find.ancestor(
      of: find.descendant(of: card, matching: find.text('Шашлыки')),
      matching: find.byType(InkWell),
    );
    expect(tester.getSize(row.first).height, greaterThanOrEqualTo(44));
  });

  testWidgets('«Доставка»: у «Заработали курьеры» есть прирост', (
    tester,
  ) async {
    final a = glassReportAnswers();
    final d = a['delivery']! as Map<String, dynamic>;
    (d['summary'] as Map<String, dynamic>)['courierFees'] = 220;
    (d['previous'] as Map<String, dynamic>)['courierFees'] = 200;
    await _pump(tester, GlassReportsBox(answers: a));
    await openGlassReport(tester, ReportSection.delivery);
    final delta = find.byKey(const ValueKey('delivery-couriers-delta'));
    expect(delta, findsOneWidget);
    expect(
      find.descendant(of: delta, matching: find.text('10%')),
      findsOneWidget,
    );
  });
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/models/report_json.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/accounting/accounting_expenses.dart';
import 'package:tap_console/screens/accounting/accounting_tab_screen.dart';
import 'package:tap_console/screens/reports/report_glass.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/accounting_fake_box.dart';
import '../support/glass_summary_acc_fixture.dart';

/// Экраны «Бухгалтерии» «Стекла»: состав каждого раздела по макету и
/// поведение, которое при перекладке легко потерять.
const _wide = Size(1366, 768);
const _sizes = [_wide, Size(1138, 710), Size(1024, 768)];

const _second = '0f000000-0000-4000-8000-000000000002';

/// Бокс со своими ответами на часть маршрутов; запись и отдельные ответы
/// можно придержать, чтобы поймать экран между касанием и ответом.
class _Box extends AccFakeBox {
  _Box({this.answers = const {}});

  /// Изменяемые: тест может подменить ответ перед «Обновить».
  final Map<String, Map<String, dynamic>> answers;

  /// Придержанные ответы: тест отпускает их сам.
  final held = <Completer<void>>[];
  bool Function(String method, String path, Map<String, String> query)? hold;

  @override
  Future<ReportJson> request(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, dynamic>? body,
  }) async {
    if (hold?.call(method, path, query) ?? false) {
      final gate = Completer<void>();
      held.add(gate);
      if (method != 'GET') {
        calls.add((method, path, query, body));
        await gate.future;
        return ReportJson({'id': body?['id'] ?? 'x'});
      }
      await gate.future;
    }
    final own = method == 'GET' ? answers[path] : null;
    if (own != null) {
      calls.add((method, path, query, body));
      return ReportJson(Map<String, dynamic>.from(own));
    }
    return super.request(method, path, query: query, body: body);
  }

  void release() {
    for (final g in held) {
      if (!g.isCompleted) g.complete();
    }
  }
}

Map<String, dynamic> _person(String id, String name, double left) => {
  ...(payroll['staff']! as List).first as Map<String, dynamic>,
  'userId': id,
  'name': name,
  'left': left,
  'entries': <Map<String, dynamic>>[],
};

/// Зарплата с двумя сотрудниками: первый — из общего набора.
Map<String, dynamic> _twoPeople() => {
  ...payroll,
  'staff': [
    (payroll['staff']! as List).first,
    _person(_second, 'Бердиева Айна', 900),
  ],
};

Finder _in(String key, Finder what) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: what);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  group('сегмент вкладок', () {
    testWidgets('шесть вкладок по порядку кабинета, выбранная — одна', (
      tester,
    ) async {
      await pumpGlassAccounting(tester, size: _wide);
      final seg = find.byKey(const ValueKey('acc-sections'));
      final names = [
        'Расходы',
        'Статьи',
        'Регулярные',
        'Прибыль',
        'Касса',
        'Зарплата',
      ];
      var x = -1.0;
      for (final n in names) {
        final tab = find.descendant(of: seg, matching: find.text(n));
        expect(tab, findsOneWidget, reason: n);
        final dx = tester.getTopLeft(tab).dx;
        expect(dx, greaterThan(x), reason: n);
        x = dx;
      }
      // Сегмент — одна стеклянная таблетка, а не шесть отдельных.
      expect(tester.widget(seg), isA<RgSegment<AccSection>>());
      expect(
        tester.widget<RgSegment<AccSection>>(seg).value,
        AccSection.expenses,
      );
      await tester.tap(find.descendant(of: seg, matching: find.text('Касса')));
      await tester.pumpAndSettle();
      expect(tester.widget<RgSegment<AccSection>>(seg).value, AccSection.cash);
      expect(find.byKey(const ValueKey('acc-cash-totals')), findsOneWidget);
    });

    testWidgets('листалка месяца есть там, где раздел про месяц', (
      tester,
    ) async {
      for (final (section, month) in const [
        (AccSection.expenses, true),
        (AccSection.categories, false),
        (AccSection.recurring, false),
        (AccSection.profit, true),
        (AccSection.cash, true),
        (AccSection.payroll, true),
      ]) {
        await pumpGlassAccounting(tester, size: _wide, section: section);
        expect(
          find.byKey(const ValueKey('acc-month')),
          month ? findsOneWidget : findsNothing,
          reason: section.name,
        );
        expect(
          find.byKey(const ValueKey('acc-month-prev')),
          month ? findsOneWidget : findsNothing,
          reason: section.name,
        );
      }
    });
  });

  group('«Статьи»', () {
    for (final size in _sizes) {
      testWidgets('список слева, пояснение справа, ${size.width.round()}', (
        tester,
      ) async {
        await pumpGlassAccounting(
          tester,
          size: size,
          section: AccSection.categories,
        );
        final list = find.byKey(const ValueKey('acc-categories-list'));
        final legend = find.byKey(const ValueKey('acc-categories-legend'));
        expect(
          tester.getTopRight(list).dx,
          lessThanOrEqualTo(tester.getTopLeft(legend).dx),
        );
        // Список тянется до низа экрана (поле 12 px).
        expect(tester.getBottomLeft(list).dy, closeTo(size.height - 12, 1));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('счёт статей в подписи, метки — у своих статей', (
      tester,
    ) async {
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.categories,
      );
      final all = categories.length;
      final accrual = categories.where((c) => c['accrual'] == true).length;
      final archived = categories.where((c) => c['archived'] == true).length;
      expect(
        find.text(
          'Статей: $all · делятся на дни месяца: $accrual · '
          'в архиве: $archived',
        ),
        findsOneWidget,
      );
      // Каждая статья — строкой списка; меток столько, сколько таких статей.
      for (final c in categories) {
        expect(
          _in('acc-categories-list', find.text(c['nameRu'] as String)),
          findsOneWidget,
        );
      }
      expect(
        _in('acc-categories-list', find.text('Делится на дни месяца')),
        findsNWidgets(accrual),
      );
      expect(
        _in('acc-categories-list', find.text('В архиве')),
        findsNWidgets(archived),
      );
      // Справа — почему нельзя править и что значат обе метки.
      expect(
        _in('acc-categories-legend', find.text('Только просмотр')),
        findsOneWidget,
      );
      expect(
        _in('acc-categories-legend', find.text('Делится на дни месяца')),
        findsOneWidget,
      );
      expect(
        _in('acc-categories-legend', find.text('В архиве')),
        findsOneWidget,
      );
      // Править нечем: ни «Добавить», ни карандаша, ни корзины.
      expect(find.byIcon(Icons.add), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
    });
  });

  group('«Касса»', () {
    Map<String, dynamic> withReversal() => {
      ...cash,
      'totals': {
        'EXPENSE': {'amount': '80.00', 'count': 1},
        'SALARY_ADVANCE': {'amount': '500.00', 'count': 1},
        'CASH_IN': {'amount': '300.00', 'count': 2},
        'CASH_OUT': {'amount': '0.00', 'count': 2},
      },
      'movements': [
        ...cash['movements']! as List,
        {
          'id': 'm3',
          'type': 'CASH_OUT',
          'amount': '1500.00',
          'comment': 'Выручку забрал владелец',
          'reversalOf': null,
          'createdAt': '2026-12-07T16:12:00.000Z',
        },
        {
          'id': 'm4',
          'type': 'CASH_OUT',
          'amount': '-1500.00',
          'comment': 'Ошиблись суммой',
          'reversalOf': 'm3',
          'createdAt': '2026-12-07T16:15:00.000Z',
        },
      ],
    };

    testWidgets('четыре итога строкой, под ними движения до низа экрана', (
      tester,
    ) async {
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.cash,
        box: _Box(answers: {'/cash-movements': withReversal()}),
      );
      final totals = find.byKey(const ValueKey('acc-cash-totals'));
      // Вид движения и сколько их — подписью, сумма — числом под ней.
      var x = -1.0;
      for (final (label, value) in const [
        ('Расход из кассы · × 1', '80.00 m'),
        ('Аванс · × 1', '500.00 m'),
        ('Внесение · × 2', '300.00 m'),
        ('Изъятие · × 2', '0.00 m'),
      ]) {
        final cell = find.descendant(of: totals, matching: find.text(label));
        expect(cell, findsOneWidget, reason: label);
        expect(
          find.descendant(of: totals, matching: find.text(value)),
          findsOneWidget,
          reason: label,
        );
        final dx = tester.getTopLeft(cell).dx;
        expect(dx, greaterThan(x), reason: label);
        x = dx;
      }
      final table = find.byKey(const ValueKey('acc-cash-table'));
      expect(
        tester.getTopLeft(table).dy,
        greaterThan(tester.getBottomLeft(totals).dy),
      );
      // Левой колонки макета (кассы, переводы) и плиток денег здесь нет:
      // вкладка только читает движения.
      expect(find.text('Кассы'), findsNothing);
      expect(find.text('Ждут решения'), findsNothing);
      expect(find.byType(GlassActionTile), findsOneWidget);
      expect(find.text('Обновить'), findsOneWidget);
    });

    testWidgets('сторно подписано и стоит с минусом красным', (tester) async {
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.cash,
        box: _Box(answers: {'/cash-movements': withReversal()}),
      );
      final table = find.byKey(const ValueKey('acc-cash-table'));
      expect(
        find.descendant(of: table, matching: find.text('сторно')),
        findsOneWidget,
      );
      final back = tester.widget<Text>(
        find.descendant(of: table, matching: find.text('-1500.00 m')),
      );
      expect(back.style!.color, AppColors.tintInk);
      final taken = tester.widget<Text>(
        find.descendant(of: table, matching: find.text('1500.00 m')),
      );
      expect(taken.style!.color, AppColors.ink);
      expect(
        find.descendant(of: table, matching: find.text('Ошиблись суммой')),
        findsOneWidget,
      );
    });

    testWidgets('движений нет — об этом сказано, итоги стоят нулями', (
      tester,
    ) async {
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.cash,
        box: _Box(
          answers: {
            '/cash-movements': {...cash, 'movements': <Object>[]},
          },
        ),
      );
      expect(find.text('В этом месяце движений по кассе нет.'), findsOneWidget);
      expect(find.byKey(const ValueKey('acc-cash-totals')), findsOneWidget);
    });
  });

  group('«Регулярные»', () {
    Map<String, dynamic> withStopped() => {
      'items': [
        ...templates,
        {
          ...templates.first,
          'id': 't2',
          'amount': 400,
          'dayOfMonth': 5,
          'startMonth': '2026-09',
          'endMonth': '2026-11',
          'comment': 'Реклама',
          'stopped': true,
        },
      ],
    };

    testWidgets('одна карточка: название, пояснение и список', (tester) async {
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.recurring,
        box: _Box(answers: {'/accounting/recurring': withStopped()}),
      );
      final card = find.byKey(const ValueKey('acc-recurring-list'));
      expect(card, findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.textContaining('сам создаёт строку каждого месяца'),
        ),
        findsOneWidget,
      );
      expect(_in('acc-template-t1', find.text('Аренда зала')), findsOneWidget);
      expect(
        _in('acc-template-t1', find.text('1-го числа каждого месяца')),
        findsOneWidget,
      );
      expect(
        _in('acc-template-t1', find.text('с 10.2026, пока не остановят')),
        findsOneWidget,
      );
      expect(_in('acc-template-t1', find.text('8000.00 m')), findsOneWidget);
      expect(_in('acc-template-t1', find.text('Остановить')), findsOneWidget);
      // Остановленный: метка вместо комментария, кнопки нет, строка серая.
      expect(_in('acc-template-t2', find.text('Остановлен')), findsOneWidget);
      expect(_in('acc-template-t2', find.text('Реклама')), findsNothing);
      expect(_in('acc-template-t2', find.text('Остановить')), findsNothing);
      expect(
        _in('acc-template-t2', find.text('с 09.2026 по 11.2026')),
        findsOneWidget,
      );
      final sum = tester.widget<Text>(
        _in('acc-template-t2', find.text('400.00 m')),
      );
      expect(sum.style!.color, AppColors.ink3);
    });

    testWidgets('«Остановить» спрашивает и останавливает этот расход', (
      tester,
    ) async {
      final box = await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.recurring,
      );
      await tester.tap(_in('acc-template-t1', find.text('Остановить')));
      await tester.pumpAndSettle();
      expect(box.writes(), isEmpty);
      await tester.tap(find.text('Остановить').last);
      await tester.pumpAndSettle();
      expect(box.writes().single.$1, 'DELETE');
      expect(box.writes().single.$2, '/accounting/recurring/t1');
    });

    testWidgets('без права вести бухгалтерию «Остановить» нет', (tester) async {
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.recurring,
        canManage: false,
      );
      expect(find.text('Аренда зала'), findsOneWidget);
      expect(find.text('Остановить'), findsNothing);
    });

    testWidgets('плитка «Добавить регулярный» — в две строки', (tester) async {
      for (final size in _sizes) {
        await pumpGlassAccounting(
          tester,
          size: size,
          section: AccSection.recurring,
        );
        final label = tester.widget<Text>(
          find.descendant(
            of: find.byKey(const ValueKey('acc-add-recurring')),
            matching: find.byType(Text),
          ),
        );
        expect(label.data, 'Добавить\nрегулярный');
        expect(label.maxLines, 2);
        expect(label.style!.fontSize, greaterThanOrEqualTo(13));
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('«Прибыль»', () {
    Finder sign(String s) => _in('acc-profit-flow', find.text(s));

    /// Прибыль месяца с такой разницей в кассе; остальное — из общего набора.
    Map<String, dynamic> withDiff(double diff) => {
      ...profit,
      'totals': line(25000, 9200, 9580, cashDiff: diff),
    };

    testWidgets('два главных числа, равенство и две карточки внизу', (
      tester,
    ) async {
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.profit,
        box: _Box(answers: {'/accounting/profit': withDiff(20)}),
      );
      // 25 000 − 9 200 = 15 800; − 0 − 0 − 9 580 + 20 = 6 240.
      expect(_in('acc-profit-total', find.text('6240.00 m')), findsOneWidget);
      expect(find.text('с 01.12.2026 по 09.12.2026'), findsOneWidget);
      for (final v in ['25000.00 m', '9200.00 m', '15800.00 m', '9580.00 m']) {
        expect(sign(v), findsOneWidget, reason: v);
      }
      expect(sign('='), findsNWidgets(2));
      expect(sign('−'), findsNWidgets(4));
      expect(sign('+'), findsOneWidget);
      // Излишек — обычным цветом.
      expect(tester.widget<Text>(sign('20.00 m')).style!.color, AppColors.ink);
      // Дни — слева, расходы по статьям — справа, обе карточки до низа.
      final days = find.byKey(const ValueKey('acc-profit-rows'));
      final cats = find.byKey(const ValueKey('acc-profit-categories'));
      expect(
        tester.getTopRight(days).dx,
        lessThanOrEqualTo(tester.getTopLeft(cats).dx),
      );
      expect(tester.getBottomLeft(days).dy, tester.getBottomLeft(cats).dy);
      expect(
        find.descendant(of: days, matching: find.text('08.12.2026')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: days, matching: find.text('-1000.00 m')),
        findsOneWidget,
      );
      for (final t in [
        'Аренда',
        '8000.00 m',
        'Прочее',
        'из них из кассы: 80.00 m',
        'из них авансы: 500.00 m',
      ]) {
        expect(
          find.descendant(of: cats, matching: find.text(t)),
          findsOneWidget,
          reason: t,
        );
      }
    });

    testWidgets('отрицательное слагаемое — ряд чисел без знаков', (
      tester,
    ) async {
      // Недостача −20: со знаками читалось бы «+ −20.00 m».
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.profit,
      );
      // Числа те же: 25 000 − 9 200 − 9 580 − 20 = 6 200.
      expect(_in('acc-profit-total', find.text('6200.00 m')), findsOneWidget);
      for (final v in [
        '25000.00 m',
        '9200.00 m',
        '15800.00 m',
        '9580.00 m',
        '6200.00 m',
      ]) {
        expect(sign(v), findsOneWidget, reason: v);
      }
      for (final s in ['=', '−', '+']) {
        expect(sign(s), findsNothing, reason: s);
      }
      // Недостача — красным, со своим минусом.
      expect(
        tester.widget<Text>(sign('-20.00 m')).style!.color,
        AppColors.tintInk,
      );
    });

    testWidgets('отрицательная прибыль знаков не убирает', (tester) async {
      // Итог может быть в минусе: 1 000 − 9 200 = −8 200; … = −17 780.
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.profit,
        box: _Box(
          answers: {
            '/accounting/profit': {...profit, 'totals': line(1000, 9200, 9580)},
          },
        ),
      );
      expect(sign('-17780.00 m'), findsOneWidget);
      expect(sign('='), findsNWidgets(2));
      expect(sign('−'), findsNWidgets(4));
      expect(sign('+'), findsOneWidget);
    });

    testWidgets('числа бокса не складываются — знаков между ними нет', (
      tester,
    ) async {
      // Слагаемые все неотрицательные — знаков нет только из-за итога.
      final totals = line(25000, 9200, 9580, cashDiff: 20)..['profit'] = 7000;
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.profit,
        box: _Box(
          answers: {
            '/accounting/profit': {...profit, 'totals': totals},
          },
        ),
      );
      expect(sign('7000.00 m'), findsOneWidget);
      for (final s in ['=', '−', '+']) {
        expect(sign(s), findsNothing, reason: s);
      }
    });

    testWidgets('«По месяцам» спрашивает бокс за месяц', (tester) async {
      final box = await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.profit,
      );
      await tester.tap(_in('acc-profit-group', find.text('По месяцам')));
      await tester.pumpAndSettle();
      final ask = box.calls.lastWhere((c) => c.$2 == '/accounting/profit');
      expect(ask.$3, {'groupBy': 'month', 'from': '2026-12', 'to': '2026-12'});
      expect(tester.takeException(), isNull);
    });
  });

  group('«Зарплата»', () {
    Finder flow(String s) =>
        find.descendant(of: find.byType(RgFlow), matching: find.text(s));

    RgRow row(WidgetTester tester, int i) => tester
        .widget<RgTable>(find.byKey(const ValueKey('acc-payroll-staff')))
        .rows[i];

    testWidgets('«Осталось» крупно и из чего оно сложилось', (tester) async {
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
      );
      // 3000 + 200 − 0 − 500 − 1000 = 1700.
      expect(
        tester
            .widget<RgNum>(find.byKey(const ValueKey('acc-payroll-left')))
            .text,
        '1700.00 m',
      );
      for (final v in ['3000.00 m', '200.00 m', '0.00 m', '500.00 m']) {
        expect(flow(v), findsOneWidget, reason: v);
      }
      expect(flow('+'), findsOneWidget);
      expect(flow('−'), findsNWidgets(3));
      expect(find.text('='), findsOneWidget);
    });

    testWidgets('«осталось» бокса не складывается — знаков нет', (
      tester,
    ) async {
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
        box: _Box(
          answers: {
            '/accounting/payroll': {
              ...payroll,
              'totals': {
                ...payroll['totals']! as Map<String, dynamic>,
                'left': 1900,
              },
            },
          },
        ),
      );
      expect(flow('+'), findsNothing);
      expect(flow('−'), findsNothing);
      expect(find.text('='), findsNothing);
    });

    GlassActionTile tile(WidgetTester tester, String id) =>
        tester.widget<GlassActionTile>(find.byKey(ValueKey('acc-tile-$id')));

    /// Красная «Выплатить»: своя плитка, с именем под подписью.
    AccAddTile pay(WidgetTester tester) => tester.widget<AccAddTile>(
      find.byKey(const ValueKey('acc-tile-payout')),
    );

    /// Включена ли плитка действия зарплаты.
    bool on(WidgetTester tester, String id) => id == 'payout'
        ? pay(tester).onPressed != null
        : tile(tester, id).onPressed != null;

    const hint = ValueKey('acc-payroll-hint');

    testWidgets('без касания не выбран никто: плитки выключены, подсказка', (
      tester,
    ) async {
      for (final size in _sizes) {
        await pumpGlassAccounting(
          tester,
          size: size,
          section: AccSection.payroll,
          box: _Box(answers: {'/accounting/payroll': _twoPeople()}),
        );
        expect(row(tester, 0).selected, isFalse);
        expect(row(tester, 1).selected, isFalse);
        for (final id in ['payout', 'bonus', 'deduction']) {
          expect(on(tester, id), isFalse, reason: id);
        }
        expect(pay(tester).sub, isNull);
        expect(
          tester.widget<Text>(find.byKey(hint)).data,
          'Выберите сотрудника в списке',
        );
        // Касание выключенной плитки формы не открывает.
        await tester.tap(
          find.byKey(const ValueKey('acc-tile-payout')),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('acc-entry-save')), findsNothing);
        // Выбрали — плитки включены, на «Выплатить» имя, подсказки нет.
        await tester.tap(find.text('Бердиева Айна'));
        await tester.pumpAndSettle();
        for (final id in ['payout', 'bonus', 'deduction']) {
          expect(on(tester, id), isTrue, reason: id);
        }
        expect(pay(tester).sub, 'Бердиева Айна');
        expect(tile(tester, 'bonus').count, isNull);
        expect(find.byKey(hint), findsNothing);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('после выплаты выбор сброшен', (tester) async {
      final box = _Box(answers: {'/accounting/payroll': _twoPeople()});
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
        box: box,
      );
      await tester.tap(find.text('Бердиева Айна'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('acc-tile-payout')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('acc-entry-save')));
      await tester.pumpAndSettle();
      expect(box.writes(), hasLength(1));
      expect(row(tester, 0).selected, isFalse);
      expect(row(tester, 1).selected, isFalse);
      expect(pay(tester).onPressed, isNull);
      expect(pay(tester).sub, isNull);
      expect(find.byKey(hint), findsOneWidget);
      // Вторая выплата без нового касания не уходит.
      await tester.tap(
        find.byKey(const ValueKey('acc-tile-payout')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('acc-entry-save')), findsNothing);
      expect(box.writes(), hasLength(1));
    });

    testWidgets('вышли из формы без записи — выбор остался', (tester) async {
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
        box: _Box(answers: {'/accounting/payroll': _twoPeople()}),
      );
      await tester.tap(find.text('Бердиева Айна'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('acc-tile-bonus')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('acc-form-back')));
      await tester.pumpAndSettle();
      expect(row(tester, 1).selected, isTrue);
      expect(pay(tester).sub, 'Бердиева Айна');
    });

    testWidgets('смена месяца сбрасывает выбор', (tester) async {
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
        box: _Box(answers: {'/accounting/payroll': _twoPeople()}),
      );
      await tester.tap(find.text('Бердиева Айна'));
      await tester.pumpAndSettle();
      expect(row(tester, 1).selected, isTrue);
      await tester.tap(find.byKey(const ValueKey('acc-month-prev')));
      await tester.pumpAndSettle();
      expect(row(tester, 0).selected, isFalse);
      expect(row(tester, 1).selected, isFalse);
      expect(pay(tester).onPressed, isNull);
      expect(find.byKey(hint), findsOneWidget);
      // И обратно в тот же месяц — тоже без выбора.
      await tester.tap(find.byKey(const ValueKey('acc-month-next')));
      await tester.pumpAndSettle();
      expect(row(tester, 1).selected, isFalse);
      expect(pay(tester).onPressed, isNull);
    });

    testWidgets('бокс прислал список в другом порядке — выбран тот же', (
      tester,
    ) async {
      final two = _twoPeople();
      final box = _Box(answers: {'/accounting/payroll': two});
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
        box: box,
      );
      await tester.tap(find.text('Бердиева Айна'));
      await tester.pumpAndSettle();
      expect(row(tester, 1).selected, isTrue);
      box.answers['/accounting/payroll'] = {
        ...two,
        'staff': (two['staff']! as List).reversed.toList(),
      };
      await tester.tap(find.text('Обновить'));
      await tester.pumpAndSettle();
      // Айна теперь первой строкой — и выбрана она, а не вторая строка.
      expect(row(tester, 0).key, const ValueKey('acc-staff-$_second'));
      expect(row(tester, 0).selected, isTrue);
      expect(row(tester, 1).selected, isFalse);
      expect(pay(tester).sub, 'Бердиева Айна');
      await tester.tap(find.byKey(const ValueKey('acc-tile-payout')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('acc-entry-save')));
      await tester.pumpAndSettle();
      expect(box.writes().single.$4!['userId'], _second);
      expect(box.writes().single.$4!['amount'], 900);
    });

    testWidgets('выбранного нет в новом ответе — не выбран никто', (
      tester,
    ) async {
      final two = _twoPeople();
      final box = _Box(answers: {'/accounting/payroll': two});
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
        box: box,
      );
      await tester.tap(find.text('Бердиева Айна'));
      await tester.pumpAndSettle();
      box.answers['/accounting/payroll'] = {
        ...two,
        'staff': [(two['staff']! as List).first],
      };
      await tester.tap(find.text('Обновить'));
      await tester.pumpAndSettle();
      expect(row(tester, 0).selected, isFalse);
      expect(pay(tester).onPressed, isNull);
      expect(find.byKey(hint), findsOneWidget);
    });

    testWidgets('пока бокс отвечает заново, плитки выключены', (tester) async {
      final box = _Box(answers: {'/accounting/payroll': _twoPeople()});
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
        box: box,
      );
      await tester.tap(find.text('Бердиева Айна'));
      await tester.pumpAndSettle();
      expect(pay(tester).onPressed, isNotNull);
      box.hold = (method, path, query) => path == '/accounting/payroll';
      await tester.tap(find.text('Обновить'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(box.held, hasLength(1));
      // Прежний список на экране, выбор виден, но платить по нему нельзя.
      expect(row(tester, 1).selected, isTrue);
      for (final id in ['payout', 'bonus', 'deduction']) {
        expect(on(tester, id), isFalse, reason: id);
      }
      await tester.tap(
        find.byKey(const ValueKey('acc-tile-payout')),
        warnIfMissed: false,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('acc-entry-save')), findsNothing);
      box.hold = null;
      box.release();
      await tester.pumpAndSettle();
      expect(pay(tester).onPressed, isNotNull);
      expect(pay(tester).sub, 'Бердиева Айна');
    });

    testWidgets('касание строки выбирает; «Выплатить» — выбранному', (
      tester,
    ) async {
      final box = _Box(answers: {'/accounting/payroll': _twoPeople()});
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
        box: box,
      );
      await tester.tap(find.text('Аманов Мерет').first);
      await tester.pumpAndSettle();
      expect(row(tester, 0).selected, isTrue);
      expect(row(tester, 1).selected, isFalse);
      await tester.tap(find.text('Бердиева Айна'));
      await tester.pumpAndSettle();
      expect(row(tester, 0).selected, isFalse);
      expect(row(tester, 1).selected, isTrue);
      // «Выплатить» — выбранному, и столько, сколько ему осталось.
      await tester.tap(find.byKey(const ValueKey('acc-tile-payout')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Бердиева Айна'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('acc-entry-save')));
      await tester.pumpAndSettle();
      final post = box.writes().single;
      expect(post.$4!['userId'], _second);
      expect(post.$4!['kind'], 'PAYOUT');
      expect(post.$4!['amount'], 900);
    });

    testWidgets('плитки: выплата, премия, удержание — у ведущего бухгалтерию', (
      tester,
    ) async {
      for (final size in _sizes) {
        await pumpGlassAccounting(
          tester,
          size: size,
          section: AccSection.payroll,
        );
        await tester.tap(find.text('Аманов Мерет').first);
        await tester.pumpAndSettle();
        for (final id in ['payout', 'bonus', 'deduction']) {
          expect(on(tester, id), isTrue, reason: id);
        }
        // Красная — одна: «Выплатить», с именем выбранного белым.
        expect(pay(tester).sub, 'Аманов Мерет');
        final name = tester.widget<Text>(
          find.descendant(
            of: find.byKey(const ValueKey('acc-tile-payout')),
            matching: find.text('Аманов Мерет'),
          ),
        );
        expect(name.style!.color, AppColors.onBrand);
        for (final id in ['bonus', 'deduction']) {
          expect(tile(tester, id).tone, GlassTileTone.glass, reason: id);
        }
        // Без сессии кассира аванс из ящика не выдают.
        expect(find.byKey(const ValueKey('acc-tile-advance')), findsNothing);
        expect(tester.takeException(), isNull);
      }
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
        canManage: false,
      );
      expect(find.text('Аманов Мерет'), findsOneWidget);
      for (final id in ['payout', 'bonus', 'deduction']) {
        expect(find.byKey(ValueKey('acc-tile-$id')), findsNothing, reason: id);
      }
    });

    testWidgets('«Записи»: список записей, плитки молчат, удаление на месте', (
      tester,
    ) async {
      final box = await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
      );
      await tester.tap(find.text('Аманов Мерет').first);
      await tester.pumpAndSettle();
      await tester.tap(_in('acc-payroll-tabs', find.text('Записи')));
      await tester.pumpAndSettle();
      // Здесь выбирать некого — и подсказки «выберите» нет.
      expect(find.byKey(hint), findsNothing);
      final list = find.byKey(const ValueKey('acc-payroll-entries'));
      expect(list, findsOneWidget);
      expect(find.byKey(const ValueKey('acc-payroll-staff')), findsNothing);
      for (final t in ['05.12.2026', '06.12.2026', 'За банкет', 'Премия']) {
        expect(
          find.descendant(of: list, matching: find.text(t)),
          findsOneWidget,
          reason: t,
        );
      }
      // Выбранного сотрудника здесь не видно — платить некому.
      expect(pay(tester).onPressed, isNull);
      await tester.tap(
        find
            .descendant(of: list, matching: find.byIcon(Icons.delete_outline))
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Удалить').last);
      await tester.pumpAndSettle();
      expect(box.writes().single.$2, '/accounting/payroll/entries/s1');
    });

    testWidgets('ушли с вкладки — плиток зарплаты в колонке нет', (
      tester,
    ) async {
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
      );
      expect(find.byKey(const ValueKey('acc-tile-payout')), findsOneWidget);
      await tester.tap(_in('acc-sections', find.text('Касса')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('acc-tile-payout')), findsNothing);
      expect(find.text('Выплатить'), findsNothing);
    });
  });

  group('форма расхода: список под формой', () {
    testWidgets('показывается только после ответа бокса за выбранный месяц', (
      tester,
    ) async {
      final box = _Box();
      await pumpGlassAccounting(tester, size: _wide, box: box);
      // Декабрь загружен: под формой — его расходы.
      await tester.tap(find.byKey(const ValueKey('acc-add-expense')));
      await tester.pumpAndSettle();
      expect(find.byType(ExpenseJournal), findsOneWidget);
      expect(
        tester.widget<ExpenseJournal>(find.byType(ExpenseJournal)).month,
        '2026-12',
      );
      await tester.tap(find.byKey(const ValueKey('acc-form-back')));
      await tester.pumpAndSettle();

      // Листаем на ноябрь, бокс за него ещё не ответил.
      box.hold = (method, path, query) =>
          path == '/accounting/expenses' && query['from'] == '2026-11';
      await tester.tap(find.byKey(const ValueKey('acc-month-prev')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(box.held, hasLength(1));
      await tester.tap(find.byKey(const ValueKey('acc-add-expense')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      // Форма открыта на ноябрь, но декабрьский список под неё не лёг.
      expect(find.byKey(const ValueKey('acc-expense-save')), findsOneWidget);
      expect(find.textContaining('11.2026'), findsWidgets);
      expect(find.byType(ExpenseJournal), findsNothing);
      await tester.tap(find.byKey(const ValueKey('acc-form-back')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Бокс ответил за ноябрь — теперь список есть, и он ноябрьский.
      box.hold = null;
      box.release();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('acc-add-expense')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ExpenseJournal>(find.byType(ExpenseJournal)).month,
        '2026-11',
      );
    });
  });

  group('двойное касание «Сохранить» — один запрос', () {
    Future<void> type(WidgetTester tester, String field, String text) async {
      await tester.enterText(
        find.descendant(
          of: find.byKey(ValueKey(field)),
          matching: find.byType(EditableText),
        ),
        text,
      );
      await tester.pump();
    }

    /// Жмёт «Сохранить» дважды, пока бокс молчит, потом даёт ему ответить.
    Future<void> saveTwice(
      WidgetTester tester,
      _Box box,
      String saveKey,
    ) async {
      box.hold = (method, path, query) => method != 'GET';
      final save = find.byKey(ValueKey(saveKey));
      expect(tester.widget<GlassActionTile>(save).onPressed, isNotNull);
      await tester.tap(save);
      await tester.pump();
      // Запрос ушёл, ответа нет: кнопка занята, второе касание — мимо.
      expect(tester.widget<GlassActionTile>(save).onPressed, isNull);
      await tester.tap(save, warnIfMissed: false);
      await tester.pump();
      await tester.tap(save, warnIfMissed: false);
      await tester.pump();
      expect(box.writes(), hasLength(1));
      box.release();
      await tester.pumpAndSettle();
      expect(box.writes(), hasLength(1));
      // Форма закрылась по ответу.
      expect(find.byKey(ValueKey(saveKey)), findsNothing);
    }

    testWidgets('расход', (tester) async {
      final box = _Box();
      await pumpGlassAccounting(tester, size: _wide, box: box);
      await tester.tap(find.byKey(const ValueKey('acc-add-expense')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('acc-choice-$catOther')));
      await tester.pump();
      await type(tester, 'acc-expense-amount', '640');
      await saveTwice(tester, box, 'acc-expense-save');
      expect(box.writes().single.$2, '/accounting/expenses');
      expect(box.writes().single.$4!['amount'], 640);
    });

    testWidgets('регулярный расход', (tester) async {
      final box = _Box();
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.recurring,
        box: box,
      );
      await tester.tap(find.byKey(const ValueKey('acc-add-recurring')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('acc-choice-$catRent')));
      await tester.pump();
      await type(tester, 'acc-template-amount', '8000');
      await saveTwice(tester, box, 'acc-template-save');
      expect(box.writes().single.$2, '/accounting/recurring');
      expect(box.writes().single.$4!['amount'], 8000);
    });

    testWidgets('выплата', (tester) async {
      final box = _Box();
      await pumpGlassAccounting(
        tester,
        size: _wide,
        section: AccSection.payroll,
        box: box,
      );
      await tester.tap(find.text('Аманов Мерет').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('acc-tile-payout')));
      await tester.pumpAndSettle();
      await saveTwice(tester, box, 'acc-entry-save');
      expect(box.writes().single.$2, '/accounting/payroll/entries');
      expect(box.writes().single.$4!['amount'], 1700);
    });
  });
}

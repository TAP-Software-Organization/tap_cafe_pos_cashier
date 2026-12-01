import 'package:tap_console/models/summary_report.dart';
import 'package:flutter_test/flutter_test.dart';

/// The one answer the summary screen is drawn from.
void main() {
  SummaryReport parse(Map<String, dynamic> json) =>
      SummaryReport.fromJson(json);

  test('reads the money as figures, not strings', () {
    final report = parse(const {
      'period': 'week',
      'money': {
        'turnover': '1240.50',
        'orders': 42,
        'averageCheck': '29.54',
        'serviceCharge': '112.00',
        'discounts': '0.00',
        'writeOff': '15.00',
        'cancelledOrders': 2,
      },
    });

    expect(report.period, 'week');
    expect(report.money.turnover, 1240.5);
    expect(report.money.orders, 42);
    expect(report.money.averageCheck, 29.54);
    expect(report.money.writeOff, 15);
    expect(report.money.cancelledOrders, 2);
  });

  test('no orders means no average check, not an average of nothing', () {
    final report = parse(const {
      'money': {'turnover': '0.00', 'orders': 0, 'averageCheck': null},
    });

    expect(report.money.averageCheck, isNull);
  });

  test('reads the hours that had something in them', () {
    final report = parse(const {
      'byHour': [
        {'hour': 12, 'orders': 3, 'turnover': '90.00'},
        {'hour': 19, 'orders': 8, 'turnover': '410.00'},
      ],
    });

    expect(report.byHour.map((h) => h.hour), [12, 19]);
    expect(report.byHour.last.turnover, 410);
  });

  test('names a dish in the language the console is set to', () {
    final report = parse(const {
      'topDishes': [
        {
          'nameSnapshot': 'Latte',
          'nameRuSnapshot': 'Латте',
          'nameTmSnapshot': null,
          'quantity': 64,
          'turnover': '1792.00',
        },
      ],
    });

    final dish = report.topDishes.single;
    expect(dish.nameForLang('ru'), 'Латте');
    expect(dish.nameForLang('en'), 'Latte');
    // Nothing in Turkmen on these sales — the English name beats an empty one.
    expect(dish.nameForLang('tm'), 'Latte');
    expect(dish.quantity, 64);
  });

  test('a kitchen that only prints reports no cooking time', () {
    final report = parse(const {
      'kitchen': {'cooked': 0, 'cookMinutes': null, 'refusalsByReason': []},
    });

    expect(report.kitchen.cookMinutes, isNull);
    expect(report.kitchen.refusals, 0);
  });

  test('a box from before the median still answers with its average', () {
    // Такая коробка шлёт только averageMinutes — своё среднее по всем
    // блюдам. Это худшая цифра, чем медиана, но единственная, которая у
    // неё есть, и показать её лучше, чем прочерк.
    final report = parse(const {
      'kitchen': {'cooked': 16, 'averageMinutes': 787, 'refusalsByReason': []},
    });

    expect(report.kitchen.cookMinutes, 787);
    expect(report.kitchen.forgotten, 0);
  });

  test('tickets left on the screen are counted apart from the time', () {
    final report = parse(const {
      'kitchen': {
        'cooked': 16,
        'cookMinutes': 17,
        'forgotten': 3,
        'refusalsByReason': [],
      },
    });

    expect(report.kitchen.cookMinutes, 17);
    expect(report.kitchen.cooked, 16);
    expect(report.kitchen.forgotten, 3);
  });

  test('adds up the refusals whatever the reasons were', () {
    final report = parse(const {
      'kitchen': {
        'cooked': 40,
        'cookMinutes': 12,
        'refusalsByReason': [
          {'reason': 'OUT_OF_STOCK', 'count': 2},
          {'reason': 'QUALITY', 'count': 1},
        ],
      },
    });

    expect(report.kitchen.cookMinutes, 12);
    expect(report.kitchen.refusals, 3);
    expect(report.kitchen.refusalsByReason.first.reason, 'OUT_OF_STOCK');
  });

  test('an answer with nothing in it does not crash the screen', () {
    final report = parse(const {});

    expect(report.money.orders, 0);
    expect(report.byHour, isEmpty);
    expect(report.topDishes, isEmpty);
    expect(report.kitchen.cooked, 0);
  });
}

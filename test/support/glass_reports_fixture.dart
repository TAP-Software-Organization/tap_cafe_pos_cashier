import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/dashboard_tab.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/models/report_json.dart';
import 'package:tap_console/models/report_period.dart';
import 'package:tap_console/models/summary_report.dart';
import 'package:tap_console/screens/reports/reports_tab_screen.dart';
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/services/reports_api_service.dart';
import 'package:tap_console/services/stock_api_service.dart';
import 'package:tap_console/services/table_time_api_service.dart';
import 'package:tap_console/utils/api_error_message.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import 'glass_shell.dart';

/// Подставной бокс для снимков и проверок раскладки отчётов «Стекла»:
/// цифры — как на макетах `GlassRep*.png`.
class GlassReportsBox extends ReportsApiService {
  GlassReportsBox({Map<String, Object>? answers, this.failing = const {}})
    : answers = answers ?? glassReportAnswers();

  final Map<String, Object> answers;

  /// Отчёты, на которых бокс «падает»: не 404, а сбой — сеть, отказ.
  final Set<String> failing;
  final asked = <(String, Map<String, String>)>[];

  @override
  Future<SummaryReport> fetchSummary(String period) async =>
      throw Exception('no answer');

  @override
  Future<ReportJson> fetchReport(
    String report, {
    Map<String, String> query = const {},
  }) async {
    asked.add((report, query));
    if (failing.contains(report)) throw Exception('connection reset');
    final a = answers[report];
    if (a == null) throw const BoxTooOld('Failed to load the report');
    if (a is List) return ReportJson({'items': a});
    return ReportJson(a as Map<String, dynamic>);
  }
}

/// Накладные и пересчёты склада — документы, их отдают свои маршруты.
class GlassReportsStock extends StockApiService {
  @override
  Future<List<SupplyInvoiceSummary>> invoices({
    String? supplierId,
    String? storagePlaceId,
    DateTime? from,
    DateTime? to,
    int? take,
    int? skip,
  }) async => (skip ?? 0) > 0
      ? const []
      : [
          SupplyInvoiceSummary(
            id: 'i1',
            receivedAt: DateTime(2026, 12, 25, 9, 20),
            total: 1250,
            lines: 7,
            number: 'НК-41',
            supplier: 'Süýt öýi',
            placeNameEn: 'Store',
            placeNameRu: 'Склад',
            receivedBy: 'Айна',
          ),
        ];

  @override
  Future<List<StockCountSummary>> counts({
    String? storagePlaceId,
    DateTime? from,
    DateTime? to,
    int? take,
    int? skip,
  }) async => (skip ?? 0) > 0
      ? const []
      : [
          StockCountSummary(
            id: 'c1',
            status: 'POSTED',
            countedAt: DateTime(2026, 12, 24, 23, 40),
            typedLines: 41,
            differences: 3,
            placeNameEn: 'Store',
            placeNameRu: 'Склад',
            countedBy: 'Мерген',
          ),
        ];
}

/// «Время столов»: три стола бильярдной.
class GlassReportsTableTime extends TableTimeApiService {
  @override
  Future<TableTimeReport> report({DateTime? from, DateTime? to}) async =>
      TableTimeReport.fromJson({
        'total': {
          'minutes': 1260,
          'timeRevenue': '2520.00',
          'foodRevenue': '1890.00',
          'revenue': '4410.00',
        },
        'rows': [
          for (final (n, m, t, f) in const [
            ('Стол 1', 540, 1080, 960),
            ('Стол 2', 420, 840, 610),
            ('Стол 3', 300, 600, 320),
          ])
            {
              'tableId': n,
              'tableName': n,
              'hallName': 'Бильярд',
              'sessions': m ~/ 90,
              'minutes': m,
              'occupancy': m ~/ 9,
              'timeRevenue': '$t.00',
              'foodRevenue': '$f.00',
              'revenue': '${t + f}.00',
              'perHour': ((t + f) * 60 / m).toStringAsFixed(2),
            },
        ],
      });
}

final glassReportsNow = DateTime(2026, 12, 25, 19, 42);

String _utc(int d, int h, int m) =>
    DateTime(2026, 12, d, h, m).toUtc().toIso8601String();

Map<String, dynamic> _dish(
  String ru,
  String cat,
  int qty,
  int orders,
  num price,
  num discount,
  num revenue,
  num share,
  String abc, {
  String kind = 'DISH',
}) => {
  'key': ru,
  'dishId': ru,
  'kind': kind,
  'name': ru,
  'nameRu': ru,
  'category': cat,
  'categoryRu': cat,
  'categoryId': cat,
  'qty': qty,
  'orders': orders,
  'gross': revenue + discount,
  'discount': discount,
  'revenue': revenue,
  'avgPrice': price,
  'share': share,
  'abc': abc,
};

Map<String, dynamic> _cashFigures({
  required String opening,
  required String cash,
  required String card,
  required String expenses,
  required String expected,
  String? counted,
  String diff = '0.00',
  String explained = '0.00',
  String unexplained = '0.00',
  required String real,
}) => {
  'openingCash': opening,
  'system': {
    'cash': cash,
    'card': card,
    'other': '0.00',
    'total': '${double.parse(cash) + double.parse(card)}',
  },
  'till': {
    'cashIn': '500.00',
    'expenses': expenses,
    'advances': '0.00',
    'cashOut': '2000.00',
  },
  'expected': {'cash': expected, 'card': card},
  'counted': {'cash': counted, 'card': counted == null ? null : card},
  'difference': {
    'cash': counted == null ? null : diff,
    'card': counted == null ? null : '0.00',
    'total': diff,
  },
  'explained': {'cash': explained, 'card': '0.00', 'total': explained},
  'unexplained': {'cash': unexplained, 'card': '0.00', 'total': unexplained},
  'realMoney': real,
};

Map<String, dynamic> _shift(
  String id,
  int day,
  String who, {
  bool open = false,
  required Map<String, dynamic> figures,
  List<Map<String, dynamic>> explanations = const [],
}) => {
  'id': id,
  'day': '2026-12-${day.toString().padLeft(2, '0')}',
  'status': open ? 'OPEN' : 'CLOSED',
  'openedAt': _utc(day, 9, 2),
  'closedAt': open ? null : _utc(day, 23, 40),
  'openedBy': {'id': who, 'name': who},
  'closedBy': open ? null : {'id': who, 'name': who},
  'reconciled': !open,
  'sales': {
    'bills': 86,
    'dishes': '11460.00',
    'tableTime': '0.00',
    'serviceCharges': '1020.00',
    'discounts': '320.00',
    'delivery': '391.00',
    'booking': '0.00',
    'tax': '0.00',
    'revenue': '12480.00',
    'onCredit': '700.00',
    'cancelledCount': 2,
    'cancelledTotal': '255.00',
    'cancelledItemsCount': 5,
    'voidedItemsCount': 3,
    'voidedItemsTotal': '160.00',
  },
  ...figures,
  'explanations': explanations,
};

/// Ответы бокса на все отчёты вкладки.
Map<String, Object> glassReportAnswers() {
  final today = _cashFigures(
    opening: '1380.00',
    cash: '7200.00',
    card: '4730.00',
    expenses: '300.00',
    expected: '8280.00',
    real: '11930.00',
  );
  final yesterday = _cashFigures(
    opening: '300.00',
    cash: '6900.00',
    card: '4520.00',
    expenses: '320.00',
    expected: '5380.00',
    counted: '5310.00',
    diff: '-70.00',
    explained: '-50.00',
    unexplained: '-20.00',
    real: '11400.00',
  );
  final product = {
    'id': 'p1',
    'nameEn': 'Lamb',
    'nameRu': 'Баранина, корейка',
    'nameTm': 'Goýun eti',
    'baseUnit': 'G',
    'minQty': '5000',
  };
  final place = {'id': 's1', 'nameEn': 'Kitchen', 'nameRu': 'Кухня'};
  return {
    'shifts': {
      'shifts': [
        {
          'id': 's-today',
          'status': 'OPEN',
          'openedAt': _utc(25, 9, 2),
          'closedAt': null,
          'openedBy': {'id': 'u1', 'name': 'Айна'},
          'closedBy': null,
          'reconciled': false,
        },
        {
          'id': 's-24',
          'status': 'CLOSED',
          'openedAt': _utc(24, 9, 5),
          'closedAt': _utc(24, 23, 40),
          'openedBy': {'id': 'u1', 'name': 'Айна'},
          'closedBy': {'id': 'u1', 'name': 'Айна'},
          'reconciled': true,
          'cashDifference': '-70',
          'cardDifference': '0',
        },
      ],
    },
    'sales': {
      'summary': {
        'revenue': 12480,
        'orders': 86,
        'guests': 214,
        'avgCheck': 145.12,
        'discounts': 320,
        'deliveryFees': 391,
        'writeOffs': 45,
        'cancelledOrders': 2,
        'cancelledAmount': 255,
        'paid': 11780,
        'refunds': 0,
        'onTab': 700,
        'onTabOrders': 3,
        'debtsRepaid': 150,
        'debtsRepaidCount': 1,
        'moneyIn': 11930,
      },
      'previous': {
        'revenue': 11555,
        'orders': 80,
        'guests': 190,
        'avgCheck': 144.4,
        'discounts': 300,
        'writeOffs': 60,
      },
      'byDay': [
        for (var d = 19; d <= 25; d++)
          {
            'date': '2026-12-$d',
            'revenue': 9000 + (d * 733) % 4000,
            'orders': 60 + d,
            'guests': 150 + d * 2,
            'discounts': 200 + d * 5,
          },
      ],
      'byHour': [
        for (final (h, v) in const [
          (9, 310),
          (10, 480),
          (11, 760),
          (12, 1420),
          (13, 2180),
          (14, 1890),
          (15, 940),
          (16, 620),
          (17, 1100),
          (18, 1730),
          (19, 1050),
        ])
          {'hour': h, 'orders': v ~/ 150, 'revenue': v},
      ],
      'byWeekday': [
        for (var w = 1; w <= 7; w++)
          {'weekday': w, 'orders': 60 + w * 4, 'revenue': 8000 + w * 700},
      ],
      'channels': [
        {'type': 'DINE_IN', 'orders': 58, 'revenue': 9240, 'guests': 180},
        {'type': 'DELIVERY', 'orders': 14, 'revenue': 1980, 'guests': 14},
        {'type': 'TAKEAWAY', 'orders': 11, 'revenue': 1080, 'guests': 17},
        {'type': 'STAFF', 'orders': 3, 'revenue': 180, 'guests': 3},
      ],
      'payments': [
        {'method': 'CASH', 'payments': 52, 'amount': 7200, 'refunds': 0},
        {'method': 'CARD', 'payments': 31, 'amount': 4730, 'refunds': 0},
      ],
      'plannedPayments': <Object>[],
      'sources': {
        'stations': [
          {'name': 'Кухня', 'revenue': 8730, 'lines': 214},
          {'name': 'Бар', 'revenue': 1610, 'lines': 187},
          {'name': 'Кальян', 'revenue': 600, 'lines': 6},
        ],
        'tableTime': {'amount': 520, 'sessions': 4},
        'charges': [
          {'name': 'Обслуживание 10 %', 'amount': 1020, 'orders': 58},
        ],
        'discounts': [
          {'name': 'Постоянный гость', 'amount': 320, 'orders': 9},
        ],
      },
    },
    'dishes': {
      'totals': {'revenue': 11460, 'qty': 318, 'discount': 320, 'dishes': 47},
      'items': [
        _dish('Шашлык из баранины', 'Шашлыки', 38, 31, 95, 40, 3610, .315, 'A'),
        _dish('Люля-кебаб', 'Шашлыки', 31, 26, 60, 0, 1860, .162, 'A'),
        _dish(
          'Плов по-туркменски',
          'Горячие блюда',
          24,
          21,
          70,
          0,
          1680,
          .147,
          'A',
        ),
        _dish('Чай зелёный, чайник', 'Бар', 42, 30, 25, 0, 1050, .092, 'A'),
        _dish(
          'Сет «Мангал на двоих»',
          'Шашлыки',
          4,
          4,
          180,
          60,
          720,
          .063,
          'B',
          kind: 'COMBO',
        ),
        _dish(
          'Салат «Цезарь» с курицей',
          'Салаты',
          12,
          11,
          55,
          10,
          650,
          .057,
          'B',
        ),
        _dish('Кальян на чаше', 'Кальян', 6, 6, 100, 0, 600, .052, 'B'),
        _dish('Лаваш', 'Горячие блюда', 36, 30, 5, 0, 180, .016, 'C'),
        _dish('Шашлык куриный', 'Шашлыки', 0, 0, 55, 0, 0, 0, 'C'),
      ],
      'categories': [
        {
          'category': 'Шашлыки',
          'categoryRu': 'Шашлыки',
          'categoryId': 'Шашлыки',
          'qty': 73,
          'revenue': 6190,
        },
        {
          'category': 'Горячие блюда',
          'categoryRu': 'Горячие блюда',
          'categoryId': 'Горячие блюда',
          'qty': 28,
          'revenue': 1890,
        },
        {
          'category': 'Бар',
          'categoryRu': 'Бар',
          'categoryId': 'Бар',
          'qty': 187,
          'revenue': 1610,
        },
        {
          'category': 'Салаты',
          'categoryRu': 'Салаты',
          'categoryId': 'Салаты',
          'qty': 12,
          'revenue': 650,
        },
        {
          'category': 'Кальян',
          'categoryRu': 'Кальян',
          'categoryId': 'Кальян',
          'qty': 6,
          'revenue': 600,
        },
      ],
    },
    'staff': {
      'waiters': [
        {
          'userId': 'u2',
          'name': 'Мерген',
          'orders': 34,
          'revenue': 5120,
          'guests': 90,
          'cancelled': 1,
          'discounts': 120,
          'avgCheck': 150.59,
        },
        {
          'userId': 'u1',
          'name': 'Айна',
          'orders': 29,
          'revenue': 4310,
          'guests': 71,
          'cancelled': 1,
          'discounts': 140,
          'avgCheck': 148.62,
        },
        {
          'userId': 'u3',
          'name': 'Гулялек',
          'orders': 21,
          'revenue': 2900,
          'guests': 49,
          'cancelled': 0,
          'discounts': 60,
          'avgCheck': 138.1,
        },
        {
          'userId': null,
          'name': null,
          'phone': null,
          'orders': 2,
          'revenue': 150,
          'guests': 4,
          'cancelled': 0,
          'discounts': 0,
          'avgCheck': 75,
        },
      ],
      'cashiers': [
        {
          'userId': 'u1',
          'name': 'Айна',
          'payments': 83,
          'amount': 11930,
          'cash': 7200,
          'card': 4730,
          'giftCard': 0,
          'debtsRepaid': 150,
          'refunds': 0,
          'received': 11930,
        },
      ],
    },
    'cancellations': {
      'totals': {
        'orders': 2,
        'ordersAmount': 255,
        'lines': 3,
        'linesAmount': 160,
        'writeOffs': 1,
        'writeOffsAmount': 45,
      },
      'orders': [
        {
          'id': 'o1',
          'number': 1052,
          'publicNumber': 1052,
          'type': 'DINE_IN',
          'total': 95,
          'createdAt': _utc(25, 16, 40),
          'reason': 'Гость передумал и ушёл',
          'by': 'Айна',
        },
        {
          'id': 'o2',
          'number': 1049,
          'publicNumber': 1049,
          'type': 'DELIVERY',
          'total': 160,
          'createdAt': _utc(25, 14, 5),
          'reason': 'Не дозвонились',
          'by': 'Айна',
        },
      ],
      'itemReasons': [
        {'reason': 'WRONG_ITEM', 'lines': 2, 'qty': 2, 'amount': 120},
        {'reason': 'TOO_SLOW', 'lines': 1, 'qty': 1, 'amount': 40},
      ],
      'items': [
        {
          'id': 'i1',
          'orderNumber': 1056,
          'name': 'Caesar',
          'nameRu': 'Салат «Цезарь» с курицей',
          'qty': 1,
          'amount': 65,
          'reason': 'WRONG_ITEM',
          'note': 'Принесли не то',
          'at': _utc(25, 18, 52),
          'by': 'Айна',
        },
      ],
      'writeOffs': [
        {
          'id': 'o3',
          'number': 1040,
          'total': 45,
          'amount': 45,
          'reason': 'день рождения',
          'at': _utc(25, 13, 0),
          'by': 'Айна',
        },
      ],
    },
    'debts': {
      'openCount': 9,
      'totalOwed': '1850.00',
      'debts': [
        {
          'id': 'x',
          'orderNumber': 1031,
          'debtorKind': 'CUSTOMER',
          'debtorName': 'Аман Бердыев',
          'amount': '400.00',
          'repaidAmount': '150.00',
          'remaining': '250.00',
          'createdAt': _utc(23, 20, 10),
          'closedAt': null,
          'payments': <Object>[],
        },
        {
          'id': 'y',
          'orderNumber': 1012,
          'debtorKind': 'CUSTOMER',
          'debtorName': 'Сельби',
          'amount': '300.00',
          'repaidAmount': '0.00',
          'remaining': '300.00',
          'createdAt': _utc(22, 21, 0),
          'closedAt': null,
          'payments': <Object>[],
        },
      ],
    },
    'shift-cash': {
      'period': {'from': '2026-12-24', 'to': '2026-12-25', 'dayStart': null},
      'shifts': [
        _shift('s-today', 25, 'Айна', open: true, figures: today),
        _shift(
          's-24',
          24,
          'Айна',
          figures: yesterday,
          explanations: [
            {
              'id': 'e1',
              'kind': 'UNRECORDED_EXPENSE',
              'amount': '-50.00',
              'comment': 'такси за продуктами',
              'reversalOf': null,
              'reversed': false,
              'createdByName': 'Расул',
            },
          ],
        ),
      ],
      'days': [
        {'day': '2026-12-25', 'shifts': 1, ...today},
        {'day': '2026-12-24', 'shifts': 1, ...yesterday},
      ],
      'totals': {
        'shifts': 2,
        ..._cashFigures(
          opening: '1680.00',
          cash: '14100.00',
          card: '9250.00',
          expenses: '620.00',
          expected: '13660.00',
          counted: '5310.00',
          diff: '-70.00',
          explained: '-50.00',
          unexplained: '-20.00',
          real: '23330.00',
        ),
      },
    },
    'events': {
      'truncated': false,
      'staff': [
        {'id': '00000000-0000-0000-0000-000000000001', 'name': 'Айна'},
        {'id': '00000000-0000-0000-0000-000000000002', 'name': 'Мерген'},
      ],
      'events': [
        {
          'id': 'e1',
          'at': _utc(25, 19, 38),
          'orderId': 'o8',
          'orderNumber': 1058,
          'action': 'order.created',
          'actorUserId': '00000000-0000-0000-0000-000000000002',
          'actorName': 'Мерген',
          'actorRole': 'WAITER',
          'device': 'waiter',
          'amount': null,
          'details': null,
        },
        {
          'id': 'e2',
          'at': _utc(25, 19, 30),
          'orderId': 'o6',
          'orderNumber': 1056,
          'action': 'payment.captured',
          'actorUserId': '00000000-0000-0000-0000-000000000001',
          'actorName': 'Айна',
          'actorRole': 'CASHIER',
          'device': 'cashier',
          'amount': 845.5,
          'details': {'type': 'CASH', 'given': 900, 'change': 54.5},
        },
        {
          'id': 'e3',
          'at': _utc(25, 16, 40),
          'orderId': 'o2',
          'orderNumber': 1052,
          'action': 'order.cancelled',
          'actorUserId': '00000000-0000-0000-0000-000000000001',
          'actorName': 'Айна',
          'actorRole': 'CASHIER',
          'device': 'cashier',
          'amount': 95,
          'details': {'reason': 'Гость передумал и ушёл'},
        },
      ],
    },
    'delivery': {
      'summary': {
        'orders': 14,
        'fees': 391,
        'freeOrders': 2,
        'closedOrders': 12,
        'closedFees': 340,
        'courierFees': 280,
        'cashCollected': 1650,
        'cashHandedOver': 1500,
        'avgFee': 27.9,
        'openOrders': 2,
        'openFees': 51,
        'cafeKeeps': 111,
        'cashOnHand': 150,
        'cancelledOrders': 0,
        'cancelledFees': 0,
      },
      'previous': {'orders': 11, 'fees': 300},
      'byDay': [
        {
          'date': '2026-12-25',
          'orders': 14,
          'fees': 391,
          'courierFees': 280,
          'cafeKeeps': 111,
        },
      ],
      'byCourier': [
        {
          'courierId': 'c1',
          'name': 'Керим',
          'orders': 9,
          'delivered': 8,
          'fees': 251,
          'courierFees': 180,
          'cafeKeeps': 71,
          'cashCollected': 1100,
          'cashHandedOver': 1000,
          'cashOnHand': 100,
        },
        {
          'courierId': 'c2',
          'name': 'Батыр',
          'orders': 5,
          'delivered': 4,
          'fees': 140,
          'courierFees': 100,
          'cafeKeeps': 40,
          'cashCollected': 550,
          'cashHandedOver': 500,
          'cashOnHand': 50,
        },
      ],
      'byFee': [
        {'fee': 30, 'orders': 9, 'amount': 270},
        {'fee': 40, 'orders': 3, 'amount': 121},
        {'fee': 0, 'orders': 2, 'amount': 0},
      ],
    },
    'stock/turnover': {
      'items': [
        {
          'product': product,
          'avgCost': '0.0900',
          'opening': '10000',
          'purchase': '5000',
          'production': '0',
          'transferIn': '0',
          'returns': '0',
          'incoming': '5000',
          'sale': '3000',
          'productionOut': '0',
          'waste': '500',
          'transferOut': '0',
          'outgoing': '3500',
          'adjust': '-100',
          'closing': '11400',
          'openingValue': '900',
          'incomingValue': '450',
          'outgoingValue': '315',
          'wasteValue': '45',
          'closingValue': '1026',
        },
      ],
    },
    'stock/waste': {
      'byReason': [
        {'reason': 'SPOILED', 'quantity': '500', 'value': '45'},
      ],
      'byProduct': [
        {
          'product': product,
          'reason': 'SPOILED',
          'quantity': '500',
          'value': '45',
        },
      ],
    },
    'stock/movements': {
      'total': 1,
      'rows': [
        {
          'id': 'm1',
          'occurredAt': _utc(25, 9, 0),
          'qtyDelta': '-500',
          'valueDelta': '0',
          'reason': 'WASTE',
          'wasteReason': 'SPOILED',
          'note': null,
          'product': product,
          'storagePlace': place,
          'createdByUser': {'id': 'u2', 'username': 'Айна'},
        },
      ],
    },
    'stock/balances': [
      {'product': product, 'place': place, 'onHand': '11400', 'value': '1026'},
    ],
  };
}

/// Ответы бокса за одну идущую смену — так он отвечает на «Текущую смену».
///
/// В общих ответах отчёт «Касса» отдаёт обе смены на любой запрос, а у
/// сегодняшней внесения и изъятия не входят в «должно быть». Здесь смена
/// одна и её деньги сходятся так, как их складывает бокс:
/// открытие + наличные + внесения − расходы − авансы − изъятия.
Map<String, Object> glassReportAnswersOneShift({
  String cashIn = '0.00',
  String cashOut = '0.00',
  String? expected,
}) {
  final answers = glassReportAnswers();
  final cash = answers['shift-cash']! as Map<String, dynamic>;
  final shift = Map<String, dynamic>.of(
    (cash['shifts'] as List).first as Map<String, dynamic>,
  );
  shift['till'] = {
    ...shift['till'] as Map<String, dynamic>,
    'cashIn': cashIn,
    'cashOut': cashOut,
  };
  if (expected != null) {
    shift['expected'] = {
      ...shift['expected'] as Map<String, dynamic>,
      'cash': expected,
    };
  }
  cash['shifts'] = [shift];
  cash['days'] = [(cash['days'] as List).first];
  cash['totals'] = {
    'shifts': 1,
    for (final k in const [
      'openingCash',
      'system',
      'till',
      'expected',
      'counted',
      'difference',
      'explained',
      'unexplained',
      'realMoney',
    ])
      k: shift[k],
  };
  return answers;
}

/// Вкладка «Отчёты» в оболочке кассы на подставном боксе.
Future<GlassReportsBox> pumpGlassReports(
  WidgetTester tester, {
  required Size size,
  Map<String, Object>? answers,
  ReportPeriod? period,
  bool settle = true,
  Set<String> failing = const {},
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final box = GlassReportsBox(answers: answers, failing: failing);
  await tester.pumpWidget(
    shellApp(
      home: GlassShellDemo(
        key: UniqueKey(),
        selected: DashboardTab.reports,
        body: ReportsTabScreen(
          api: box,
          now: glassReportsNow,
          initialPeriod: period,
          showTableTime: true,
          stockApi: GlassReportsStock(),
          tableTimeApi: GlassReportsTableTime(),
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }
  return box;
}

/// Открывает раздел в списке слева.
Future<void> openGlassReport(
  WidgetTester tester,
  ReportSection section, {
  bool settle = true,
}) async {
  await tester.tap(find.byKey(ValueKey('report-section-${section.name}')));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }
}

/// Открыть вид отчёта «Склад» по его названию в сегменте. На узком экране
/// вид может лежать в списке под последней таблеткой сегмента.
Future<void> openStockView(WidgetTester tester, String label) async {
  final seg = find.byKey(const ValueKey('stock-views'));
  final tab = find.descendant(of: seg, matching: find.text(label));
  if (tab.hitTestable().evaluate().isEmpty) {
    await tester.tap(
      find.descendant(of: seg, matching: find.byType(GlassPill)).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
  } else {
    await tester.tap(tab.hitTestable().first);
  }
  await tester.pumpAndSettle();
}

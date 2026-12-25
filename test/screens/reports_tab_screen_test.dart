import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/report_json.dart';
import 'package:tap_console/models/report_period.dart';
import 'package:tap_console/models/summary_report.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/reports/report_glass.dart';
import 'package:tap_console/screens/reports/reports_tab_screen.dart';
import 'package:tap_console/models/receiving.dart';
import 'package:tap_console/services/reports_api_service.dart';
import 'package:tap_console/services/stock_api_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/utils/api_error_message.dart';

/// A box that answers the reports from prepared JSON and remembers what it
/// was asked. A report it has no answer for is a 404 — an older box.
class FakeBox extends ReportsApiService {
  FakeBox(this.answers, {this.first, this.firstFails = false});

  final Map<String, Object> answers;
  final asked = <(String, Map<String, String>)>[];

  /// `/reports/shifts` — the list the screen reads to offer «По сменам».
  /// Kept apart from [asked], which is what the report on the screen wanted:
  /// a test counting the report's own calls should not count this one.
  final shiftsAsked = <Map<String, String>>[];

  /// The day the cafe closed its first bill, as «Всё время» asks for it.
  final DateTime? first;

  /// A box that cannot answer that question at all.
  final bool firstFails;

  int firstAsked = 0;

  /// `/reports/summary?period=all` — where [ReportsApiService.firstDay] reads
  /// the day the cafe opened its first bill. Answered here rather than
  /// overriding `firstDay` itself, so the service's own caching is what the
  /// tests see.
  @override
  Future<SummaryReport> fetchSummary(String period) async {
    firstAsked++;
    if (firstFails || first == null) throw Exception('no answer');
    return SummaryReport.fromJson({
      'period': period,
      'from': first!.toIso8601String(),
      'to': _now.toIso8601String(),
    });
  }

  @override
  Future<ReportJson> fetchReport(
    String report, {
    Map<String, String> query = const {},
  }) async {
    if (report == 'shifts') {
      shiftsAsked.add(query);
    } else {
      asked.add((report, query));
    }
    final a = answers[report];
    if (a == null) throw const BoxTooOld('Failed to load the report');
    if (a is List) return ReportJson({'items': a});
    return ReportJson(a as Map<String, dynamic>);
  }
}

final _now = DateTime(2026, 12, 8, 15, 30);

/// The stock routes, which keep deliveries and stocktakes as documents.
class FakeStock extends StockApiService {
  FakeStock({this.invoiceList = const [], this.countList = const []});

  final List<SupplyInvoiceSummary> invoiceList;
  final List<StockCountSummary> countList;

  /// The periods the screen asked these documents for.
  final asked = <(String, DateTime?, DateTime?)>[];

  /// Every `take` the screen asked with. The box refuses anything over 200
  /// («take must not be greater than 200») and then builds no report at
  /// all, so this is worth holding onto.
  final takes = <int?>[];

  /// Страницы, которые просили: skip каждой.
  final skips = <int?>[];

  @override
  Future<List<SupplyInvoiceSummary>> invoices({
    String? supplierId,
    String? storagePlaceId,
    DateTime? from,
    DateTime? to,
    int? take,
    int? skip,
  }) async {
    asked.add(('invoices', from, to));
    takes.add(take);
    skips.add(skip);
    return invoiceList.skip(skip ?? 0).take(take ?? 50).toList();
  }

  @override
  Future<List<StockCountSummary>> counts({
    String? storagePlaceId,
    DateTime? from,
    DateTime? to,
    int? take,
    int? skip,
  }) async {
    asked.add(('counts', from, to));
    takes.add(take);
    skips.add(skip);
    return countList.skip(skip ?? 0).take(take ?? 50).toList();
  }
}

/// The period buttons scroll sideways when they do not all fit, so «Всё
/// время» is brought into view before it is pressed.
Future<void> tapAllTime(WidgetTester tester) async {
  final button = find.text('Всё время');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

/// Панели «Продаж» лежат по вкладкам одной карточки. Вкладка, которая не
/// вошла в ряд, стоит в списке под «Ещё».
Future<void> openTab(WidgetTester tester, String label) async {
  if (find.text(label).hitTestable().evaluate().isEmpty) {
    await tester.tap(find.text('Ещё').last);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(label).hitTestable().last);
  await tester.pumpAndSettle();
}

Future<FakeBox> pump(
  WidgetTester tester,
  Map<String, Object> answers, {
  bool showSales = true,
  bool showStock = true,
  ReportPeriod? period,
  DateTime? first,
  bool firstFails = false,
  StockApiService? stockApi,
}) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final box = FakeBox(answers, first: first, firstFails: firstFails);
  LanguageProvider.instance.setLanguage('ru');
  await tester.pumpWidget(
    ChangeNotifierProvider<LanguageProvider>.value(
      value: LanguageProvider.instance,
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ReportsTabScreen(
            api: box,
            now: _now,
            showSales: showSales,
            showStock: showStock,
            initialPeriod: period,
            stockApi: stockApi,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return box;
}

/// `/reports/sales` exactly as the box sends it.

/// `/reports/shifts` — two shifts of one day and the night one before them,
/// newest first, as the box answers.
List<Map<String, dynamic>> shiftList() => [
  {
    'id': 's-evening',
    'status': 'OPEN',
    'openedAt': '2026-12-08T16:00:00.000Z',
    'closedAt': null,
    'openedBy': {'id': 'u1', 'name': 'Айгуль'},
    'closedBy': null,
    'reconciled': false,
  },
  {
    'id': 's-day',
    'status': 'CLOSED',
    'openedAt': '2026-12-08T04:00:00.000Z',
    'closedAt': '2026-12-08T16:00:00.000Z',
    'openedBy': {'id': 'u1', 'name': 'Айгуль'},
    'closedBy': {'id': 'u1', 'name': 'Айгуль'},
    'reconciled': true,
    'cashDifference': '-45',
    'cardDifference': '0',
  },
  {
    'id': 's-night',
    'status': 'CLOSED',
    'openedAt': '2026-12-07T16:00:00.000Z',
    'closedAt': '2026-12-07T20:30:00.000Z',
    'openedBy': {'id': 'u2', 'name': 'Мерджен'},
    'closedBy': {'id': 'u2', 'name': 'Мерджен'},
    'reconciled': true,
    'cashDifference': '0',
    'cardDifference': '0',
  },
];

Map<String, dynamic> sales() => {
  'period': {
    'from': '2026-12-08',
    'to': '2026-12-08',
    'days': 1,
    'timezone': 'Asia/Ashgabat',
  },
  'currency': 'TMT',
  'summary': {
    'revenue': 1240.5,
    'orders': 42,
    'guests': 77,
    'avgCheck': 29.535714,
    'subtotal': 1300,
    'discounts': 59.5,
    'deliveryFees': 0,
    'bookingFees': 0,
    'tax': 0,
    'writeOffs': 0,
    'cancelledOrders': 2,
    'cancelledAmount': 64,
    'paid': 1100,
    'refunds': 20,
    'onTab': 140.5,
    'onTabOrders': 3,
    'debtsRepaid': 54,
    'debtsRepaidCount': 1,
    'moneyIn': 1134,
  },
  'previous': {
    'revenue': 1000,
    'orders': 40,
    'guests': 70,
    'avgCheck': 25,
    'discounts': 0,
    'writeOffs': 0,
  },
  'byDay': [
    {
      'date': '2026-12-08',
      'revenue': 1240.5,
      'orders': 42,
      'guests': 77,
      'discounts': 59.5,
    },
  ],
  'byHour': [
    {'hour': 12, 'orders': 10, 'revenue': 300},
    {'hour': 13, 'orders': 32, 'revenue': 940.5},
  ],
  'byWeekday': [
    {'weekday': 2, 'orders': 42, 'revenue': 1240.5},
  ],
  'channels': [
    {'type': 'DINE_IN', 'orders': 40, 'revenue': 1200, 'guests': 75},
    {'type': 'TAKEAWAY', 'orders': 2, 'revenue': 40.5, 'guests': 2},
  ],
  'payments': [
    {'method': 'CASH', 'payments': 30, 'amount': 800, 'refunds': 20},
    {'method': 'CARD', 'payments': 9, 'amount': 300, 'refunds': 0},
  ],
  'plannedPayments': [
    {'method': 'CASH', 'orders': 42, 'revenue': 1240.5},
  ],
};

void main() {
  group('Продажи', () {
    testWidgets('opens on today and asks the box for that day', (tester) async {
      final box = await pump(tester, {'sales': sales()});

      expect(box.asked.single.$1, 'sales');
      expect(box.asked.single.$2, {'from': '2026-12-08', 'to': '2026-12-08'});
      expect(find.text('08.12.2026'), findsOneWidget);
    });

    testWidgets('shows the cabinet\'s figures', (tester) async {
      await pump(tester, {'sales': sales()});

      expect(find.text('Выручка'), findsWidgets);
      expect(find.text('1240.50 m'), findsWidgets);
      // «Получено денег» — крупным итогом и итогом равенства под ним:
      // оплачено + погашенные долги − возвраты.
      expect(find.text('Получено денег'), findsNWidgets(2));
      expect(find.text('1134.00 m'), findsNWidgets(2));
      expect(find.text('Оплачено на кассе'), findsOneWidget);
      expect(find.text('1100.00 m'), findsOneWidget);
      // «В долг» — рядом с равенством, за чертой, вместе с числом заказов.
      expect(find.textContaining('В долг · '), findsOneWidget);
      expect(find.text('140.50 m'), findsOneWidget);
      expect(find.textContaining('Погашено долгов'), findsOneWidget);
      expect(find.text('54.00 m'), findsOneWidget);
      expect(find.text('Возвраты'), findsOneWidget);
      expect(find.text('20.00 m'), findsOneWidget);
      // +24% on the 1000 before.
      expect(find.textContaining('24%'), findsOneWidget);
    });

    testWidgets('says the till took the money, by method', (tester) async {
      await pump(tester, {'sales': sales()});

      // The till's own payments, not what the guests said they would use.
      expect(find.text('Принятые оплаты'), findsOneWidget);
      expect(find.text('Наличные'), findsOneWidget);
      expect(find.text('800.00 m'), findsOneWidget);
      // Каналы — на соседней вкладке той же карточки.
      expect(find.text('В зале'), findsNothing);
      await openTab(tester, 'По каналам');
      expect(find.text('В зале'), findsOneWidget);
      expect(find.text('Наличные'), findsNothing);
    });

    testWidgets('a switch of period asks again for those days', (tester) async {
      final box = await pump(tester, {'sales': sales()});

      await tester.tap(find.text('7 дней'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Вчера'));
      await tester.pumpAndSettle();

      expect(box.asked.map((a) => a.$2).toList(), [
        {'from': '2026-12-08', 'to': '2026-12-08'},
        {'from': '2026-12-02', 'to': '2026-12-08'},
        {'from': '2026-12-07', 'to': '2026-12-07'},
      ]);
    });

    testWidgets('«Всё время» runs from the cafe\'s first bill to today', (
      tester,
    ) async {
      final box = await pump(tester, {
        'sales': sales(),
      }, first: DateTime(2026, 3, 17));

      await tapAllTime(tester);

      // The first ask is the longest window a report reaches, sent before the
      // box has said where the history starts; the second is the real one.
      expect(box.asked.last.$2, {'from': '2026-03-17', 'to': '2026-12-08'});
      expect(find.text('17.03 — 08.12.2026'), findsOneWidget);
    });

    testWidgets('a cafe older than a report keeps the longest window', (
      tester,
    ) async {
      // 366 days back from 08.12.2026 is 08.12.2025: a bill from 2023 is
      // further back than the box will build a report for.
      final box = await pump(tester, {
        'sales': sales(),
      }, first: DateTime(2023, 1, 5));

      await tapAllTime(tester);

      expect(box.asked.last.$2, {'from': '2025-12-08', 'to': '2026-12-08'});
    });

    testWidgets('no answer about the first bill still shows a report', (
      tester,
    ) async {
      final box = await pump(tester, {'sales': sales()}, firstFails: true);

      await tapAllTime(tester);

      expect(box.asked.last.$2, {'from': '2025-12-08', 'to': '2026-12-08'});
      expect(find.text('Не удалось'), findsNothing);
    });

    testWidgets('the first day is asked once, not on every switch', (
      tester,
    ) async {
      final box = await pump(tester, {
        'sales': sales(),
      }, first: DateTime(2026, 3, 17));

      await tapAllTime(tester);
      await tester.tap(find.text('Вчера'));
      await tester.pumpAndSettle();
      await tapAllTime(tester);

      // Asked once: a cafe's first day does not move, so the service keeps it.
      expect(box.firstAsked, 1);
      expect(box.asked.last.$2, {'from': '2026-03-17', 'to': '2026-12-08'});
    });

    testWidgets('«Обновить» asks again for the same days', (tester) async {
      final box = await pump(tester, {'sales': sales()});

      await tester.tap(find.text('Обновить'));
      await tester.pumpAndSettle();

      expect(box.asked.length, 2);
      expect(box.asked[1].$1, box.asked[0].$1);
      expect(box.asked[1].$2, box.asked[0].$2);
    });

    testWidgets('an empty answer does not break the screen', (tester) async {
      await pump(tester, {'sales': <String, dynamic>{}});

      expect(find.text('0.00 m'), findsWidgets);
      await openTab(tester, 'По дням');
      expect(find.text('За этот период продаж нет'), findsOneWidget);
    });
  });

  group('часы', () {
    /// A box 1.1.16 on: `period` carries the time keys, null for whole days.
    Map<String, dynamic> knowsHours() => {
      ...sales(),
      'period': {
        ...sales()['period'] as Map<String, dynamic>,
        'timeFrom': null,
        'timeTo': null,
        'timeMode': null,
      },
    };

    testWidgets(
      '«Часы» → «Применить» asks the box for those hours of the day',
      (tester) async {
        final box = await pump(tester, {'sales': knowsHours()});

        await tester.tap(find.byKey(const ValueKey('report-hours')));
        await tester.pumpAndSettle();
        expect(find.text('Каждый день'), findsOneWidget);
        expect(find.text('Подряд'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('report-hours-apply')));
        await tester.pumpAndSettle();

        expect(box.asked.last.$2, {
          'from': '2026-12-08',
          'to': '2026-12-08',
          'timeFrom': '18:00',
          'timeTo': '23:00',
          'timeMode': 'daily',
        });
        expect(
          find.text('08.12.2026 · 18:00–23:00 каждый день'),
          findsOneWidget,
        );
        expect(find.text('18:00–23:00'), findsOneWidget);
      },
    );

    testWidgets('the hours stay when the days change', (tester) async {
      final box = await pump(
        tester,
        {'sales': knowsHours()},
        period: ReportPeriod.preset(
          ReportPreset.today,
          now: _now,
          hours: const ReportHours(22 * 60, 3 * 60),
        ),
      );

      await tester.tap(find.text('7 дней'));
      await tester.pumpAndSettle();

      expect(box.asked.last.$2, {
        'from': '2026-12-02',
        'to': '2026-12-08',
        'timeFrom': '22:00',
        'timeTo': '03:00',
        'timeMode': 'daily',
      });
    });

    testWidgets(
      'an older box ignores hours: whole days, and «update the box»',
      (tester) async {
        final box = await pump(
          tester,
          {'sales': sales()},
          period: ReportPeriod.preset(
            ReportPreset.today,
            now: _now,
            hours: const ReportHours(18 * 60, 23 * 60),
          ),
        );

        expect(box.asked.first.$2['timeFrom'], '18:00');
        // Asked again without them — its figures are whole days.
        expect(box.asked.last.$2, {'from': '2026-12-08', 'to': '2026-12-08'});
        expect(find.text('Часы: обновите бокс до 1.1.16'), findsOneWidget);
        expect(find.text('08.12.2026'), findsOneWidget);
        expect(find.text('1240.50 m'), findsWidgets);
      },
    );
  });

  group('an older box', () {
    testWidgets('a 404 says to update the box, not an error dump', (
      tester,
    ) async {
      await pump(tester, const {});

      expect(find.text('Обновите бокс до 1.1.13'), findsOneWidget);
      expect(find.textContaining('Cannot GET'), findsNothing);
      expect(find.textContaining('Exception'), findsNothing);
      // No retry under the message: the box will not grow the route on its
      // own. The one «Обновить» is the header's.
      expect(find.text('Обновить'), findsOneWidget);
    });

    testWidgets('every section says the same', (tester) async {
      await pump(tester, const {});

      for (final section in ['Блюда', 'Отмены', 'Журнал', 'Доставка']) {
        await tester.tap(find.text(section).first);
        await tester.pumpAndSettle();
        expect(find.text('Обновите бокс до 1.1.13'), findsOneWidget);
      }
    });
  });

  group('sections', () {
    testWidgets('without reports.view only the stock reports are offered', (
      tester,
    ) async {
      final box = await pump(tester, {
        'stock/turnover': {'items': <Object>[]},
        'stock/waste': {'byReason': <Object>[], 'byProduct': <Object>[]},
      }, showSales: false);

      expect(find.text('Продажи'), findsNothing);
      expect(find.text('Оборотная ведомость'), findsWidgets);
      expect(box.asked.map((a) => a.$1), ['stock/turnover', 'stock/waste']);
      // The stock reports take instants, the first and last of the day.
      expect(box.asked.first.$2.keys, containsAll(['from', 'to']));
      expect(box.asked.first.$2['from'], contains('T'));
    });

    testWidgets('dishes: names in the till\'s language, ABC class', (
      tester,
    ) async {
      await pump(tester, {
        'sales': sales(),
        'dishes': {
          'totals': {'revenue': 200, 'qty': 10, 'discount': 0, 'dishes': 1},
          'items': [
            {
              'key': 'd1',
              'dishId': 'd1',
              'kind': 'DISH',
              'name': 'Latte',
              'nameRu': 'Латте',
              'category': 'Coffee',
              'categoryRu': 'Кофе',
              'qty': 10,
              'orders': 8,
              'gross': 200,
              'discount': 0,
              'revenue': 200,
              'avgPrice': 20,
              'share': 1,
              'abc': 'A',
            },
          ],
          'categories': [
            {
              'category': 'Coffee',
              'categoryRu': 'Кофе',
              'qty': 10,
              'revenue': 200,
              'dishes': 1,
              'share': 1,
            },
          ],
        },
      });

      await tester.tap(find.text('Блюда').first);
      await tester.pumpAndSettle();

      expect(find.text('Латте'), findsOneWidget);
      expect(find.text('Latte'), findsNothing);
      expect(find.text('Кофе'), findsWidgets);
      expect(find.text('100.0%'), findsOneWidget);
    });

    /// Два блюда в двух категориях одной папки, плюс категория без папки.
    Map<String, dynamic> dishesWithFolder() {
      Map<String, dynamic> item(
        String name,
        String catId,
        String cat, {
        String? folderId,
        String? folder,
        required double revenue,
        required int qty,
      }) => {
        'key': name,
        'dishId': name,
        'kind': 'DISH',
        'name': name,
        'categoryId': catId,
        'category': cat,
        if (folderId != null) 'folderId': folderId,
        if (folder != null) 'folder': folder,
        'qty': qty,
        'orders': qty,
        'gross': revenue,
        'discount': 0,
        'revenue': revenue,
        'avgPrice': revenue / qty,
        'share': 0.5,
        'abc': 'A',
      };
      return {
        'totals': {'revenue': 300, 'qty': 30, 'discount': 0, 'dishes': 3},
        'items': [
          item(
            'Latte',
            'c1',
            'Coffee',
            folderId: 'f1',
            folder: 'Drinks',
            revenue: 150,
            qty: 10,
          ),
          item(
            'Cola',
            'c2',
            'Soda',
            folderId: 'f1',
            folder: 'Drinks',
            revenue: 100,
            qty: 10,
          ),
          item('Plov', 'c3', 'Mains', revenue: 50, qty: 10),
        ],
        'categories': [
          {
            'categoryId': 'c1',
            'category': 'Coffee',
            'folderId': 'f1',
            'folder': 'Drinks',
            'qty': 10,
            'revenue': 150,
            'dishes': 1,
            'share': 0.5,
          },
          {
            'categoryId': 'c2',
            'category': 'Soda',
            'folderId': 'f1',
            'folder': 'Drinks',
            'qty': 10,
            'revenue': 100,
            'dishes': 1,
            'share': 0.33,
          },
          {
            'categoryId': 'c3',
            'category': 'Mains',
            'qty': 10,
            'revenue': 50,
            'dishes': 1,
            'share': 0.17,
          },
        ],
      };
    }

    Future<void> openDishes(WidgetTester tester) async {
      await tester.tap(find.text('Блюда').first);
      await tester.pumpAndSettle();
    }

    testWidgets('по категориям: папка стоит свёрнутой и считает свои '
        'категории вместе', (tester) async {
      await pump(tester, {'sales': sales(), 'dishes': dishesWithFolder()});
      await openDishes(tester);

      // Папка — одна строка; её категорий не видно, пока она закрыта.
      // Смотрим только в саму панель: ниже, в таблице блюд, названия
      // категорий стоят у каждого блюда и к папкам отношения не имеют.
      Finder inPanel(String t) => find.descendant(
        of: find.byKey(const ValueKey('dishes-categories')),
        matching: find.text(t),
      );
      expect(inPanel('Drinks'), findsOneWidget);
      expect(inPanel('Coffee'), findsNothing);
      expect(inPanel('Soda'), findsNothing);
      // Категория без папки стоит сама по себе, как и до папок.
      expect(inPanel('Mains'), findsOneWidget);
      // 150 + 100 — сумма папки, а не её самой большой категории.
      expect(find.text('250.00 m'), findsOneWidget);
    });

    testWidgets('по категориям: папка разворачивается в свои категории', (
      tester,
    ) async {
      await pump(tester, {'sales': sales(), 'dishes': dishesWithFolder()});
      await openDishes(tester);

      await tester.tap(find.text('Drinks'));
      await tester.pumpAndSettle();

      Finder inPanel(String t) => find.descendant(
        of: find.byKey(const ValueKey('dishes-categories')),
        matching: find.text(t),
      );
      expect(inPanel('Coffee'), findsOneWidget);
      expect(inPanel('Soda'), findsOneWidget);
      // Полоска категории меряется внутри папки, а не по всему отчёту:
      // 150 — самая большая в папке, 100 — две трети от неё.
      final bars = tester
          .widgetList<RgBar>(
            find.descendant(
              of: find.byKey(const ValueKey('dishes-categories')),
              matching: find.byType(RgBar),
            ),
          )
          .map((b) => b.share)
          .toList();
      expect(bars, hasLength(4));
      expect(bars[1], 1.0);
      expect(bars[2], closeTo(100 / 150, 0.001));
    });

    testWidgets('по категориям: стрелка у категории открывает её блюда с '
        'кнопкой печати', (tester) async {
      await pump(tester, {'sales': sales(), 'dishes': dishesWithFolder()});
      await openDishes(tester);

      await tester.tap(find.text('Drinks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Coffee').first);
      await tester.pumpAndSettle();

      // Новый экран: заголовок называет папку и категорию, в таблице только
      // её блюдо, и его доля считается от категории.
      expect(find.textContaining('Drinks · '), findsOneWidget);
      expect(find.text('Coffee'), findsWidgets);
      expect(find.text('Latte'), findsWidgets);
      expect(find.text('Cola'), findsNothing);
      expect(find.text('Plov'), findsNothing);
      expect(find.text('100.0%'), findsWidgets);
      expect(find.text('Печать'), findsWidgets);
    });

    testWidgets('по категориям: без папок список такой же, как был', (
      tester,
    ) async {
      final d = dishesWithFolder();
      for (final c in (d['categories'] as List).cast<Map<String, dynamic>>()) {
        c.remove('folderId');
        c.remove('folder');
      }
      await pump(tester, {'sales': sales(), 'dishes': d});
      await openDishes(tester);

      // Ни папки, ни сворачивания: три категории подряд, как на старом боксе.
      Finder inPanel(String t) => find.descendant(
        of: find.byKey(const ValueKey('dishes-categories')),
        matching: find.text(t),
      );
      expect(inPanel('Drinks'), findsNothing);
      expect(inPanel('Coffee'), findsOneWidget);
      expect(inPanel('Soda'), findsOneWidget);
      expect(inPanel('Mains'), findsOneWidget);
    });

    testWidgets('debts: the period does not apply, strings are money', (
      tester,
    ) async {
      final box = await pump(tester, {
        'sales': sales(),
        'debts': {
          'openCount': 1,
          'totalOwed': '54.00',
          'debts': [
            {
              'id': 'x',
              'orderNumber': 12,
              'debtorKind': 'CUSTOMER',
              'debtorName': 'Aman',
              'amount': '80.00',
              'repaidAmount': '26.00',
              'remaining': '54.00',
              'createdAt': '2026-12-07T10:00:00.000Z',
              'closedAt': null,
              'payments': <Object>[],
            },
          ],
        },
      });

      await tester.tap(find.text('Долги').first);
      await tester.pumpAndSettle();

      expect(box.asked.last.$1, 'debts');
      expect(box.asked.last.$2, {'status': 'open'});
      expect(find.text('Aman'), findsOneWidget);
      expect(find.text('54.00 m'), findsWidgets);
      expect(find.text('№12'), findsOneWidget);
    });
  });

  testWidgets('every section draws the box\'s JSON without an error', (
    tester,
  ) async {
    final product = {
      'id': 'p1',
      'nameEn': 'Milk',
      'nameRu': 'Молоко',
      'nameTm': 'Süýt',
      'baseUnit': 'ML',
      'minQty': '5000',
    };
    final place = {'id': 's1', 'nameEn': 'Bar', 'nameRu': 'Бар'};
    await pump(tester, {
      'sales': sales(),
      'staff': {
        'waiters': [
          {
            'userId': 'u1',
            'name': 'Merdan',
            'phone': '+99361000000',
            'orders': 12,
            'revenue': 600,
            'guests': 20,
            'cancelled': 1,
            'discounts': 10,
            'avgCheck': 50,
          },
          {
            'userId': null,
            'name': null,
            'phone': null,
            'orders': 2,
            'revenue': 40,
            'guests': 2,
            'cancelled': 0,
            'discounts': 0,
            'avgCheck': 20,
          },
        ],
        'cashiers': [
          {
            'userId': 'u2',
            'name': 'Aýna',
            'payments': 30,
            'amount': 1100,
            'cash': 800,
            'card': 300,
            'giftCard': 0,
            'refunds': 20,
          },
        ],
      },
      'cancellations': {
        'totals': {
          'orders': 1,
          'ordersAmount': 64,
          'lines': 1,
          'linesAmount': 12,
          'writeOffs': 1,
          'writeOffsAmount': 30,
        },
        'orders': [
          {
            'id': 'o1',
            'number': 15,
            'publicNumber': 7,
            'type': 'DINE_IN',
            'total': 64,
            'createdAt': '2026-12-08T08:00:00.000Z',
            'reason': 'Гость ушёл',
            'by': 'Merdan',
          },
        ],
        'itemReasons': [
          {'reason': 'TOO_SLOW', 'lines': 1, 'qty': 1, 'amount': 12},
        ],
        'items': [
          {
            'id': 'i1',
            'orderNumber': 16,
            'name': 'Tea',
            'nameRu': 'Чай',
            'qty': 1,
            'amount': 12,
            'reason': 'TOO_SLOW',
            'note': 'ждал 40 минут',
            'at': '2026-12-08T09:00:00.000Z',
            'by': 'Aýna',
          },
        ],
        'writeOffs': [
          {
            'id': 'o2',
            'number': 17,
            'total': 30,
            'amount': 30,
            'reason': 'день рождения',
            'at': '2026-12-08T10:00:00.000Z',
            'by': 'Aýna',
          },
        ],
      },
      'events': {
        'truncated': true,
        'staff': [
          {'id': '00000000-0000-0000-0000-000000000001', 'name': 'Aýna'},
        ],
        'events': [
          {
            'id': 'e1',
            'at': '2026-12-08T09:00:00.000Z',
            'orderId': 'o1',
            'orderNumber': 15,
            'action': 'payment.captured',
            'actorUserId': '00000000-0000-0000-0000-000000000001',
            'actorName': 'Aýna',
            'actorRole': 'CASHIER',
            'device': 'cashier',
            'amount': 64,
            'details': {'type': 'CASH', 'given': 100, 'change': 36},
          },
          {
            'id': 'e2',
            'at': '2026-12-08T09:05:00.000Z',
            'orderId': 'o3',
            'orderNumber': null,
            'action': 'order.something_new',
            'actorUserId': null,
            'actorName': null,
            'actorRole': null,
            'device': 'guest',
            'amount': null,
            'details': null,
          },
        ],
      },
      'delivery': {
        'summary': {
          'orders': 3,
          'fees': 30,
          'freeOrders': 1,
          'closedOrders': 2,
          'closedFees': 20,
          'courierFees': 15,
          'cashCollected': 200,
          'cashHandedOver': 150,
          'avgFee': 10,
          'openOrders': 1,
          'openFees': 10,
          'cafeKeeps': 15,
          'cashOnHand': 50,
          'cancelledOrders': 0,
          'cancelledFees': 0,
        },
        'previous': {'orders': 1, 'fees': 10},
        'byDay': [
          {
            'date': '2026-12-08',
            'orders': 3,
            'fees': 30,
            'courierFees': 15,
            'cafeKeeps': 15,
          },
        ],
        'byCourier': [
          {
            'courierId': 'c1',
            'name': 'Batyr',
            'orders': 3,
            'delivered': 2,
            'fees': 30,
            'courierFees': 15,
            'cafeKeeps': 15,
            'cashCollected': 200,
            'cashHandedOver': 150,
            'cashOnHand': 50,
          },
        ],
        'byFee': [
          {'fee': 15, 'orders': 2, 'amount': 30},
          {'fee': 0, 'orders': 1, 'amount': 0},
        ],
      },
      'stock/turnover': {
        'from': '2026-12-07T19:00:00.000Z',
        'to': '2026-12-08T18:59:59.999Z',
        'items': [
          {
            'product': product,
            'avgCost': '0.0200',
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
            'openingValue': '200',
            'incomingValue': '100',
            'outgoingValue': '70',
            'wasteValue': '10',
            'closingValue': '228',
          },
        ],
      },
      'stock/waste': {
        'byReason': [
          {'reason': 'SPOILED', 'quantity': '500', 'value': '10'},
        ],
        'byProduct': [
          {
            'product': product,
            'reason': 'SPOILED',
            'quantity': '500',
            'value': '10',
          },
        ],
      },
      'stock/balances': [
        {'product': product, 'place': place, 'onHand': '4000', 'value': '80'},
      ],
      'stock/movements': {
        'total': 1,
        'rows': [
          {
            'id': 'm1',
            'occurredAt': '2026-12-08T09:00:00.000Z',
            'qtyDelta': '-500',
            'valueDelta': '0',
            'reason': 'WASTE',
            'wasteReason': 'SPOILED',
            'note': null,
            'product': product,
            'storagePlace': place,
            'createdByUser': {'id': 'u2', 'username': 'Aýna'},
          },
        ],
      },
    });

    Future<void> open(String label) async {
      await tester.tap(find.text(label).first);
      await tester.pumpAndSettle();
      expect(find.text('Обновите бокс до 1.1.13'), findsNothing);
      expect(find.text('Не удалось построить отчёт.'), findsNothing);
    }

    await open('Сотрудники');
    expect(find.text('Merdan'), findsOneWidget);
    expect(find.text('Онлайн / не указан'), findsOneWidget);

    await open('Отмены');
    // Отмены — одним списком: заказ назван словом, позиция — «N × блюдо».
    expect(find.text('Заказ № 7'), findsWidgets);
    expect(find.text('1 × Чай'), findsOneWidget);
    // В строке списка и в «Итого» под ним.
    expect(find.text('106.00 m'), findsWidgets);

    await open('Журнал');
    expect(find.text('Принята оплата'), findsOneWidget);
    // A newer box's action the till has no name for is shown as is.
    expect(find.text('order.something_new'), findsOneWidget);
    expect(find.textContaining('сузьте период'), findsOneWidget);

    await open('Доставка');
    expect(find.text('Batyr'), findsOneWidget);
    // Цены доставки — на своей вкладке той же карточки.
    await tester.tap(find.text('По цене доставки'));
    await tester.pumpAndSettle();
    expect(find.text('Бесплатно'), findsOneWidget);

    await open('Склад');
    expect(find.text('Молоко'), findsWidgets);
    expect(find.text('11.4 л'), findsOneWidget);

    // Виды склада — сегментом; что не вошло в ряд, лежит под последней
    // таблеткой сегмента.
    Future<void> view(String label) async {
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
      expect(find.text('Обновите бокс до 1.1.13'), findsNothing);
      expect(find.text('Не удалось построить отчёт.'), findsNothing);
    }

    await view('Остатки');
    expect(find.text('Бар'), findsOneWidget);
    // 4 l on hand against a 5 l minimum.
    expect(find.text('4 л'), findsOneWidget);

    await view('Движения');
    expect(find.text('-0.5 л'), findsOneWidget);

    await view('Списания');
    expect(find.text('Испортилось'), findsWidgets);
  });

  group('ReportPeriod', () {
    test('presets count calendar days back from today', () {
      final now = DateTime(2026, 3, 1, 9);
      expect(ReportPeriod.preset(ReportPreset.yesterday, now: now).query, {
        'from': '2026-02-28',
        'to': '2026-02-28',
      });
      expect(ReportPeriod.preset(ReportPreset.month, now: now).query, {
        'from': '2026-01-31',
        'to': '2026-03-01',
      });
    });

    test('a custom range given backwards is put the right way round', () {
      final p = ReportPeriod.custom(
        DateTime(2026, 12, 5),
        DateTime(2026, 12, 1),
      );
      expect(p.query, {'from': '2026-12-01', 'to': '2026-12-05'});
      expect(p.days, 5);
      expect(p.label, '01.12 — 05.12.2026');
    });

    test('daily hours go into the query; stock gets one stretch', () {
      final p = ReportPeriod.custom(
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 7),
        hours: const ReportHours(22 * 60, 3 * 60),
      );
      expect(p.query, {
        'from': '2026-12-01',
        'to': '2026-12-07',
        'timeFrom': '22:00',
        'timeTo': '03:00',
        'timeMode': 'daily',
      });
      final at = p.instantQuery;
      expect(DateTime.parse(at['from']!).toLocal(), DateTime(2026, 12, 1, 22));
      // Past midnight: the last night ends on the 8th at 03:00.
      expect(
        DateTime.parse(at['to']!).toLocal(),
        DateTime(2026, 12, 8, 2, 59, 59, 999),
      );
      expect(p.label, '01.12 — 07.12.2026');
    });

    test(
      'a stretch carries its times; 00:00 at the end is the end of the day',
      () {
        final p = ReportPeriod.custom(
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 2),
          hours: const ReportHours(10 * 60, 0, ReportTimeMode.span),
        );
        expect(p.query['timeMode'], 'span');
        expect(p.label, '01.12 10:00 — 02.12.2026 24:00');
        expect(
          DateTime.parse(p.instantQuery['to']!).toLocal(),
          DateTime(2026, 12, 2, 23, 59, 59, 999),
        );
        final oneDay = ReportPeriod.custom(
          DateTime(2026, 12, 1),
          DateTime(2026, 12, 1),
          hours: const ReportHours(22 * 60, 3 * 60, ReportTimeMode.span),
        );
        expect(oneDay.hoursBackwards, isTrue);
        expect(
          oneDay.withHours(const ReportHours(22 * 60, 3 * 60)).hoursBackwards,
          isFalse,
        );
      },
    );

    test('midnight to midnight is no hours at all', () {
      final p = ReportPeriod.preset(
        ReportPreset.today,
        now: _now,
        hours: const ReportHours(0, 0),
      );
      expect(p.hours, isNull);
      expect(p.query, {'from': '2026-12-08', 'to': '2026-12-08'});
    });
  });

  group('«Касса за день / смену»', () {
    Map<String, dynamic> figures({String unexplained = '-40.00'}) => {
      'openingCash': '200.00',
      'payments': {'cash': '800.00', 'card': '400.00', 'other': '0.00'},
      'refunds': {'cash': '0.00', 'card': '0.00', 'other': '0.00'},
      'debtsRepaid': {'cash': '0.00', 'card': '0.00'},
      'system': {
        'cash': '800.00',
        'card': '400.00',
        'other': '0.00',
        'total': '1200.00',
      },
      'till': {
        'cashIn': '0.00',
        'expenses': '0.00',
        'advances': '0.00',
        'cashOut': '0.00',
      },
      'expected': {'cash': '1000.00', 'card': '400.00'},
      'counted': {'cash': '900.00', 'card': null},
      'difference': {'cash': '-100.00', 'card': null, 'total': '-100.00'},
      'explained': {'cash': '-60.00', 'card': '0.00', 'total': '-60.00'},
      'unexplained': {
        'cash': unexplained,
        'card': '0.00',
        'total': unexplained,
      },
      'realMoney': '1160.00',
    };

    Map<String, dynamic> report() => {
      'period': {'from': '2026-12-08', 'to': '2026-12-08', 'dayStart': null},
      'rule': 'Unexplained difference counts as real money.',
      'shifts': [
        {
          'id': 's1',
          'day': '2026-12-08',
          'status': 'CLOSED',
          'openedAt': DateTime(2026, 12, 8, 10, 2).toUtc().toIso8601String(),
          'closedAt': DateTime(2026, 12, 9, 1, 40).toUtc().toIso8601String(),
          'openedBy': {'id': 'u', 'name': 'Аман'},
          'closedBy': {'id': 'u', 'name': 'Аман'},
          'reconciled': true,
          'sales': {
            'bills': 51,
            'dishes': '8799.00',
            'tableTime': '0.00',
            'serviceCharges': '120.00',
            'discounts': '63.50',
            'delivery': '0.00',
            'booking': '0.00',
            'tax': '0.00',
            'revenue': '8855.50',
            'onCredit': '0.00',
            'cancelledCount': 1,
            'cancelledTotal': '345.00',
            'cancelledItemsCount': 4,
            'voidedItemsCount': 3,
            'voidedItemsTotal': '155.00',
          },
          ...figures(),
          'explanations': [
            {
              'id': 'e1',
              'kind': 'UNRECORDED_EXPENSE',
              'amount': '-60.00',
              'comment': 'хлеб',
              'reversalOf': null,
              'reversed': false,
              'createdByName': 'Админ',
            },
          ],
        },
      ],
      'days': [
        {'day': '2026-12-08', 'shifts': 1, ...figures()},
      ],
      'totals': {'shifts': 1, ...figures()},
    };

    testWidgets('shows a shift through midnight with its real money', (
      tester,
    ) async {
      final box = await pump(tester, {
        'sales': sales(),
        'shift-cash': report(),
      });
      await tester.tap(find.text('Касса и смены'));
      await tester.pumpAndSettle();

      expect(box.asked.last.$1, 'shift-cash');
      expect(box.asked.last.$2, {'from': '2026-12-08', 'to': '2026-12-08'});
      expect(
        find.text('Смена 08.12 10:02 – 09.12 01:40, кассир Аман'),
        findsOneWidget,
      );
      expect(find.text('Недостача / излишек по кассе'), findsWidgets);
      expect(
        tester
            .widget<Text>(
              find.descendant(
                of: find.byKey(const ValueKey('shift-unexplained')),
                matching: find.text('−40.00 m'),
              ),
            )
            .data,
        '−40.00 m',
      );
      expect(find.text('1160.00 m'), findsWidgets);
      expect(find.text('не вводили'), findsOneWidget);
      expect(find.textContaining('хлеб'), findsOneWidget);
    });

    /// Rasul, 21 Dec 2026: the money of a shift is counted here, and the
    /// next question is what was sold in it.
    testWidgets('«Отчёты за смену» carries the reports to that shift', (
      tester,
    ) async {
      final box = await pump(tester, {
        'sales': sales(),
        'shifts': {'shifts': shiftList()},
        'shift-cash': report(),
      });
      await tester.tap(find.text('Касса и смены'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отчёты за смену').first);
      await tester.pumpAndSettle();
      // «Продажи» of that shift, asked by its id.
      expect(box.asked.last.$1, 'sales');
      expect(box.asked.last.$2, {'shiftIds': 's1'});
    });

    /// Старая смена, открытая отсюда, попадает в список смен — но самой
    /// новой от этого не становится. Пример: открыли смену 03.12 — и
    /// «Сегодня» показывало смены 03.12.
    testWidgets('старая смена из «Отчётов за смену» не сбивает «Сегодня», '
        '«Вчера» и «Прошлую»', (tester) async {
      final old = report();
      final shift = (old['shifts'] as List).single as Map<String, dynamic>;
      shift['id'] = 's-old';
      shift['openedAt'] = DateTime(
        2026,
        12,
        3,
        10,
        2,
      ).toUtc().toIso8601String();
      shift['closedAt'] = DateTime(
        2026,
        12,
        3,
        23,
        40,
      ).toUtc().toIso8601String();
      final box = await pump(tester, {
        'sales': sales(),
        'shifts': {'shifts': shiftList()},
        'shift-cash': old,
      });
      await tester.tap(find.text('Касса и смены'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отчёты за смену').first);
      await tester.pumpAndSettle();
      expect(box.asked.last.$2, {'shiftIds': 's-old'});

      Future<void> pick(String label) async {
        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey('report-period')),
            matching: find.text(label),
          ),
        );
        await tester.pumpAndSettle();
      }

      // «Сегодня» — смены дня, когда открылась самая новая (08.12).
      await pick('Сегодня');
      expect(box.asked.last.$2, {'shiftIds': 's-day,s-evening'});
      // «Вчера» — день перед ним (07.12), а не 02.12.
      await pick('Вчера');
      expect(box.asked.last.$2, {'shiftIds': 's-night'});
      // «Прошлая» — последняя закрытая, а не открытая отсюда старая.
      await pick('Прошлая');
      expect(box.asked.last.$2, {'shiftIds': 's-day'});
      await pick('Текущая смена');
      expect(box.asked.last.$2, {'shiftIds': 's-evening'});

      // В списке «Выбрать смены» старая стоит по времени — последней.
      await tester.tap(find.text('Выбрать…'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Выбрать смены'));
      await tester.pumpAndSettle();
      String two(int n) => '$n'.padLeft(2, '0');
      Finder row(String iso) {
        final at = DateTime.parse(iso).toLocal();
        // Последнее совпадение — строка списка; первое может быть подписью
        // периода под рядом кнопок.
        return find
            .textContaining(
              '${two(at.day)}.${two(at.month)} '
              '${two(at.hour)}:${two(at.minute)}',
            )
            .last;
      }

      final oldRow = find.textContaining('03.12 10:02');
      expect(oldRow, findsOneWidget);
      expect(
        tester.getTopLeft(oldRow).dy,
        greaterThan(tester.getTopLeft(row('2026-12-07T16:00:00.000Z')).dy),
      );
      expect(
        tester.getTopLeft(row('2026-12-08T16:00:00.000Z')).dy,
        lessThan(tester.getTopLeft(row('2026-12-08T04:00:00.000Z')).dy),
      );
    });

    /// Расул, 21 дек 2026: «чтобы на экране отчётов кассы за день или смену
    /// вся информация тоже была» — та же, что печатается при закрытии.
    testWidgets('показывает продажи смены, как на ленте', (tester) async {
      await pump(tester, {'sales': sales(), 'shift-cash': report()});
      await tester.tap(find.text('Касса и смены'));
      await tester.pumpAndSettle();

      // Продажи смены — на своей вкладке правой панели.
      await tester.tap(find.byKey(const ValueKey('cash-tab-sales')));
      await tester.pumpAndSettle();
      expect(find.text('Чеков'), findsOneWidget);
      expect(find.text('51'), findsWidgets);
      // Средний чек считается здесь: 8855.50 на 51 счёт.
      expect(find.text('173.64 m'), findsOneWidget);
      expect(find.text('8799.00 m'), findsOneWidget);
      expect(find.text('Обслуживание'), findsOneWidget);
      expect(find.text('Выручка'), findsWidgets);
      expect(find.text('8855.50 m'), findsOneWidget);
      // Скидку видно тем, чем она и является: вычетом.
      expect(find.text('−63.50 m'), findsOneWidget);
    });

    testWidgets('отмены и снятые блюда — порциями и деньгами', (tester) async {
      await pump(tester, {'sales': sales(), 'shift-cash': report()});
      await tester.tap(find.text('Касса и смены'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cash-tab-sales')));
      await tester.pumpAndSettle();

      expect(find.text('1 · 345.00 m · 4 порции'), findsOneWidget);
      expect(find.text('3 порции · 155.00 m'), findsOneWidget);
    });

    /// Строки, которых в этом кафе не бывает, молчат: «Время столов 0.00» в
    /// обычном кафе — повод гадать, что это и почему ноль.
    testWidgets('чего не продавали, того и нет в списке', (tester) async {
      await pump(tester, {'sales': sales(), 'shift-cash': report()});
      await tester.tap(find.text('Касса и смены'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cash-tab-sales')));
      await tester.pumpAndSettle();

      expect(find.text('Время столов'), findsNothing);
      expect(find.text('Бронь'), findsNothing);
      expect(find.text('Налог'), findsNothing);
      // А отмены показываются всегда, даже нулевые: ноль здесь — ответ.
      expect(find.text('Отменено заказов'), findsOneWidget);
    });

    /// Старый бокс продаж не отдаёт — экран остаётся таким, каким был.
    testWidgets('старый бокс: блока продаж просто нет', (tester) async {
      final r = report();
      for (final s in r['shifts'] as List) {
        (s as Map).remove('sales');
      }
      await pump(tester, {'sales': sales(), 'shift-cash': r});
      await tester.tap(find.text('Касса и смены'));
      await tester.pumpAndSettle();

      // Вкладки «Продажи» у смены нет — открыть нечего.
      expect(find.byKey(const ValueKey('cash-tab-money')), findsOneWidget);
      expect(find.byKey(const ValueKey('cash-tab-sales')), findsNothing);
      expect(find.text('Чеков'), findsNothing);
      // А деньги на месте.
      expect(find.text('1160.00 m'), findsWidgets);
    });

    testWidgets('an older box: says which box has the report', (tester) async {
      await pump(tester, {'sales': sales()});
      await tester.tap(find.text('Касса и смены'));
      await tester.pumpAndSettle();
      expect(
        find.text('Этот отчёт есть на боксе 1.1.20 и новее.'),
        findsOneWidget,
      );
    });
  });

  group('«По сменам»', () {
    /// Rasul, 21 Dec 2026: a restaurant counts in shifts, so the reports open
    /// on one — the shift that is running, whose figures are «so far».
    testWidgets('opens on the running shift and asks the box for it', (
      tester,
    ) async {
      final box = await pump(tester, {
        'sales': sales(),
        'shifts': {'shifts': shiftList()},
      });
      expect(box.shiftsAsked, hasLength(1));
      expect(box.asked.last.$1, 'sales');
      // Shifts, not dates: the box cuts the bills by the shift they were
      // rung up in.
      expect(box.asked.last.$2, {'shiftIds': 's-evening'});
      // Ряд периода один: смены стоят в нём первыми.
      expect(find.text('Текущая смена'), findsOneWidget);
      expect(find.textContaining('смена ещё идёт'), findsOneWidget);
    });

    testWidgets('a cafe without shifts stays on days, without the switch', (
      tester,
    ) async {
      final box = await pump(tester, {
        'sales': sales(),
        'shifts': {'shifts': <Map<String, dynamic>>[]},
      });
      expect(find.text('Текущая смена'), findsNothing);
      expect(box.asked.last.$2, {'from': '2026-12-08', 'to': '2026-12-08'});
    });

    testWidgets('an older box has no shifts route: the switch is not offered', (
      tester,
    ) async {
      final box = await pump(tester, {'sales': sales()});
      expect(find.text('Текущая смена'), findsNothing);
      expect(box.asked.last.$2, {'from': '2026-12-08', 'to': '2026-12-08'});
    });

    testWidgets('«Прошлая» takes the last shift that closed', (tester) async {
      final box = await pump(tester, {
        'sales': sales(),
        'shifts': {'shifts': shiftList()},
      });
      await tester.tap(find.text('Прошлая'));
      await tester.pumpAndSettle();
      expect(box.asked.last.$2, {'shiftIds': 's-day'});
      expect(find.textContaining('смена ещё идёт'), findsNothing);
      // Whose shift it was, beside the hours.
      expect(find.textContaining('Айгуль'), findsWidgets);
    });

    /// Two shifts of one day added together are that day — which is the whole
    /// reason the mode has to take more than one shift at a time.
    testWidgets('«Смены за день» takes every shift of the day the newest '
        'opened on', (tester) async {
      final box = await pump(tester, {
        'sales': sales(),
        'shifts': {'shifts': shiftList()},
      });
      // В кафе со сменами «Сегодня» — смены этого дня, как было в режиме
      // «По сменам»; календарный день лежит под «Выбрать…».
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('report-period')),
          matching: find.text('Сегодня'),
        ),
      );
      await tester.pumpAndSettle();
      expect(box.asked.last.$2, {'shiftIds': 's-day,s-evening'});
      expect(find.textContaining('Смен: 2'), findsOneWidget);
    });

    testWidgets('«Выбрать…» opens the panel and ticks more than one shift', (
      tester,
    ) async {
      final box = await pump(tester, {
        'sales': sales(),
        'shifts': {'shifts': shiftList()},
      });
      await tester.tap(find.text('Выбрать…'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Выбрать смены'));
      await tester.pumpAndSettle();
      expect(find.text('Какие смены показать'), findsOneWidget);
      // The shift that came out 45 short says so in the list, which is what
      // a manager picking one is looking at.
      expect(find.text('-45.00 m'), findsOneWidget);
      expect(find.text('сошлось'), findsOneWidget);
      // Время смены экран пишет в поясе кассы, а сборка идёт по UTC: ждём то
      // же время в поясе машины, а не ашхабадские 21:00.
      final night = DateTime.parse('2026-12-07T16:00:00.000Z').toLocal();
      String two(int n) => '$n'.padLeft(2, '0');
      await tester.tap(
        find.textContaining(
          '${two(night.day)}.${two(night.month)} '
          '${two(night.hour)}:${two(night.minute)}',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Применить'));
      await tester.pumpAndSettle();
      // The running shift was already ticked, and the night one joins it.
      expect(box.asked.last.$2, {'shiftIds': 's-night,s-evening'});
    });

    testWidgets('«Сегодня, календарный день» switches the reports back to '
        'dates', (tester) async {
      final box = await pump(tester, {
        'sales': sales(),
        'shifts': {'shifts': shiftList()},
      });
      await tester.tap(find.text('Выбрать…'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сегодня, календарный день'));
      await tester.pumpAndSettle();
      expect(box.asked.last.$2, {'from': '2026-12-08', 'to': '2026-12-08'});
      // The day presets are back, and the hours button with them.
      expect(find.text('Вчера'), findsOneWidget);
      expect(find.byKey(const ValueKey('report-hours')), findsOneWidget);
    });

    /// Hours cut days into evenings; a shift is a stretch of its own, and
    /// cutting one by the clock asks a question nobody has.
    testWidgets('no «Часы» button while the reports go by shifts', (
      tester,
    ) async {
      await pump(tester, {
        'sales': sales(),
        'shifts': {'shifts': shiftList()},
      });
      expect(find.byKey(const ValueKey('report-hours')), findsNothing);
    });

    /// Stock goes by dates whatever the mode (Rasul, 21 Dec 2026): a sheet of
    /// what is in the store is a reading taken at a moment.
    testWidgets('the stock reports stay on dates', (tester) async {
      final box = await pump(tester, {
        'sales': sales(),
        'shifts': {'shifts': shiftList()},
        'stock/turnover': {'items': <Map<String, dynamic>>[]},
        'stock/waste': {'items': <Map<String, dynamic>>[]},
      });
      await tester.tap(find.text('Склад'));
      await tester.pumpAndSettle();
      expect(find.text('Текущая смена'), findsNothing);
      expect(box.asked.last.$2.keys, containsAll(['from', 'to']));
      expect(box.asked.last.$2.containsKey('shiftIds'), isFalse);
    });
  });

  /// Расул, 21 дек 2026: в отчётах склада нужны приход и инвентаризация.
  group('склад: приход и инвентаризация', () {
    final stock = () => FakeStock(
      invoiceList: [
        SupplyInvoiceSummary(
          id: 'i1',
          receivedAt: DateTime(2026, 12, 8, 9, 20),
          total: 1250,
          lines: 7,
          number: 'НК-41',
          supplier: 'Süýt öýi',
          placeNameEn: 'Store',
          placeNameRu: 'Склад',
          receivedBy: 'Аман',
        ),
        SupplyInvoiceSummary(
          id: 'i2',
          receivedAt: DateTime(2026, 12, 8, 14, 5),
          total: 300,
          lines: 2,
          supplier: 'Süýt öýi',
          receivedBy: 'Аман',
        ),
      ],
      countList: [
        StockCountSummary(
          id: 'c1',
          status: 'POSTED',
          countedAt: DateTime(2026, 12, 8, 23, 40),
          typedLines: 41,
          differences: 3,
          placeNameEn: 'Store',
          placeNameRu: 'Склад',
          countedBy: 'Мерджен',
        ),
        StockCountSummary(
          id: 'c2',
          status: 'POSTED',
          countedAt: DateTime(2026, 12, 7, 23, 10),
          typedLines: 12,
          differences: 0,
          countedBy: 'Мерджен',
        ),
      ],
    );

    testWidgets('приход: накладные, поставщики и итог', (tester) async {
      final api = stock();
      await pump(tester, {
        'sales': sales(),
        'stock/turnover': {'items': []},
        'stock/waste': {},
      }, stockApi: api);
      await tester.tap(find.text('Склад'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Приход'));
      await tester.pumpAndSettle();

      expect(find.text('НК-41'), findsOneWidget);
      // Принято всего, и то же самое по единственному поставщику.
      expect(find.text('1550.00 m'), findsWidgets);
      expect(find.text('Süýt öýi'), findsWidgets);
      expect(find.text('Аман'), findsWidgets);
      // Период спрошен днями того же отчёта, мгновениями.
      final asked = api.asked.firstWhere((a) => a.$1 == 'invoices');
      expect(asked.$2, DateTime(2026, 12, 8));
      expect(asked.$3!.day, 8);
      expect(asked.$3!.hour, 23);
    });

    testWidgets('инвентаризация: пересчёты и что разошлось', (tester) async {
      await pump(tester, {
        'sales': sales(),
        'stock/turnover': {'items': []},
        'stock/waste': {},
      }, stockApi: stock());
      await tester.tap(find.text('Склад'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Инвентаризация'));
      await tester.pumpAndSettle();

      expect(find.text('Мерджен'), findsWidgets);
      // 41 + 12 строк пересчитано, разошлось три.
      expect(find.text('53'), findsWidgets);
      expect(find.text('3'), findsWidgets);
      // Пересчёт, где всё сошлось, говорит это словами, а не нулём.
      expect(find.text('всё сошлось'), findsOneWidget);
    });

    /// Коробка отказывает целиком, если попросить больше 200, и отчёт тогда
    /// не строится вовсе — так и было, пока приход просил 500 (Расул,
    /// 21 дек 2026, скриншот «take must not be greater than 200»).
    testWidgets('не просит у коробки больше, чем она отдаёт', (tester) async {
      final api = FakeStock(
        invoiceList: [
          for (var i = 0; i < 450; i++)
            SupplyInvoiceSummary(
              id: 'i\$i',
              receivedAt: DateTime(2026, 12, 8, 9),
              total: 10,
              lines: 1,
              supplier: 'Süýt öýi',
            ),
        ],
      );
      await pump(tester, {
        'sales': sales(),
        'stock/turnover': {'items': []},
        'stock/waste': {},
      }, stockApi: api);
      await tester.tap(find.text('Склад'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Приход'));
      await tester.pumpAndSettle();

      expect(api.takes.every((t) => t != null && t <= 200), isTrue);
      // Три страницы: 200, 200 и неполные 50 — на неполной остановились.
      expect(api.skips, [0, 200, 400]);
      // Все 450 накладных по 10 — сложились целиком, без обрезки.
      expect(find.text('4500.00 m'), findsWidgets);
    });

    testWidgets('пусто: говорит, что за период ничего не было', (tester) async {
      await pump(tester, {
        'sales': sales(),
        'stock/turnover': {'items': []},
        'stock/waste': {},
      }, stockApi: FakeStock());
      await tester.tap(find.text('Склад'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Приход'));
      await tester.pumpAndSettle();
      expect(find.text('Приходов за этот период не было'), findsOneWidget);
    });
  });

  /// Расул, 21 дек 2026: «везде, где можно выбирать период времени, сделай
  /// возможным выбирать 1 день». Календарь это умеет — нажать на день и
  /// нажать ещё раз, — но молчит, и человек упирается в неактивное
  /// «Сохранить». Подсказка стоит в шапке, где её видно, пока выбирают.
  group('свой период', () {
    testWidgets('календарь говорит, как выбрать один день', (tester) async {
      await pump(tester, {'sales': sales()});
      final button = find.text('Свой период');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
        find.text('Период · один день — нажмите на него дважды'),
        findsOneWidget,
      );
    });

    testWidgets('один день, выбранный дважды, и есть период', (tester) async {
      final box = await pump(tester, {'sales': sales()});
      final button = find.text('Свой период');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      // Третье число — дважды: сначала начало, потом конец.
      await tester.tap(find.text('3').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('3').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(box.asked.last.$2, {'from': '2026-12-03', 'to': '2026-12-03'});
    });
  });
}

import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/report_json.dart';
import 'package:tap_console/models/summary_report.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/report_provider.dart';
import 'package:tap_console/screens/summary_tab_screen.dart';
import 'package:tap_console/services/reports_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:provider/provider.dart';

/// A server that answers with one prepared summary and remembers what it was
/// asked for.
class _StubReports extends ReportsApiService {
  _StubReports(this.report, {this.dashboard});

  final Map<String, dynamic> report;

  /// The box's `/reports/dashboard`; null is an older box that has none.
  final Map<String, dynamic>? dashboard;
  final asked = <String>[];
  final askedDashboard = <String>[];

  @override
  Future<SummaryReport> fetchSummary(String period) async {
    asked.add(period);
    return SummaryReport.fromJson(report);
  }

  @override
  Future<ReportJson?> fetchDashboard(String range) async {
    askedDashboard.add(range);
    return dashboard == null ? null : ReportJson(dashboard!);
  }
}

Future<_StubReports> pump(
  WidgetTester tester,
  Map<String, dynamic> report, {
  Map<String, dynamic>? dashboard,
}) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final api = _StubReports(report, dashboard: dashboard);
  LanguageProvider.instance.setLanguage('ru');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ReportProvider>(
          create: (_) => ReportProvider(api: api),
        ),
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
      ],
      child: const MaterialApp(
        locale: Locale('ru'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SummaryTabScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

Map<String, dynamic> full() => {
  'period': 'today',
  'money': {
    'turnover': '1240.00',
    'orders': 42,
    'averageCheck': '29.52',
    'serviceCharge': '112.00',
    'discounts': '0.00',
    'writeOff': '0.00',
    'cancelledOrders': 0,
  },
  'byHour': [
    {'hour': 12, 'orders': 3, 'turnover': '90.00'},
    {'hour': 13, 'orders': 8, 'turnover': '410.00'},
  ],
  'byWeekday': [
    {'weekday': 2, 'orders': 5, 'turnover': '300.00'},
    {'weekday': 6, 'orders': 11, 'turnover': '940.00'},
  ],
  'topDishes': [
    {
      'nameSnapshot': 'Latte',
      'nameRuSnapshot': 'Латте',
      'quantity': 64,
      'turnover': '1792.00',
    },
  ],
  'kitchen': {
    'cooked': 40,
    'averageMinutes': 12,
    'refusalsByReason': [
      {'reason': 'OUT_OF_STOCK', 'count': 2},
    ],
  },
};

/// Таблетка ряда: если не вошла по ширине (тестовый шрифт шире настоящего),
/// лежит в списке под последней таблеткой ряда.
Future<void> tapPill(WidgetTester tester, String group, String label) async {
  final row = find.byKey(ValueKey(group));
  final pill = find.descendant(of: row, matching: find.text(label));
  if (pill.hitTestable().evaluate().isEmpty) {
    await tester.tap(
      find.descendant(of: row, matching: find.byType(GlassPill)).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
  } else {
    await tester.tap(pill.hitTestable().first);
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens on today and asks for it', (tester) async {
    final api = await pump(tester, full());

    expect(api.asked, ['today']);
    // Цифра наверху — одна. Вторым «Выручка» был ключ к линии на графике, а
    // линии больше нет: деньги стали отдельной полосой со своей подписью,
    // и подпись несёт валюту, потому что это уже не ключ, а ось.
    expect(find.text('Выручка'), findsOneWidget);
    // График выручки по часам — под «Ещё» той же карточки: на макете его
    // нет, данные остались.
    expect(find.text('Выручка, m'), findsNothing);
    await tapPill(tester, 'summary-load-tabs', 'Выручка по часам');
    expect(find.text('Выручка, m'), findsOneWidget);
  });

  testWidgets('shows the takings, the count and the average bill', (
    tester,
  ) async {
    await pump(tester, full());

    // Money carries its currency; the console does not group thousands.
    expect(find.textContaining('1240.00'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.textContaining('29.52'), findsOneWidget);
  });

  testWidgets('names the top dishes in the console\'s language', (
    tester,
  ) async {
    await pump(tester, full());

    expect(find.text('Латте'), findsOneWidget);
    expect(find.text('Latte'), findsNothing);
  });

  testWidgets('a switch of period asks the server again', (tester) async {
    final api = await pump(tester, full());

    await tapPill(tester, 'summary-period', 'Неделя');
    await tester.pumpAndSettle();

    expect(api.asked, ['today', 'week']);
  });

  testWidgets('says plainly when nothing has been settled', (tester) async {
    await pump(tester, {
      'money': {'turnover': '0.00', 'orders': 0, 'averageCheck': null},
      'byHour': <Map<String, dynamic>>[],
      'topDishes': <Map<String, dynamic>>[],
      'kitchen': {'cooked': 0, 'averageMinutes': null},
    });

    // A dash where the average would be — not a zero, which would read as
    // food given away.
    expect(find.text('—'), findsWidgets);
    expect(find.textContaining('ещё ничего не закрыто'), findsWidgets);
  });

  testWidgets('opens the load chart on hours', (tester) async {
    await pump(tester, full());

    // The hours the server sent, and the quiet one between them drawn in.
    expect(find.text('12'), findsOneWidget);
    expect(find.text('13'), findsOneWidget);
    expect(find.text('Пн'), findsNothing);
    // Both series are named, or the line over the bars is just decoration.
    expect(find.text('Заказов'), findsNWidgets(2));
  });

  testWidgets('the same window can be read by day of the week', (tester) async {
    final api = await pump(tester, full());

    await tapPill(tester, 'summary-load-tabs', 'По дням недели');

    // All seven days, whatever the window holds — a dead Monday is an answer.
    expect(find.text('Пн'), findsOneWidget);
    expect(find.text('Вс'), findsOneWidget);
    expect(find.text('11'), findsOneWidget);
    // Reading it differently is not a different question for the server.
    expect(api.asked, ['today']);
  });

  testWidgets('says which day today\'s figures are about', (tester) async {
    await pump(tester, {
      ...full(),
      'from': '2026-09-09T00:00:00.000Z',
      'to': '2026-09-09T13:00:00.000Z',
    });

    expect(find.text('09.09.2026'), findsOneWidget);
  });

  testWidgets('a longer window says which days it covers', (tester) async {
    // Without the dates, a month whose only takings are today reads exactly
    // like today — the same figures under a different tab.
    await pump(tester, {
      ...full(),
      'period': 'month',
      'from': '2026-08-11T00:00:00.000Z',
      'to': '2026-09-09T13:00:00.000Z',
    });

    expect(find.text('11.08 — 09.09.2026'), findsOneWidget);
  });

  testWidgets('explains an empty cooking time instead of showing zero', (
    tester,
  ) async {
    await pump(tester, {
      'money': {'turnover': '100.00', 'orders': 4, 'averageCheck': '25.00'},
      'kitchen': {'cooked': 0, 'averageMinutes': null},
    });

    expect(find.textContaining('кухня с экрана не отвечала'), findsOneWidget);
  });

  testWidgets('shows «Получено денег» from the box\'s Сводка, with debts', (
    tester,
  ) async {
    final api = await pump(
      tester,
      full(),
      dashboard: {
        'kpis': {
          'revenue': {'value': 1310.5, 'prev': 900, 'debts': 54},
        },
      },
    );

    expect(api.askedDashboard, ['today']);
    expect(find.text('Получено денег'), findsOneWidget);
    expect(find.text('1310.50 m'), findsOneWidget);
    expect(find.text('в т.ч. погашенные долги: 54.00 m'), findsOneWidget);
  });

  testWidgets('an older box: no «Получено денег», the rest as before', (
    tester,
  ) async {
    await pump(tester, full());

    expect(find.text('Получено денег'), findsNothing);
    expect(find.textContaining('1240.00'), findsOneWidget);
  });

  testWidgets('the week asks the box\'s Сводка for the last 7 days', (
    tester,
  ) async {
    final api = await pump(tester, full());

    await tapPill(tester, 'summary-period', 'Неделя');
    await tester.pumpAndSettle();
    await tapPill(tester, 'summary-period', 'Всё время');
    await tester.pumpAndSettle();

    // «Всё время» has no window on the cabinet's Сводка, so it is not asked.
    expect(api.askedDashboard, ['today', '7d']);
  });
}

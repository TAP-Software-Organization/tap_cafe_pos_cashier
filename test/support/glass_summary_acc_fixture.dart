import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/models/dashboard_tab.dart';
import 'package:tap_console/models/report_json.dart';
import 'package:tap_console/models/summary_report.dart';
import 'package:tap_console/providers/report_provider.dart';
import 'package:tap_console/screens/accounting/accounting_tab_screen.dart';
import 'package:tap_console/screens/summary_tab_screen.dart';
import 'package:tap_console/services/reports_api_service.dart';

import 'accounting_fake_box.dart';
import 'glass_shell.dart';

/// Подставной бокс «Сводки» с цифрами макета `GlassSummary.png`.
class GlassSummaryBox extends ReportsApiService {
  @override
  Future<SummaryReport> fetchSummary(String period) async =>
      SummaryReport.fromJson({
        'period': period,
        'from': '2026-12-25T00:00:00.000',
        'to': '2026-12-25T19:42:00.000',
        'money': {
          'turnover': '12480.00',
          'orders': 86,
          'averageCheck': '145.12',
          'serviceCharge': '1020.00',
          'discounts': '320.00',
          'writeOff': '45.00',
          'cancelledOrders': 2,
        },
        'byHour': [
          for (final (h, n, t) in const [
            (9, 2, 290),
            (10, 3, 440),
            (11, 5, 730),
            (12, 9, 1310),
            (13, 14, 2040),
            (14, 12, 1750),
            (15, 6, 870),
            (16, 4, 580),
            (17, 7, 1020),
            (18, 11, 1600),
            (19, 13, 1850),
          ])
            {'hour': h, 'orders': n, 'turnover': '$t.00'},
        ],
        'byWeekday': [
          for (var w = 1; w <= 7; w++)
            {
              'weekday': w,
              'orders': 60 + w * 4,
              'turnover': '${8000 + w * 700}.00',
            },
        ],
        'topDishes': [
          for (final (name, q, t) in const [
            ('Чай зелёный, чайник', 42, 1050),
            ('Шашлык из баранины', 38, 3610),
            ('Лаваш', 36, 180),
            ('Люля-кебаб', 31, 1860),
            ('Плов по-туркменски', 24, 1680),
          ])
            {
              'nameSnapshot': name,
              'nameRuSnapshot': name,
              'quantity': q,
              'turnover': '$t.00',
            },
        ],
        'kitchen': {
          'cooked': 212,
          'averageMinutes': 14,
          'refusalsByReason': [
            {'reason': 'OUT_OF_STOCK', 'count': 2},
            {'reason': 'TOO_SLOW', 'count': 1},
          ],
        },
      });

  @override
  Future<ReportJson?> fetchDashboard(String range) async => ReportJson({
    'kpis': {
      'revenue': {'value': 11930, 'debts': 150},
    },
  });
}

/// «Сводка» в оболочке кассы.
Future<void> pumpGlassSummary(WidgetTester tester, {required Size size}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    shellApp(
      home: ChangeNotifierProvider<ReportProvider>(
        create: (_) => ReportProvider(api: GlassSummaryBox()),
        child: GlassShellDemo(
          key: UniqueKey(),
          selected: DashboardTab.summary,
          body: const SummaryTabScreen(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// «Бухгалтерия» в оболочке кассы, на том же подставном боксе, что и её
/// тесты поведения.
Future<AccFakeBox> pumpGlassAccounting(
  WidgetTester tester, {
  required Size size,
  AccSection section = AccSection.expenses,
  bool canManage = true,
  AccFakeBox? box,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final api = box ?? AccFakeBox();
  await tester.pumpWidget(
    shellApp(
      home: GlassShellDemo(
        key: UniqueKey(),
        selected: DashboardTab.accounting,
        body: AccountingTabScreen(
          api: api,
          canManage: canManage,
          now: accNow,
          initialSection: section,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

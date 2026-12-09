import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/report_json.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/accounting/accounting_tab_screen.dart';
import 'package:tap_console/services/accounting_api_service.dart';
import 'package:tap_console/utils/api_error_message.dart';

/// A box 1.1.26 that answers «Бухгалтерия» from prepared JSON (the shapes the
/// box sends) and remembers every call. [tooOld] — a box before 1.1.26: every
/// route is 404 «Cannot GET».
class AccFakeBox extends AccountingApiService {
  AccFakeBox({this.tooOld = false});

  final bool tooOld;
  final calls =
      <(String, String, Map<String, String>, Map<String, dynamic>?)>[];

  @override
  Future<ReportJson> request(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, dynamic>? body,
  }) async {
    calls.add((method, path, query, body));
    if (tooOld) throw const BoxTooOld('Failed to open accounting');
    if (method != 'GET') return ReportJson({'id': body?['id'] ?? 'x'});
    final answer = switch (path) {
      '/accounting/categories' => {'items': categories},
      '/accounting/expenses' => expenses,
      '/accounting/recurring' => {'items': templates},
      '/accounting/profit' => profit,
      '/accounting/payroll' => payroll,
      '/cash-movements' => cash,
      _ => throw const BoxTooOld('no route'),
    };
    return ReportJson(Map<String, dynamic>.from(answer));
  }

  List<(String, String, Map<String, String>, Map<String, dynamic>?)> writes() =>
      [
        for (final c in calls)
          if (c.$1 != 'GET') c,
      ];
}

const catRent = '0e000000-0000-4000-8000-000000000001';
const catPayroll = '0e000000-0000-4000-8000-000000000002';
const catOther = '0e000000-0000-4000-8000-000000000003';

Map<String, dynamic> cat(
  String id,
  String code,
  String ru,
  String tm, {
  bool accrual = false,
  bool archived = false,
}) => {
  'id': id,
  'code': code,
  'name': ru,
  'nameRu': ru,
  'nameTm': tm,
  'nameEn': null,
  'accrual': accrual,
  'sortOrder': 0,
  'archived': archived,
};

final categories = [
  cat(catRent, 'RENT', 'Аренда', 'Kärende', accrual: true),
  cat(catPayroll, 'PAYROLL', 'Зарплата', 'Aýlyk'),
  cat(catOther, 'OTHER', 'Прочее', 'Beýlekiler'),
];

Map<String, dynamic> expense(
  String id,
  Map<String, dynamic> category,
  double amount,
  String paidOn, {
  String? comment,
  String? templateId,
  String? salaryEntryId,
}) => {
  'id': id,
  'branchId': 'b1',
  'branchName': 'Мадо',
  'category': category,
  'amount': amount,
  'paidOn': paidOn,
  'periodMonth': paidOn.substring(0, 7),
  'comment': comment,
  'templateId': templateId,
  'salaryEntryId': salaryEntryId,
  'createdBy': null,
  'createdByName': null,
  'createdAt': '${paidOn}T09:00:00.000Z',
  'updatedBy': null,
  'updatedByName': null,
  'updatedAt': '${paidOn}T09:00:00.000Z',
  'deletedAt': null,
  'deletedBy': null,
  'deletedByName': null,
};

final expenses = {
  'total': 9580,
  'count': 3,
  'truncated': false,
  'expenses': [
    expense(
      'e1',
      categories[0],
      8000,
      '2026-12-01',
      comment: 'Аренда зала',
      templateId: 't1',
    ),
    expense(
      'e2',
      categories[1],
      1500,
      '2026-12-05',
      comment: 'Аманов',
      salaryEntryId: 's1',
    ),
    expense('e3', categories[2], 80, '2026-12-06', comment: 'Моющее'),
  ],
};

final templates = [
  {
    'id': 't1',
    'branchId': 'b1',
    'branchName': 'Мадо',
    'category': categories[0],
    'amount': 8000,
    'dayOfMonth': 1,
    'startMonth': '2026-10',
    'endMonth': null,
    'comment': 'Аренда зала',
    'stopped': false,
    'createdAt': '2026-10-01T09:00:00.000Z',
  },
];

Map<String, dynamic> line(
  double moneyIn,
  double cogs,
  double expenses, {
  double cashDiff = 0,
}) => {
  'paid': moneyIn,
  'refunds': 0,
  'debtsRepaid': 0,
  'moneyIn': moneyIn,
  'cogs': cogs,
  'grossProfit': moneyIn - cogs,
  'waste': 0,
  'stocktake': 0,
  'expenses': expenses,
  'expensesByCategory': {catRent: 8000, catPayroll: 1500, catOther: 80},
  'salaryAdvances': 500,
  'tillExpenses': 80,
  'tillExpensesByCategory': {catOther: 80},
  'cashDifference': cashDiff,
  'realMoneyIn': moneyIn + cashDiff,
  'profit': moneyIn - cogs - expenses + cashDiff,
};

final profit = {
  'currency': 'TMT',
  'groupBy': 'day',
  'from': '2026-12-01',
  'to': '2026-12-09',
  'timezone': 'Asia/Ashgabat',
  'dayStart': null,
  'branchId': 'b1',
  'branches': [],
  'categories': categories,
  'rows': [
    {'key': '2026-12-08', ...line(14000, 5200, 1580, cashDiff: -20)},
    {'key': '2026-12-09', ...line(11000, 4000, 8000)},
  ],
  'totals': line(25000, 9200, 9580, cashDiff: -20),
  'companyWideExpenses': null,
  'unpricedProducts': 2,
};

final payroll = {
  'currency': 'TMT',
  'month': '2026-12',
  'timezone': 'Asia/Ashgabat',
  'branchId': 'b1',
  'totals': {
    'accrued': 3000,
    'bonuses': 200,
    'deductions': 0,
    'due': 3200,
    'advances': 500,
    'paid': 1000,
    'left': 1700,
    'minutes': 4800,
  },
  'staff': [
    {
      'userId': '0f000000-0000-4000-8000-000000000001',
      'name': 'Аманов Мерет',
      'phone': null,
      'roles': ['WAITER'],
      'onStaff': true,
      'rate': {'id': 'r1', 'kind': 'MONTHLY', 'amount': 3000},
      'rates': [],
      'pieces': [],
      'minutes': 4800,
      'accrued': 3000,
      'bonuses': 200,
      'deductions': 0,
      'due': 3200,
      'advances': 500,
      'paid': 1000,
      'left': 1700,
      'entries': [
        {
          'id': 's1',
          'kind': 'PAYOUT',
          'amount': 1000,
          'month': '2026-12',
          'date': '2026-12-05',
          'comment': null,
          'deletedAt': null,
        },
        {
          'id': 's2',
          'kind': 'BONUS',
          'amount': 200,
          'month': '2026-12',
          'date': '2026-12-06',
          'comment': 'За банкет',
          'deletedAt': null,
        },
      ],
      'advanceRows': [],
    },
  ],
};

final cash = {
  'shift': null,
  'drawer': null,
  'totals': {
    'EXPENSE': {'amount': '80.00', 'count': 1},
    'SALARY_ADVANCE': {'amount': '500.00', 'count': 1},
    'CASH_IN': {'amount': '0.00', 'count': 0},
    'CASH_OUT': {'amount': '0.00', 'count': 0},
  },
  'movements': [
    {
      'id': 'm1',
      'type': 'SALARY_ADVANCE',
      'amount': '500.00',
      'comment': 'Аванс Аманову',
      'reversalOf': null,
      'createdAt': '2026-12-04T10:00:00.000Z',
    },
    {
      'id': 'm2',
      'type': 'EXPENSE',
      'amount': '80.00',
      'comment': 'Моющее',
      'reversalOf': null,
      'createdAt': '2026-12-06T12:30:00.000Z',
    },
  ],
};

final accNow = DateTime(2026, 12, 9, 15, 30);

/// The screen as the till shows it, in Russian.
Future<AccFakeBox> pumpAccounting(
  WidgetTester tester, {
  AccFakeBox? box,
  bool canManage = true,
  AccSection section = AccSection.expenses,
  String lang = 'ru',
  Size size = const Size(1400, 1000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final api = box ?? AccFakeBox();
  LanguageProvider.instance.setLanguage(lang);
  await tester.pumpWidget(
    ChangeNotifierProvider<LanguageProvider>.value(
      value: LanguageProvider.instance,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: Locale(lang == 'tm' ? 'tk' : lang),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AccountingTabScreen(
            api: api,
            canManage: canManage,
            now: accNow,
            initialSection: section,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

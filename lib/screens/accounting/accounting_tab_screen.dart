import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../services/accounting_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../reports/report_kit.dart';
import 'accounting_expenses.dart';
import 'accounting_kit.dart';
import 'accounting_payroll.dart';
import 'accounting_profit.dart';

/// The tabs of «Бухгалтерия», in the cabinet's order.
enum AccSection { expenses, categories, recurring, profit, cash, payroll }

/// «Бухгалтерия» on the till (cashier 1.6.25, box 1.1.26; Rasul 9 Dec 2026:
/// «нужно добавить бухгалтерию тоже в локальный бокс»). The cabinet's six
/// tabs, answered by the box, so the cafe keeps its books with the internet
/// down. Everything is about this branch; company-wide expenses, categories
/// and salary rates are kept in the cabinet.
///
/// Reading needs `accounting.view` (or `.manage`); [canManage] —
/// `accounting.manage` — adds, changes and pays out. The box checks the same.
class AccountingTabScreen extends StatefulWidget {
  const AccountingTabScreen({
    super.key,
    this.api,
    this.canManage = false,
    this.now,
    this.initialSection,
  });

  final AccountingApiService? api;
  final bool canManage;

  /// Today, for tests; the till's clock otherwise.
  final DateTime? now;
  final AccSection? initialSection;

  @override
  State<AccountingTabScreen> createState() => _AccountingTabScreenState();
}

class _AccountingTabScreenState extends State<AccountingTabScreen> {
  late final AccountingApiService _api = widget.api ?? AccountingApiService();
  late AccSection _section = widget.initialSection ?? AccSection.expenses;
  late DateTime _month = _firstOf(widget.now ?? DateTime.now());
  int _refresh = 0;

  static DateTime _firstOf(DateTime d) => DateTime(d.year, d.month);

  String _label(AppLocalizations l10n, AccSection s) => switch (s) {
    AccSection.expenses => l10n.accExpenses,
    AccSection.categories => l10n.accCategories,
    AccSection.recurring => l10n.accRecurring,
    AccSection.profit => l10n.accProfit,
    AccSection.cash => l10n.accCash,
    AccSection.payroll => l10n.accPayroll,
  };

  bool get _usesMonth =>
      _section != AccSection.categories && _section != AccSection.recurring;

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final month = accMonth(_month);
    final key = Object.hash(month, _refresh);
    void changed() => setState(() => _refresh++);
    final now = widget.now ?? DateTime.now();

    final body = switch (_section) {
      AccSection.expenses => ExpensesSection(
        api: _api,
        month: month,
        reloadKey: key,
        canManage: widget.canManage,
        now: now,
        onChanged: changed,
      ),
      AccSection.categories => CategoriesSection(api: _api, reloadKey: key),
      AccSection.recurring => RecurringSection(
        api: _api,
        reloadKey: key,
        canManage: widget.canManage,
        now: now,
        onChanged: changed,
      ),
      AccSection.profit => ProfitSection(
        api: _api,
        month: _month,
        reloadKey: key,
        now: now,
      ),
      AccSection.cash => CashSection(api: _api, month: _month, reloadKey: key),
      AccSection.payroll => PayrollSection(
        api: _api,
        month: month,
        reloadKey: key,
        canManage: widget.canManage,
        now: now,
        onChanged: changed,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s4,
            vertical: AppSpace.s3,
          ),
          decoration: const BoxDecoration(
            color: AppColors.backgroundTertiary,
            border: Border(bottom: BorderSide(color: AppColors.borderDefault)),
          ),
          child: Row(
            children: [
              Flexible(
                child: DsSegment<AccSection>(
                  value: _section,
                  onChanged: (s) => setState(() => _section = s),
                  items: [
                    for (final s in AccSection.values)
                      DsSegmentItem(value: s, label: _label(l10n, s)),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s3),
              if (_usesMonth) ...[
                DsIconButton(
                  key: const ValueKey('acc-month-prev'),
                  icon: Icons.chevron_left,
                  onPressed: () => _shift(-1),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s2),
                  child: Text(
                    accMonthLabel(month),
                    key: const ValueKey('acc-month'),
                    style: AppStyle.labelMd.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                DsIconButton(
                  key: const ValueKey('acc-month-next'),
                  icon: Icons.chevron_right,
                  onPressed: () => _shift(1),
                ),
                const SizedBox(width: AppSpace.s3),
              ],
              DsButton(
                label: l10n.reportRefresh,
                icon: Icons.refresh,
                onPressed: changed,
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.s5),
            child: KeyedSubtree(key: ValueKey(_section), child: body),
          ),
        ),
      ],
    );
  }
}

/// «Статьи»: the company's categories, read-only on the till.
class CategoriesSection extends StatelessWidget {
  const CategoriesSection({
    super.key,
    required this.api,
    required this.reloadKey,
  });

  final AccountingApiService api;
  final Object reloadKey;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return AccLoader(
      load: () => api.categories(archived: true),
      reloadKey: reloadKey,
      builder: (context, data) {
        final rows = data.l('items');
        return RpBody(
          children: [
            AccNote(l10n.accCategoriesNote),
            RpPanel(
              title: l10n.accCategories,
              child: rows.isEmpty
                  ? RpEmpty(l10n.accNoCategories)
                  : RpTable(
                      columns: [
                        RpCol(l10n.accCategory, flex: 4),
                        RpCol('', flex: 3),
                      ],
                      rows: [
                        for (final c in rows)
                          [
                            accName(c),
                            Wrap(
                              spacing: AppSpace.s2,
                              children: [
                                if (c['accrual'] == true)
                                  DsPill(label: l10n.accAccrual),
                                if (c['archived'] == true)
                                  DsPill(
                                    label: l10n.accArchived,
                                    tone: DsTone.warning,
                                  ),
                              ],
                            ),
                          ],
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

/// «Касса»: money taken from the till or put in it in the month — the till's
/// own rows (cash_movements), read-only here; written from the header's
/// «Касса» button in the open shift.
class CashSection extends StatelessWidget {
  const CashSection({
    super.key,
    required this.api,
    required this.month,
    required this.reloadKey,
  });

  final AccountingApiService api;
  final DateTime month;
  final Object reloadKey;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    String type(String? t) => switch (t) {
      'EXPENSE' => l10n.accTypeExpense,
      'SALARY_ADVANCE' => l10n.accTypeAdvance,
      'CASH_IN' => l10n.accTypeCashIn,
      'CASH_OUT' => l10n.accTypeCashOut,
      _ => t ?? '',
    };
    return AccLoader(
      load: () =>
          api.cashMovements(month, DateTime(month.year, month.month + 1)),
      reloadKey: reloadKey,
      builder: (context, data) {
        final rows = data.l('movements');
        final totals = data.o('totals');
        return RpBody(
          children: [
            AccNote(l10n.accCashNote),
            RpKpiGrid(
              children: [
                for (final t in const [
                  'EXPENSE',
                  'SALARY_ADVANCE',
                  'CASH_IN',
                  'CASH_OUT',
                ])
                  RpKpi(
                    label: type(t),
                    value: rpMoney(totals.o(t).n('amount')),
                    hint: '× ${totals.o(t).i('count')}',
                  ),
              ],
            ),
            RpPanel(
              title: l10n.accCash,
              child: RpTable(
                empty: l10n.accNoMovements,
                columns: [
                  RpCol(l10n.accTime),
                  RpCol(l10n.accType),
                  RpCol(l10n.accComment, flex: 4),
                  RpCol(l10n.accAmount, numeric: true),
                ],
                rows: [
                  for (final m in rows)
                    [
                      rpWhen(m.at('createdAt')),
                      RpTwoLine(
                        type(m.s('type')),
                        m.has('reversalOf') ? l10n.accReversal : null,
                      ),
                      m.s('comment') ?? '',
                      RpStrong(
                        rpMoney(m.n('amount')),
                        error: m.n('amount') < 0,
                      ),
                    ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A line of the expense or payroll list that says what the row is.
Widget accBadges(AppLocalizations l10n, ReportJson e) => Wrap(
  spacing: AppSpace.s2,
  runSpacing: 4,
  children: [
    if (e.has('templateId')) DsPill(label: l10n.accFromRecurring),
    if (e.has('salaryEntryId'))
      DsPill(label: l10n.accPayroll, tone: DsTone.info),
    if (e.has('deletedAt'))
      DsPill(label: l10n.accDeletedBadge, tone: DsTone.error),
  ],
);

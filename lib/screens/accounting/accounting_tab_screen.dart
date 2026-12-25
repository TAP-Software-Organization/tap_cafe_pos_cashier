import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../services/accounting_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../reports/report_glass.dart';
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

  /// Красная «Добавить» правой колонки: раздел слушает и открывает форму.
  final _add = AccAddSignal();

  @override
  void dispose() {
    _add.dispose();
    super.dispose();
  }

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
        addSignal: _add,
      ),
      AccSection.categories => CategoriesSection(api: _api, reloadKey: key),
      AccSection.recurring => RecurringSection(
        api: _api,
        reloadKey: key,
        canManage: widget.canManage,
        now: now,
        onChanged: changed,
        addSignal: _add,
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

    final g = GlassLayout.of(context);
    // «Добавить» есть у расходов и у регулярных, и только с правом вести
    // бухгалтерию — как и раньше, когда кнопка стояла внутри раздела.
    final addKey = switch (_section) {
      AccSection.expenses => 'acc-add-expense',
      AccSection.recurring => 'acc-add-recurring',
      _ => null,
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(g.screenPad, 0, g.screenPad, g.screenPad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: GlassTabs<AccSection>(
                        value: _section,
                        onChanged: (s) => setState(() => _section = s),
                        moreLabel: l10n.glassMore,
                        tabs: [
                          for (final s in AccSection.values)
                            GlassTab(value: s, label: _label(l10n, s)),
                        ],
                      ),
                    ),
                    if (_usesMonth) ...[
                      const SizedBox(width: AppSpace.g3),
                      GlassIconButton(
                        key: const ValueKey('acc-month-prev'),
                        icon: Icons.chevron_left,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).previousMonthTooltip,
                        onPressed: () => _shift(-1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.g5,
                        ),
                        child: Text(
                          accMonthLabel(month),
                          key: const ValueKey('acc-month'),
                          style: AppStyle.sum.copyWith(color: AppColors.ink),
                        ),
                      ),
                      GlassIconButton(
                        key: const ValueKey('acc-month-next'),
                        icon: Icons.chevron_right,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).nextMonthTooltip,
                        onPressed: () => _shift(1),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpace.g4),
                Expanded(
                  // Высота под раздел: по ней список тянется до низа экрана.
                  child: LayoutBuilder(
                    builder: (context, box) => RgViewport(
                      height: box.maxHeight,
                      child: SingleChildScrollView(
                        child: KeyedSubtree(
                          key: ValueKey(_section),
                          child: body,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.g4),
          SizedBox(
            width: g.actionTileWideWidth,
            child: GlassActionColumn(
              children: [
                if (widget.canManage && addKey != null)
                  // Раздел не загрузился — добавлять некуда: плитка стоит
                  // выключенной.
                  ValueListenableBuilder<bool>(
                    valueListenable: _add.ready,
                    builder: (context, ready, _) => GlassActionTile.wide(
                      key: ValueKey(addKey),
                      label: l10n.repGlassAdd,
                      icon: Icons.add,
                      tone: GlassTileTone.primary,
                      onPressed: ready ? _add.fire : null,
                    ),
                  ),
                GlassActionTile.wide(
                  label: l10n.reportRefresh,
                  icon: Icons.swap_vert,
                  onPressed: changed,
                ),
              ],
            ),
          ),
        ],
      ),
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

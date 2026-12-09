import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_json.dart';
import '../../services/accounting_api_service.dart';
import '../../widgets/ds/ds.dart';
import '../reports/report_kit.dart';
import 'accounting_kit.dart';

/// «Прибыль» for the month on screen, by day or as one month — the box counts
/// it by the cabinet's formulas (the same code, box 1.1.26):
/// деньги пришли − себестоимость = валовая; − списания − инвентаризация −
/// расходы ± недостача по кассе = прибыль.
class ProfitSection extends StatefulWidget {
  const ProfitSection({
    super.key,
    required this.api,
    required this.month,
    required this.reloadKey,
    required this.now,
  });

  final AccountingApiService api;

  /// The first day of the month on screen.
  final DateTime month;
  final Object reloadKey;
  final DateTime now;

  @override
  State<ProfitSection> createState() => _ProfitSectionState();
}

class _ProfitSectionState extends State<ProfitSection> {
  String _groupBy = 'day';

  Future<ReportJson> _load() {
    final m = accMonth(widget.month);
    if (_groupBy == 'month') return widget.api.profit('month', m, m);
    final last = DateTime(widget.month.year, widget.month.month + 1, 0);
    final today = DateTime(widget.now.year, widget.now.month, widget.now.day);
    final to = last.isAfter(today) && !widget.month.isAfter(today)
        ? today
        : last;
    return widget.api.profit('day', '$m-01', accDay(to));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return AccLoader(
      load: _load,
      reloadKey: Object.hash(widget.reloadKey, _groupBy),
      builder: (context, data) {
        final t = data.o('totals');
        final names = {
          for (final c in data.l('categories')) c.s('id'): accName(c),
        };
        final byCat = t.o('expensesByCategory').raw.entries.toList()
          ..sort(
            (a, b) =>
                ReportJson.toNum(b.value).compareTo(ReportJson.toNum(a.value)),
          );
        final rows = data.l('rows');
        final unpriced = data.i('unpricedProducts');
        return RpBody(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: DsSegment<String>(
                compact: true,
                value: _groupBy,
                onChanged: (v) => setState(() => _groupBy = v),
                items: [
                  DsSegmentItem(value: 'day', label: l10n.accByDay),
                  DsSegmentItem(value: 'month', label: l10n.accByMonth),
                ],
              ),
            ),
            RpKpiGrid(
              children: [
                RpKpi(label: l10n.accMoneyIn, value: rpMoney(t.n('moneyIn'))),
                RpKpi(label: l10n.accCogs, value: rpMoney(t.n('cogs'))),
                RpKpi(label: l10n.accGross, value: rpMoney(t.n('grossProfit'))),
                RpKpi(label: l10n.accWaste, value: rpMoney(t.n('waste'))),
                RpKpi(
                  label: l10n.accStocktake,
                  value: rpMoney(t.n('stocktake')),
                ),
                RpKpi(
                  label: l10n.accExpenses,
                  value: rpMoney(t.n('expenses')),
                  hint: l10n.accOfWhichTill(rpMoney(t.n('tillExpenses'))),
                ),
                RpKpi(
                  label: l10n.accCashDiff,
                  value: rpMoney(t.n('cashDifference')),
                  tone: t.n('cashDifference') < 0
                      ? DsTone.error
                      : DsTone.neutral,
                ),
                RpKpi(
                  key: const ValueKey('acc-profit-total'),
                  label: l10n.accNetProfit,
                  value: rpMoney(t.n('profit')),
                  tone: t.n('profit') < 0 ? DsTone.error : DsTone.success,
                ),
              ],
            ),
            if (unpriced > 0) AccNote(l10n.accUnpriced(unpriced)),
            RpPanel(
              title: l10n.accExpensesByCategory,
              subtitle: l10n.accOfWhichAdvances(rpMoney(t.n('salaryAdvances'))),
              child: RpTable(
                empty: l10n.accNoExpenses,
                columns: [
                  RpCol(l10n.accCategory, flex: 4),
                  RpCol(l10n.accAmount, numeric: true),
                ],
                rows: [
                  for (final e in byCat)
                    [names[e.key] ?? e.key, rpMoney(ReportJson.toNum(e.value))],
                ],
              ),
            ),
            if (_groupBy == 'day')
              RpPanel(
                title: l10n.accByDay,
                child: RpTable(
                  limit: 40,
                  columns: [
                    RpCol(l10n.accDay),
                    RpCol(l10n.accMoneyIn, numeric: true),
                    RpCol(l10n.accCogs, numeric: true),
                    RpCol(l10n.accExpenses, numeric: true),
                    RpCol(l10n.accCashDiff, numeric: true),
                    RpCol(l10n.accNetProfit, numeric: true),
                  ],
                  rows: [
                    for (final r in rows)
                      [
                        accDayLabel(r.s('key')),
                        rpMoney(r.n('moneyIn')),
                        rpMoney(r.n('cogs')),
                        rpMoney(r.n('expenses')),
                        rpMoney(r.n('cashDifference')),
                        RpStrong(
                          rpMoney(r.n('profit')),
                          error: r.n('profit') < 0,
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

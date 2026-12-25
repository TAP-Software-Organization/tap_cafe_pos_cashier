import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_json.dart';
import '../../services/accounting_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../reports/report_glass.dart';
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
        final narrow = GlassLayout.of(context).narrow;
        final byDay = _groupBy == 'day';

        final moneyIn = t.n('moneyIn');
        final cogs = t.n('cogs');
        final gross = t.n('grossProfit');
        final waste = t.n('waste');
        final stocktake = t.n('stocktake');
        final expenses = t.n('expenses');
        final diff = t.n('cashDifference');
        final profit = t.n('profit');
        // Знаки между числами — только когда числа бокса и правда так
        // складываются; иначе это восемь чисел в ряд, без равенства.
        bool same(num a, num b) => (a - b).abs() < 0.005;
        // Отрицательное слагаемое со знаком перед ним читалось бы как
        // «+ −120.00 m» — тогда знаков тоже нет, как в «Общем отчёте».
        // Итоги (валовая и чистая прибыль) отрицательными быть могут.
        final negative = [
          moneyIn,
          cogs,
          waste,
          stocktake,
          expenses,
          diff,
        ].any((v) => v < 0);
        final adds =
            !negative &&
            same(moneyIn - cogs, gross) &&
            same(gross - waste - stocktake - expenses + diff, profit);
        String? op(String sign) => adds ? sign : null;
        final profitColor = profit < 0 ? AppColors.tintInk : AppColors.ok;
        final steps = [
          RgStep(l10n.accMoneyIn, rpMoney(moneyIn)),
          RgStep(l10n.accCogs, rpMoney(cogs), op: op('−')),
          RgStep(l10n.accGross, rpMoney(gross), op: op('=')),
          RgStep(l10n.accWaste, rpMoney(waste), op: op('−')),
          RgStep(l10n.accStocktake, rpMoney(stocktake), op: op('−')),
          RgStep(l10n.accExpenses, rpMoney(expenses), op: op('−')),
          RgStep(
            l10n.accCashDiff,
            rpMoney(diff),
            op: op('+'),
            color: diff < 0 ? AppColors.tintInk : AppColors.ink,
          ),
          RgStep(
            l10n.accNetProfit,
            rpMoney(profit),
            op: op('='),
            color: profitColor,
          ),
        ];

        // Макет GlassAccProfit: два главных числа, строка «из чего
        // сложилась прибыль», ниже — дни и расходы по статьям до низа экрана.
        final w = narrow
            ? const [86.0, 98.0, 78.0, 74.0, 86.0]
            : const [108.0, 108.0, 96.0, 124.0, 104.0];
        final days = RgCard(
          key: const ValueKey('acc-profit-rows'),
          padding: EdgeInsets.all(narrow ? 14 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  RgPills<String>(
                    key: const ValueKey('acc-profit-group'),
                    flat: true,
                    value: _groupBy,
                    onChanged: (v) => setState(() => _groupBy = v),
                    pills: [
                      RgPill('day', l10n.accByDay),
                      RgPill('month', l10n.accByMonth),
                    ],
                  ),
                  const SizedBox(width: AppSpace.g5),
                  Expanded(
                    child: byDay
                        ? RgText(
                            l10n.repGlassAccrualSpread,
                            size: 13,
                            weight: rgW6,
                            color: AppColors.ink3,
                            maxLines: 2,
                            align: TextAlign.right,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Expanded(
                child: RgTable(
                  rowHeight: 44,
                  // На узком экране «Недостача / излишек по кассе» — в три
                  // строки, иначе подпись обрезается.
                  headHeight: narrow ? 50 : 34,
                  headLines: narrow ? 3 : 2,
                  rowPad: 8,
                  gap: narrow ? 10 : 12,
                  minFlexWidth: 84,
                  columns: [
                    RgCol(byDay ? l10n.accDay : l10n.accMonth),
                    RgCol(l10n.accMoneyIn, width: w[0], right: true),
                    RgCol(l10n.accCogs, width: w[1], right: true),
                    RgCol(l10n.accExpenses, width: w[2], right: true),
                    RgCol(l10n.accCashDiff, width: w[3], right: true),
                    RgCol(l10n.accNetProfit, width: w[4], right: true),
                  ],
                  rows: [
                    for (final r in rows)
                      RgRow([
                        RgText(
                          (r.s('key')?.length ?? 0) >= 10
                              ? accDayLabel(r.s('key'))
                              : accMonthLabel(r.s('key')),
                          color: AppColors.ink2,
                        ),
                        RgNum(rpMoney(r.n('moneyIn'))),
                        RgNum(rpMoney(r.n('cogs'))),
                        RgNum(rpMoney(r.n('expenses'))),
                        RgNum(
                          rpMoney(r.n('cashDifference')),
                          color: r.n('cashDifference') < 0
                              ? AppColors.tintInk
                              : AppColors.ink3,
                        ),
                        RgNum(
                          rpMoney(r.n('profit')),
                          size: 16,
                          weight: rgW8,
                          color: r.n('profit') < 0
                              ? AppColors.tintInk
                              : AppColors.ink,
                        ),
                      ]),
                  ],
                ),
              ),
            ],
          ),
        );

        final cats = RgCard(
          key: const ValueKey('acc-profit-categories'),
          padding: EdgeInsets.all(narrow ? 14 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: narrow
                    // Узкая карточка: итог под названием, а не рядом.
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RgText(
                            l10n.accExpensesByCategory,
                            weight: rgW8,
                            lh: 20,
                          ),
                          RgText(
                            rpMoney(expenses),
                            size: 16,
                            weight: rgW8,
                            lh: 22,
                          ),
                        ],
                      )
                    : SizedBox(
                        height: 44,
                        child: Row(
                          children: [
                            Expanded(
                              child: RgText(
                                l10n.accExpensesByCategory,
                                size: 16,
                                weight: rgW8,
                                lh: 20,
                              ),
                            ),
                            const SizedBox(width: AppSpace.g4),
                            RgText(rpMoney(expenses), size: 16, weight: rgW8),
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: byCat.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(8),
                        child: RgText(
                          l10n.accNoExpenses,
                          size: 14,
                          weight: rgW6,
                          color: AppColors.ink3,
                          maxLines: 3,
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.zero,
                        itemExtent: 36,
                        itemCount: byCat.length,
                        itemBuilder: (context, i) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            border: i == byCat.length - 1
                                ? null
                                : const Border(
                                    bottom: BorderSide(color: AppColors.hair),
                                  ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: RgText(
                                  names[byCat[i].key] ?? byCat[i].key,
                                ),
                              ),
                              const SizedBox(width: AppSpace.g4),
                              RgText(
                                rpMoney(ReportJson.toNum(byCat[i].value)),
                                weight: rgW8,
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
              Container(height: 1, color: AppColors.hair),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RgNum(
                      l10n.accOfWhichTill(rpMoney(t.n('tillExpenses'))),
                      size: 14,
                      weight: rgW6,
                      color: AppColors.ink2,
                      right: false,
                    ),
                    const SizedBox(height: 4),
                    RgNum(
                      l10n.accOfWhichAdvances(rpMoney(t.n('salaryAdvances'))),
                      size: 14,
                      weight: rgW6,
                      color: AppColors.ink2,
                      right: false,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

        return RgFill(
          minFill: 300,
          children: [
            SizedBox(
              height: 122,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ProfitHero(
                      label: l10n.accMoneyIn,
                      value: rpMoney(moneyIn),
                      // За что посчитано — теми же датами, что ушли боксу.
                      note: data.has('from') && data.has('to')
                          ? ((data.s('from')?.length ?? 0) >= 10
                                ? l10n.accFromTo(
                                    accDayLabel(data.s('from')),
                                    accDayLabel(data.s('to')),
                                  )
                                : accMonthLabel(data.s('from')))
                          : accMonthLabel(accMonth(widget.month)),
                      small: narrow,
                    ),
                  ),
                  const SizedBox(width: AppSpace.g4),
                  Expanded(
                    child: _ProfitHero(
                      key: const ValueKey('acc-profit-total'),
                      label: l10n.accNetProfit,
                      value: rpMoney(profit),
                      note: l10n.repGlassProfitNote,
                      color: profitColor,
                      small: narrow,
                    ),
                  ),
                ],
              ),
            ),
            RgCard(
              key: const ValueKey('acc-profit-flow'),
              padding: const EdgeInsets.symmetric(
                horizontal: RgFlow.cardPad,
                vertical: 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Тесно — валовая прибыль в первой строке, остальное во
                  // второй: «деньги − себестоимость = валовая».
                  RgFlow(steps: steps, split: 3, gap: AppSpace.g3),
                  if (unpriced > 0) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const GlassGlyph.of(
                          Icons.warning_amber_outlined,
                          size: 16,
                          color: AppColors.waitInk,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: RgText(
                            l10n.accUnpriced(unpriced),
                            size: 13,
                            color: AppColors.waitInk,
                            maxLines: 2,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: days),
                const SizedBox(width: AppSpace.g4),
                SizedBox(width: narrow ? 200 : 330, child: cats),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Главное число «Прибыли»: подпись 16/700, число 48/800, пояснение 13/600.
class _ProfitHero extends StatelessWidget {
  const _ProfitHero({
    super.key,
    required this.label,
    required this.value,
    required this.note,
    this.color = AppColors.ink,
    this.small = false,
  });

  final String label;
  final String value;
  final String note;
  final Color color;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final size = small ? 40.0 : 48.0;
    return RgCard(
      padding: EdgeInsets.symmetric(horizontal: small ? 18 : 22, vertical: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RgText(label, size: 16, color: AppColors.ink2, lh: 20),
          const SizedBox(height: 2),
          RgNum(
            value,
            size: size,
            weight: rgW8,
            color: color,
            lh: size + 4,
            right: false,
          ),
          const SizedBox(height: 2),
          RgText(
            note,
            size: 13,
            weight: rgW6,
            color: AppColors.ink3,
            lh: 17,
            maxLines: small ? 2 : 1,
          ),
        ],
      ),
    );
  }
}

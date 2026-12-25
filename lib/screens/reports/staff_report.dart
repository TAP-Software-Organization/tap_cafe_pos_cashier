import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../services/reports_api_service.dart';
import '../../utils/colors.dart';
import 'report_glass.dart';
import 'report_kit.dart';

/// «Сотрудники» — the cabinet's StaffReport: the money each cashier took,
/// then the orders each waiter served (waiters take no money).
class StaffReport extends StatelessWidget {
  const StaffReport({
    super.key,
    required this.api,
    required this.period,
    required this.reloadKey,
  });

  final ReportsApiService api;
  final ReportPeriod period;
  final Object reloadKey;

  @override
  Widget build(BuildContext context) {
    return ReportLoader(
      reloadKey: reloadKey,
      load: () => api.fetchPeriodReport('staff', query: period.query),
      builder: (context, d) => _StaffBody(d),
    );
  }
}

/// Money the cashier actually took. A box older than 1.1.14 sends no
/// `received`, so it falls back to payments minus refunds.
double _received(ReportJson r) =>
    r.has('received') ? r.n('received') : r.n('amount') - r.n('refunds');

String _who(AppLocalizations l10n, ReportJson r) =>
    r.s('name') ?? r.s('phone') ?? l10n.rpNobodyRecorded;

class _StaffBody extends StatelessWidget {
  const _StaffBody(this.d);

  final ReportJson d;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final waiters = d.l('waiters');
    final cashiers = d.l('cashiers');
    String dash(double v) => v == 0 ? '—' : rpMoney(v);
    // То же для листа: сумма на бумаге всегда с двумя знаками.
    String paperDash(double v) => v == 0 ? '—' : rpPaperMoney(v);

    Widget v(String text, {bool strong = false, bool bad = false}) =>
        text == '—'
        ? const RgDash()
        : RgNum(
            text,
            size: strong ? 16 : 15,
            weight: strong || bad ? rgW8 : rgW6,
            color: bad ? AppColors.tintInk : AppColors.ink,
          );
    Widget sum(String text, {bool strong = false}) =>
        RgNum(text, size: strong ? 16 : 15, weight: rgW8);

    final cashierTable = RgTable(
      fill: false,
      empty: l10n.rpNoTillPayments,
      rowHeight: 44,
      headHeight: 36,
      totalHeight: 44,
      gap: 12,
      rowPad: 10,
      softTotal: true,
      minFlexWidth: 100,
      columns: [
        RgCol(l10n.repGlassCashiers, strong: true),
        RgCol(l10n.rpPayments, width: 56, right: true),
        RgCol(l10n.rpMethodCash, width: 96, right: true),
        RgCol(l10n.rpMethodCard, width: 96, right: true),
        RgCol(l10n.rpMethodGiftCard, width: 92, right: true),
        RgCol(l10n.rpDebtsRepaid, width: 92, right: true),
        RgCol(l10n.rpRefunds, width: 84, right: true),
        RgCol(l10n.rpMoneyReceived, width: 108, right: true),
      ],
      rows: [
        for (final r in cashiers)
          RgRow([
            RgText(_who(l10n, r)),
            v('${r.i('payments')}'),
            v(rpMoney(r.n('cash'))),
            v(rpMoney(r.n('card'))),
            v(dash(r.n('giftCard'))),
            v(dash(r.n('debtsRepaid'))),
            v(dash(r.n('refunds'))),
            v(rpMoney(_received(r)), strong: true),
          ]),
      ],
      total: [
        RgText(l10n.rpTotal, weight: rgW8),
        sum('${rpSum(cashiers, 'payments').round()}'),
        sum(rpMoney(rpSum(cashiers, 'cash'))),
        sum(rpMoney(rpSum(cashiers, 'card'))),
        sum(rpMoney(rpSum(cashiers, 'giftCard'))),
        sum(rpMoney(rpSum(cashiers, 'debtsRepaid'))),
        sum(rpMoney(rpSum(cashiers, 'refunds'))),
        sum(
          rpMoney(cashiers.fold<double>(0, (t, r) => t + _received(r))),
          strong: true,
        ),
      ],
    );
    final waiterTable = RgTable(
      empty: l10n.rpNoOrders,
      rowHeight: 44,
      headHeight: 30,
      totalHeight: 44,
      gap: 12,
      rowPad: 10,
      softTotal: true,
      minFlexWidth: 120,
      columns: [
        RgCol(l10n.waiters, strong: true),
        RgCol(l10n.rpOrders, width: 70, right: true),
        RgCol(l10n.rpGuests, width: 70, right: true),
        RgCol(l10n.reportAverageCheck, width: 104, right: true),
        RgCol(l10n.reportDiscounts, width: 92, right: true),
        RgCol(l10n.rpCancellations, width: 80, right: true),
        RgCol(l10n.rpOrdersSum, width: 120, right: true),
      ],
      rows: [
        for (final r in waiters)
          RgRow([
            RgText(
              _who(l10n, r),
              color: r.s('userId') == null ? AppColors.ink3 : AppColors.ink,
            ),
            v('${r.i('orders')}'),
            v('${r.i('guests')}'),
            v(rpMoney(r.n('avgCheck'))),
            v(dash(r.n('discounts'))),
            r.i('cancelled') == 0
                ? const RgDash()
                : v('${r.i('cancelled')}', bad: true),
            v(rpMoney(r.n('revenue')), strong: true),
          ]),
      ],
      total: [
        RgText(l10n.rpTotal, weight: rgW8),
        sum('${rpSum(waiters, 'orders').round()}'),
        sum('${rpSum(waiters, 'guests').round()}'),
        null,
        sum(rpMoney(rpSum(waiters, 'discounts'))),
        sum('${rpSum(waiters, 'cancelled').round()}'),
        sum(rpMoney(rpSum(waiters, 'revenue')), strong: true),
      ],
    );

    return RgFill(
      minFill: 280,
      children: [
        // Прежние две панели — листу.
        RpPaperOnly(
          child: RpBody(
            children: [
              RpPanel(
                title: l10n.rpCashiersTitle,
                subtitle: l10n.rpCashiersHint,
                child: RpTable(
                  empty: l10n.rpNoTillPayments,
                  columns: [
                    RpCol(l10n.rpEmployee, flex: 4),
                    RpCol(l10n.rpPayments, numeric: true),
                    RpCol(l10n.rpMethodCash, numeric: true),
                    RpCol(l10n.rpMethodCard, numeric: true),
                    RpCol(l10n.rpMethodGiftCard, numeric: true),
                    RpCol(l10n.rpDebtsRepaid, numeric: true),
                    RpCol(l10n.rpRefunds, numeric: true),
                    RpCol(l10n.rpMoneyReceived, numeric: true),
                  ],
                  rows: [
                    for (final r in cashiers)
                      [
                        Text(_who(l10n, r)),
                        '${r.i('payments')}',
                        rpPaperMoney(r.n('cash')),
                        rpPaperMoney(r.n('card')),
                        paperDash(r.n('giftCard')),
                        paperDash(r.n('debtsRepaid')),
                        paperDash(r.n('refunds')),
                        RpStrong(rpPaperMoney(_received(r))),
                      ],
                  ],
                  totals: [
                    l10n.rpTotal,
                    '${rpSum(cashiers, 'payments').round()}',
                    rpPaperMoney(rpSum(cashiers, 'cash')),
                    rpPaperMoney(rpSum(cashiers, 'card')),
                    rpPaperMoney(rpSum(cashiers, 'giftCard')),
                    rpPaperMoney(rpSum(cashiers, 'debtsRepaid')),
                    rpPaperMoney(rpSum(cashiers, 'refunds')),
                    rpPaperMoney(
                      cashiers.fold<double>(0, (t, r) => t + _received(r)),
                    ),
                  ],
                ),
              ),
              RpPanel(
                title: l10n.rpWaitersTitle,
                subtitle: l10n.rpWaitersHint,
                child: RpTable(
                  empty: l10n.rpNoOrders,
                  columns: [
                    RpCol(l10n.rpEmployee, flex: 4),
                    RpCol(l10n.rpOrders, numeric: true),
                    RpCol(l10n.rpGuests, numeric: true),
                    RpCol(l10n.reportAverageCheck, numeric: true),
                    RpCol(l10n.reportDiscounts, numeric: true),
                    RpCol(l10n.rpCancellations, numeric: true),
                    RpCol(l10n.rpOrdersSum, numeric: true),
                  ],
                  rows: [
                    for (final r in waiters)
                      [
                        Text(_who(l10n, r)),
                        '${r.i('orders')}',
                        '${r.i('guests')}',
                        rpPaperMoney(r.n('avgCheck')),
                        paperDash(r.n('discounts')),
                        r.i('cancelled') == 0
                            ? '—'
                            : RpStrong('${r.i('cancelled')}', error: true),
                        rpPaperMoney(r.n('revenue')),
                      ],
                  ],
                  totals: [
                    l10n.rpTotal,
                    '${rpSum(waiters, 'orders').round()}',
                    '${rpSum(waiters, 'guests').round()}',
                    null,
                    rpPaperMoney(rpSum(waiters, 'discounts')),
                    '${rpSum(waiters, 'cancelled').round()}',
                    rpPaperMoney(rpSum(waiters, 'revenue')),
                  ],
                ),
              ),
            ],
          ),
        ),
        RgHeroes(
          children: [
            RgHero(
              label: l10n.rpCashiersTitle,
              value: rpMoney(
                cashiers.fold<double>(0, (t, r) => t + _received(r)),
              ),
              color: AppColors.ok,
              note: TextSpan(text: l10n.rpCashiersHint),
            ),
            RgHero(
              label: l10n.rpWaitersTitle,
              value: rpMoney(rpSum(waiters, 'revenue')),
              note: TextSpan(text: l10n.rpWaitersHint),
            ),
          ],
        ),
        RgCard(child: cashierTable),
        RgCard(child: waiterTable),
      ],
    );
  }
}

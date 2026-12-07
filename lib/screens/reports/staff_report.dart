import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../services/reports_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import 'report_kit.dart';

/// «Сотрудники» — the cabinet's StaffReport: what each waiter sold and what
/// each cashier took.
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
      load: () => api.fetchReport('staff', query: period.query),
      builder: (context, d) => _StaffBody(d),
    );
  }
}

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

    return RpBody(
      children: [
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
              RpCol(l10n.reportTurnover, numeric: true),
            ],
            rows: [
              for (final r in waiters)
                [
                  Text(
                    _who(l10n, r),
                    style: AppStyle.labelSm.copyWith(
                      color: r.s('userId') == null
                          ? AppColors.textTertiary
                          : AppColors.textPrimary,
                    ),
                  ),
                  '${r.i('orders')}',
                  '${r.i('guests')}',
                  rpMoney(r.n('avgCheck')),
                  dash(r.n('discounts')),
                  r.i('cancelled') == 0
                      ? '—'
                      : RpStrong('${r.i('cancelled')}', error: true),
                  RpStrong(rpMoney(r.n('revenue'))),
                ],
            ],
            totals: [
              l10n.rpTotal,
              '${rpSum(waiters, 'orders').round()}',
              '${rpSum(waiters, 'guests').round()}',
              null,
              rpMoney(rpSum(waiters, 'discounts')),
              '${rpSum(waiters, 'cancelled').round()}',
              rpMoney(rpSum(waiters, 'revenue')),
            ],
          ),
        ),
        RpPanel(
          title: l10n.rpCashiersTitle,
          child: RpTable(
            empty: l10n.rpNoTillPayments,
            columns: [
              RpCol(l10n.rpEmployee, flex: 4),
              RpCol(l10n.rpPayments, numeric: true),
              RpCol(l10n.rpMethodCash, numeric: true),
              RpCol(l10n.rpMethodCard, numeric: true),
              RpCol(l10n.rpMethodGiftCard, numeric: true),
              RpCol(l10n.rpRefunds, numeric: true),
              RpCol(l10n.rpTotal, numeric: true),
            ],
            rows: [
              for (final r in cashiers)
                [
                  Text(
                    _who(l10n, r),
                    style: AppStyle.labelSm.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  '${r.i('payments')}',
                  rpMoney(r.n('cash')),
                  rpMoney(r.n('card')),
                  dash(r.n('giftCard')),
                  dash(r.n('refunds')),
                  RpStrong(rpMoney(r.n('amount'))),
                ],
            ],
            totals: [
              l10n.rpTotal,
              '${rpSum(cashiers, 'payments').round()}',
              rpMoney(rpSum(cashiers, 'cash')),
              rpMoney(rpSum(cashiers, 'card')),
              rpMoney(rpSum(cashiers, 'giftCard')),
              rpMoney(rpSum(cashiers, 'refunds')),
              rpMoney(rpSum(cashiers, 'amount')),
            ],
          ),
        ),
      ],
    );
  }
}

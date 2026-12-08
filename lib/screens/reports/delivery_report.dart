import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../services/reports_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import 'report_kit.dart';

/// «Доставка» — the cabinet's DeliveryReport: what guests paid for delivery,
/// what the couriers earned of it and what is left for the cafe.
class DeliveryReport extends StatelessWidget {
  const DeliveryReport({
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
      load: () => api.fetchPeriodReport('delivery', query: period.query),
      builder: (context, d) => _DeliveryBody(d),
    );
  }
}

String _courier(AppLocalizations l10n, ReportJson r) => r.s('courierId') == null
    ? l10n.rpNoCourier
    : (r.s('name') ?? r.s('phone') ?? l10n.rpCourier);

class _DeliveryBody extends StatelessWidget {
  const _DeliveryBody(this.d);

  final ReportJson d;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final s = d.o('summary');
    final p = d.o('previous');
    final byDay = d.l('byDay');
    final byCourier = d.l('byCourier');
    final byFee = d.l('byFee');
    final hasCouriers = byCourier.any((r) => r.s('courierId') != null);
    String dash(double v) => v == 0 ? '—' : rpMoney(v);
    String day(ReportJson r) {
      final t = rpYmd(r.s('date'));
      return t == null ? (r.s('date') ?? '') : rpDayMonth(t);
    }

    return RpBody(
      children: [
        RpKpiGrid(
          children: [
            RpKpi(
              label: l10n.rpDeliveryFees,
              value: rpMoney(s.n('fees')),
              cur: s.n('fees'),
              prev: p.n('fees'),
              hint: l10n.rpVsPrevious,
            ),
            RpKpi(
              label: l10n.rpDeliveries,
              value: '${s.i('orders')}',
              cur: s.n('orders'),
              prev: p.n('orders'),
            ),
            RpKpi(
              label: l10n.rpAvgDeliveryFee,
              value: rpMoney(s.n('avgFee')),
              cur: s.n('avgFee'),
              prev: p.n('avgFee'),
            ),
            RpKpi(label: l10n.rpFreeDeliveries, value: '${s.i('freeOrders')}'),
            RpKpi(
              label: l10n.rpCouriersEarned,
              value: rpMoney(s.n('courierFees')),
              cur: s.n('courierFees'),
              prev: p.n('courierFees'),
              invert: true,
            ),
            RpKpi(
              label: l10n.rpLeftToCafe,
              value: rpMoney(s.n('cafeKeeps')),
              cur: s.n('cafeKeeps'),
              prev: p.n('cafeKeeps'),
            ),
            RpKpi(
              label: l10n.rpClosed,
              value: '${s.i('closedOrders')} / ${s.i('orders')}',
              hint: s.i('openOrders') > 0
                  ? '${l10n.rpStillOpen}: ${rpMoney(s.n('openFees'))}'
                  : null,
            ),
            RpKpi(
              label: l10n.rpCancelledDeliveries,
              value: rpMoney(s.n('cancelledFees')),
              hint: l10n.rpOrdersCount(s.i('cancelledOrders')),
            ),
          ],
        ),
        RpPanel(
          title: l10n.rpDeliveryFeesByDay,
          child: RpColumns(
            data: [
              for (final r in byDay)
                RpColumn(label: day(r), value: r.n('fees')),
            ],
          ),
        ),
        RpPanel(
          title: l10n.rpByCourier,
          subtitle: hasCouriers ? null : l10n.rpCourierMoneyHint,
          child: RpTable(
            empty: l10n.rpNoDeliveries,
            columns: [
              RpCol(l10n.rpCourier, flex: 3),
              RpCol(l10n.rpDeliveries, numeric: true),
              RpCol(l10n.rpDelivered, numeric: true),
              RpCol(l10n.rpDeliveryFees, numeric: true),
              RpCol(l10n.rpCourierEarned, numeric: true),
              RpCol(l10n.rpLeftToCafe, numeric: true),
              RpCol(l10n.rpCashCollected, numeric: true),
              RpCol(l10n.rpCashNotHandedOver, numeric: true),
            ],
            rows: [
              for (final r in byCourier)
                [
                  Text(
                    _courier(l10n, r),
                    style: AppStyle.labelSm.copyWith(
                      color: r.s('courierId') == null
                          ? AppColors.textTertiary
                          : AppColors.textPrimary,
                    ),
                  ),
                  '${r.i('orders')}',
                  '${r.i('delivered')}',
                  RpStrong(rpMoney(r.n('fees'))),
                  dash(r.n('courierFees')),
                  rpMoney(r.n('cafeKeeps')),
                  dash(r.n('cashCollected')),
                  r.n('cashOnHand') == 0
                      ? '—'
                      : RpStrong(rpMoney(r.n('cashOnHand')), error: true),
                ],
            ],
            totals: [
              l10n.rpTotal,
              '${rpSum(byCourier, 'orders').round()}',
              '${rpSum(byCourier, 'delivered').round()}',
              rpMoney(rpSum(byCourier, 'fees')),
              rpMoney(rpSum(byCourier, 'courierFees')),
              rpMoney(rpSum(byCourier, 'cafeKeeps')),
              rpMoney(rpSum(byCourier, 'cashCollected')),
              rpMoney(rpSum(byCourier, 'cashOnHand')),
            ],
          ),
        ),
        RpTwo(
          left: RpPanel(
            title: l10n.rpByDay,
            child: RpTable(
              empty: l10n.rpNoDeliveries,
              limit: 31,
              columns: [
                RpCol(l10n.rpDate),
                RpCol(l10n.rpDeliveries, numeric: true),
                RpCol(l10n.rpDeliveryFees, numeric: true),
                RpCol(l10n.rpCourierEarned, numeric: true),
                RpCol(l10n.rpLeftToCafe, numeric: true),
              ],
              rows: [
                for (final r in byDay)
                  [
                    day(r),
                    '${r.i('orders')}',
                    RpStrong(rpMoney(r.n('fees'))),
                    dash(r.n('courierFees')),
                    rpMoney(r.n('cafeKeeps')),
                  ],
              ],
              totals: [
                l10n.rpTotal,
                '${rpSum(byDay, 'orders').round()}',
                rpMoney(rpSum(byDay, 'fees')),
                rpMoney(rpSum(byDay, 'courierFees')),
                rpMoney(rpSum(byDay, 'cafeKeeps')),
              ],
            ),
          ),
          right: RpPanel(
            title: l10n.rpByDeliveryPrice,
            child: RpTable(
              empty: l10n.rpNoDeliveries,
              columns: [
                RpCol(l10n.rpPrice, numeric: true),
                RpCol(l10n.rpDeliveries, numeric: true),
                RpCol(l10n.rpTotal, numeric: true),
              ],
              rows: [
                for (final r in byFee)
                  [
                    r.n('fee') == 0 ? l10n.rpFree : rpMoney(r.n('fee')),
                    '${r.i('orders')}',
                    RpStrong(rpMoney(r.n('amount'))),
                  ],
              ],
              totals: [
                l10n.rpTotal,
                '${rpSum(byFee, 'orders').round()}',
                rpMoney(rpSum(byFee, 'amount')),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

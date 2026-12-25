import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../services/reports_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/tokens.dart';
import 'report_glass.dart';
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

class _DeliveryBody extends StatefulWidget {
  const _DeliveryBody(this.d);

  final ReportJson d;

  @override
  State<_DeliveryBody> createState() => _DeliveryBodyState();
}

class _DeliveryBodyState extends State<_DeliveryBody> {
  /// Вкладка подробностей: 0 — курьеры, 1 — дни, 2 — цена доставки.
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final l10n = l10nOf(context);
    final s = d.o('summary');
    final p = d.o('previous');
    final byDay = d.l('byDay');
    final byCourier = d.l('byCourier');
    final byFee = d.l('byFee');
    final hasCouriers = byCourier.any((r) => r.s('courierId') != null);
    String dash(double v) => v == 0 ? '—' : rpMoney(v);
    // То же для листа: сумма на бумаге всегда с двумя знаками.
    String paperDash(double v) => v == 0 ? '—' : rpPaperMoney(v);
    String day(ReportJson r) {
      final t = rpYmd(r.s('date'));
      return t == null ? (r.s('date') ?? '') : rpDayMonth(t);
    }

    Widget n(String text, {bool strong = false, Color? color}) => text == '—'
        ? const RgDash()
        : RgNum(
            text,
            weight: strong ? rgW8 : rgW7,
            color: color ?? AppColors.ink,
          );
    Widget sum(String text, {Color? color}) =>
        RgNum(text, weight: rgW8, color: color ?? AppColors.ink);

    final Widget table = switch (_tab) {
      1 => RgTable(
        key: const ValueKey('delivery-days'),
        empty: l10n.rpNoDeliveries,
        rowHeight: 46,
        headHeight: 38,
        columns: [
          RgCol(l10n.rpDate),
          RgCol(l10n.rpDeliveries, width: 96, right: true),
          RgCol(l10n.rpDeliveryFees, width: 120, right: true),
          RgCol(l10n.rpCourierEarned, width: 120, right: true),
          RgCol(l10n.rpLeftToCafe, width: 120, right: true),
        ],
        rows: [
          for (final r in byDay)
            RgRow([
              RgText(day(r), weight: rgW8),
              n('${r.i('orders')}'),
              n(rpMoney(r.n('fees')), strong: true),
              n(dash(r.n('courierFees'))),
              n(rpMoney(r.n('cafeKeeps'))),
            ]),
        ],
        total: [
          RgText(l10n.rpTotal, weight: rgW8),
          sum('${rpSum(byDay, 'orders').round()}'),
          sum(rpMoney(rpSum(byDay, 'fees'))),
          sum(rpMoney(rpSum(byDay, 'courierFees'))),
          sum(rpMoney(rpSum(byDay, 'cafeKeeps'))),
        ],
      ),
      2 => RgTable(
        key: const ValueKey('delivery-prices'),
        empty: l10n.rpNoDeliveries,
        rowHeight: 46,
        headHeight: 38,
        columns: [
          RgCol(l10n.rpPrice),
          RgCol(l10n.rpDeliveries, width: 120, right: true),
          RgCol(l10n.rpTotal, width: 140, right: true),
        ],
        rows: [
          for (final r in byFee)
            RgRow([
              RgText(
                r.n('fee') == 0 ? l10n.rpFree : rpMoney(r.n('fee')),
                weight: rgW8,
              ),
              n('${r.i('orders')}'),
              n(rpMoney(r.n('amount')), strong: true),
            ]),
        ],
        total: [
          RgText(l10n.rpTotal, weight: rgW8),
          sum('${rpSum(byFee, 'orders').round()}'),
          sum(rpMoney(rpSum(byFee, 'amount'))),
        ],
      ),
      _ => RgTable(
        key: const ValueKey('delivery-couriers'),
        empty: l10n.rpNoDeliveries,
        rowHeight: 58,
        headHeight: 38,
        minFlexWidth: 130,
        columns: [
          RgCol(l10n.rpCourier),
          RgCol(l10n.rpDeliveries, width: 68, right: true),
          RgCol(l10n.rpDelivered, width: 84, right: true),
          RgCol(l10n.rpDeliveryFees, width: 92, right: true),
          RgCol(l10n.rpCourierEarned, width: 92, right: true),
          RgCol(l10n.rpLeftToCafe, width: 92, right: true),
          RgCol(l10n.rpCashCollected, width: 92, right: true),
          RgCol(l10n.rpCashNotHandedOver, width: 92, right: true),
        ],
        rows: [
          for (final r in byCourier)
            RgRow([
              RgText(
                _courier(l10n, r),
                weight: r.s('courierId') == null ? rgW6 : rgW8,
                color: r.s('courierId') == null
                    ? AppColors.ink3
                    : AppColors.ink,
              ),
              n('${r.i('orders')}'),
              n('${r.i('delivered')}'),
              n(rpMoney(r.n('fees')), strong: true),
              n(dash(r.n('courierFees'))),
              n(rpMoney(r.n('cafeKeeps'))),
              n(dash(r.n('cashCollected'))),
              r.n('cashOnHand') == 0
                  ? const RgDash()
                  : n(
                      rpMoney(r.n('cashOnHand')),
                      strong: true,
                      color: AppColors.tintInk,
                    ),
            ]),
        ],
        total: [
          RgText(l10n.rpTotal, weight: rgW8),
          sum('${rpSum(byCourier, 'orders').round()}'),
          sum('${rpSum(byCourier, 'delivered').round()}'),
          sum(rpMoney(rpSum(byCourier, 'fees'))),
          sum(rpMoney(rpSum(byCourier, 'courierFees'))),
          sum(rpMoney(rpSum(byCourier, 'cafeKeeps'))),
          sum(rpMoney(rpSum(byCourier, 'cashCollected'))),
          sum(
            rpMoney(rpSum(byCourier, 'cashOnHand')),
            color: rpSum(byCourier, 'cashOnHand') == 0
                ? null
                : AppColors.tintInk,
          ),
        ],
      ),
    };

    return RgFill(
      children: [
        // Прежний экран — листу: восемь цифр, столбики по дням, три таблицы.
        RpPaperOnly(
          child: RpBody(
            children: [
              RpKpiGrid(
                children: [
                  RpKpi(
                    label: l10n.rpDeliveryFees,
                    value: rpPaperMoney(s.n('fees')),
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
                    value: rpPaperMoney(s.n('avgFee')),
                    cur: s.n('avgFee'),
                    prev: p.n('avgFee'),
                  ),
                  RpKpi(
                    label: l10n.rpFreeDeliveries,
                    value: '${s.i('freeOrders')}',
                  ),
                  RpKpi(
                    label: l10n.rpCouriersEarned,
                    value: rpPaperMoney(s.n('courierFees')),
                    cur: s.n('courierFees'),
                    prev: p.n('courierFees'),
                    invert: true,
                  ),
                  RpKpi(
                    label: l10n.rpLeftToCafe,
                    value: rpPaperMoney(s.n('cafeKeeps')),
                    cur: s.n('cafeKeeps'),
                    prev: p.n('cafeKeeps'),
                  ),
                  RpKpi(
                    label: l10n.rpClosed,
                    value: '${s.i('closedOrders')} / ${s.i('orders')}',
                    hint: s.i('openOrders') > 0
                        ? '${l10n.rpStillOpen}: ${rpPaperMoney(s.n('openFees'))}'
                        : null,
                  ),
                  RpKpi(
                    label: l10n.rpCancelledDeliveries,
                    value: rpPaperMoney(s.n('cancelledFees')),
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
                        Text(_courier(l10n, r)),
                        '${r.i('orders')}',
                        '${r.i('delivered')}',
                        RpStrong(rpPaperMoney(r.n('fees'))),
                        paperDash(r.n('courierFees')),
                        rpPaperMoney(r.n('cafeKeeps')),
                        paperDash(r.n('cashCollected')),
                        r.n('cashOnHand') == 0
                            ? '—'
                            : RpStrong(
                                rpPaperMoney(r.n('cashOnHand')),
                                error: true,
                              ),
                      ],
                  ],
                  totals: [
                    l10n.rpTotal,
                    '${rpSum(byCourier, 'orders').round()}',
                    '${rpSum(byCourier, 'delivered').round()}',
                    rpPaperMoney(rpSum(byCourier, 'fees')),
                    rpPaperMoney(rpSum(byCourier, 'courierFees')),
                    rpPaperMoney(rpSum(byCourier, 'cafeKeeps')),
                    rpPaperMoney(rpSum(byCourier, 'cashCollected')),
                    rpPaperMoney(rpSum(byCourier, 'cashOnHand')),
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
                          RpStrong(rpPaperMoney(r.n('fees'))),
                          paperDash(r.n('courierFees')),
                          rpPaperMoney(r.n('cafeKeeps')),
                        ],
                    ],
                    totals: [
                      l10n.rpTotal,
                      '${rpSum(byDay, 'orders').round()}',
                      rpPaperMoney(rpSum(byDay, 'fees')),
                      rpPaperMoney(rpSum(byDay, 'courierFees')),
                      rpPaperMoney(rpSum(byDay, 'cafeKeeps')),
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
                          r.n('fee') == 0
                              ? l10n.rpFree
                              : rpPaperMoney(r.n('fee')),
                          '${r.i('orders')}',
                          RpStrong(rpPaperMoney(r.n('amount'))),
                        ],
                    ],
                    totals: [
                      l10n.rpTotal,
                      '${rpSum(byFee, 'orders').round()}',
                      rpPaperMoney(rpSum(byFee, 'amount')),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        RgHeroes(
          height: 140,
          children: [
            RgHero(
              label: l10n.rpDeliveryFees,
              value: rpMoney(s.n('fees')),
              lead: rpDelta(s.n('fees'), p.n('fees')),
              note: TextSpan(text: l10n.rpVsPrevious),
            ),
            RgHero(
              label: l10n.rpLeftToCafe,
              value: rpMoney(s.n('cafeKeeps')),
              color: AppColors.ok,
              lead: rpDelta(s.n('cafeKeeps'), p.n('cafeKeeps')),
              // «Заработали курьеры» — со своим приростом: рост здесь
              // плохая новость, как и на листе.
              note: TextSpan(
                children: [
                  rgNote(
                    '${l10n.rpCouriersEarned}: '
                    '**${rpMoney(s.n('courierFees'))}**',
                  ),
                  if (rpDelta(
                        s.n('courierFees'),
                        p.n('courierFees'),
                        invert: true,
                      )
                      case final Widget delta) ...[
                    const TextSpan(text: ' '),
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      // Не выше строки пояснения (13/17): с короткой суммой
                      // («220 m») прирост переносится на вторую строку
                      // один, и значок в 18 px раздвигал её — карточка
                      // переполнялась на 2 px.
                      child: SizedBox(
                        height: 15,
                        child: KeyedSubtree(
                          key: const ValueKey('delivery-couriers-delta'),
                          child: delta,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        RgStats(
          flex: const [100, 100, 115, 150, 115],
          children: [
            RgStat(
              labelLines: 2,
              label: l10n.rpDeliveries,
              value: '${s.i('orders')}',
              lead: rpDelta(s.n('orders'), p.n('orders')),
            ),
            RgStat(
              labelLines: 2,
              label: l10n.rpAvgDeliveryFee,
              value: rpMoney(s.n('avgFee')),
              lead: rpDelta(s.n('avgFee'), p.n('avgFee')),
            ),
            RgStat(
              labelLines: 2,
              label: l10n.rpFreeDeliveries,
              value: '${s.i('freeOrders')}',
            ),
            RgStat(
              labelLines: 2,
              label: s.i('openOrders') > 0
                  ? '${l10n.rpClosed} · ${l10n.rpStillOpen}: ${rpMoney(s.n('openFees'))}'
                  : l10n.rpClosed,
              value: '${s.i('closedOrders')} / ${s.i('orders')}',
            ),
            RgStat(
              labelLines: 2,
              label: l10n.rpCancelledDeliveries,
              value: rpMoney(s.n('cancelledFees')),
              color: s.n('cancelledFees') > 0
                  ? AppColors.tintInk
                  : AppColors.ink,
              tail: l10n.rpOrdersCount(s.i('cancelledOrders')),
            ),
          ],
        ),
        RgCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RgPills<int>(
                key: const ValueKey('delivery-tabs'),
                flat: true,
                height: 40,
                padding: 15,
                gap: 4,
                value: _tab,
                onChanged: (v) => setState(() => _tab = v),
                pills: [
                  RgPill(0, l10n.rpByCourier),
                  RgPill(1, l10n.rpByDay),
                  RgPill(2, l10n.rpByDeliveryPrice),
                ],
              ),
              if (_tab == 0 && !hasCouriers)
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, AppSpace.g3, 6, 0),
                  child: RgText(
                    l10n.rpCourierMoneyHint,
                    size: 13,
                    weight: rgW6,
                    color: AppColors.ink3,
                    maxLines: 2,
                  ),
                ),
              const SizedBox(height: 6),
              Expanded(child: table),
            ],
          ),
        ),
      ],
    );
  }
}

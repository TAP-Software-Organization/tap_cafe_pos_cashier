import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../services/reports_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'report_kit.dart';

/// «Продажи» — the cabinet's SalesReport: takings with the change on the
/// previous period, the money that came in, the shape of the days, hours and
/// weekdays, the channels, how people paid, and the period day by day.
class SalesReport extends StatelessWidget {
  const SalesReport({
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
      load: () => api.fetchPeriodReport('sales', query: period.query),
      builder: (context, d) => _SalesBody(d),
    );
  }
}

String rpChannelLabel(AppLocalizations l10n, String? type) => switch (type) {
  'DINE_IN' => l10n.rpChannelDineIn,
  'DELIVERY' => l10n.rpChannelDelivery,
  'TAKEAWAY' => l10n.rpChannelTakeaway,
  'STAFF' => l10n.orderTypeStaff,
  _ => type ?? '—',
};

String rpMethodLabel(AppLocalizations l10n, String? method) => switch (method) {
  'CASH' => l10n.rpMethodCash,
  'CARD' => l10n.rpMethodCard,
  'GIFT_CARD' => l10n.rpMethodGiftCard,
  _ => l10n.rpMethodUnknown,
};

Color rpMethodColor(String? method) => switch (method) {
  'CASH' => AppColors.success600,
  'CARD' => AppColors.info500,
  'GIFT_CARD' => AppColors.warning600,
  _ => AppColors.grayscale400,
};

Color rpChannelColor(String? type) => switch (type) {
  'DINE_IN' => AppColors.primary500,
  'DELIVERY' => AppColors.info500,
  'TAKEAWAY' => AppColors.feature500,
  'STAFF' => AppColors.warning600,
  _ => AppColors.grayscale500,
};

class _SalesBody extends StatelessWidget {
  const _SalesBody(this.d);

  final ReportJson d;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final s = d.o('summary');
    final p = d.o('previous');
    // «По сменам»: the box answers with the shifts in place of the days, and
    // the two panels that read «по дням» read «по сменам» instead (Rasul,
    // 21 Dec 2026). The rest of the report — hours, weekdays, channels — is
    // the same question either way and is left alone.
    final byShift = d.l('byShift');
    final byShifts = byShift.isNotEmpty;
    final byDay = byShifts ? byShift : d.l('byDay');
    final byHour = {for (final r in d.l('byHour')) r.i('hour'): r};
    final byWeekday = {for (final r in d.l('byWeekday')) r.i('weekday'): r};
    // The till's own payments when there are any; otherwise what the guests
    // said they would pay with.
    final till = d.l('payments');
    final payRows = till.isNotEmpty
        ? [
            for (final r in till)
              RpBar(
                label: rpMethodLabel(l10n, r.s('method')),
                value: r.n('amount'),
                sub: '${r.i('payments')}',
                color: rpMethodColor(r.s('method')),
              ),
          ]
        : [
            for (final r in d.l('plannedPayments'))
              RpBar(
                label: rpMethodLabel(l10n, r.s('method')),
                value: r.n('revenue'),
                sub: '${r.i('orders')}',
                color: rpMethodColor(r.s('method')),
              ),
          ];

    // Старый бокс блока «откуда выручка» не присылает: панели тогда пустые,
    // а не сломанные.
    final sources = d.o('sources');
    final charges = sources.l('charges');
    final discounts = sources.l('discounts');
    final timeTotal = sources.o('tableTime').n('amount');
    final chargeTotal = rpSum(charges, 'amount');

    final refunds = s.n('refunds');
    final paymentsTitle = till.isNotEmpty
        ? l10n.rpPaymentsTaken
        : l10n.rpPaymentsPlanned;

    // Прежний набор цифр — листу: печать собирает его отсюда, в прежнем
    // порядке. На экране те же цифры стоят крупными итогами и полосами.
    final paper = RpKpiGrid(
      children: [
        RpKpi(
          label: l10n.reportTurnover,
          value: rpMoney(s.n('revenue')),
          cur: s.n('revenue'),
          prev: p.n('revenue'),
          // Начислено по счетам, без платы за поездку: её забирает
          // курьер. «Получено денег» ниже — про те же дни, но про кассу.
          hint: l10n.salesRevenueHint,
          tone: DsTone.brand,
        ),
        RpKpi(
          label: l10n.rpOrders,
          value: '${s.i('orders')}',
          cur: s.n('orders'),
          prev: p.n('orders'),
        ),
        RpKpi(
          label: l10n.reportAverageCheck,
          value: rpMoney(s.n('avgCheck')),
          cur: s.n('avgCheck'),
          prev: p.n('avgCheck'),
        ),
        RpKpi(
          label: l10n.rpGuests,
          value: '${s.i('guests')}',
          cur: s.n('guests'),
          prev: p.n('guests'),
        ),
        RpKpi(
          label: l10n.reportDiscounts,
          value: rpMoney(s.n('discounts')),
          cur: s.n('discounts'),
          prev: p.n('discounts'),
          invert: true,
        ),
        RpKpi(
          label: l10n.rpPaidAtTill,
          value: rpMoney(s.n('paid')),
          hint: refunds > 0 ? '${l10n.rpRefunds}: ${rpMoney(refunds)}' : null,
        ),
        RpKpi(
          label: l10n.rpOnTab,
          value: rpMoney(s.n('onTab')),
          hint: l10n.rpOrdersCount(s.i('onTabOrders')),
        ),
        RpKpi(
          label: l10n.rpDebtsRepaid,
          value: rpMoney(s.n('debtsRepaid')),
          hint: l10n.rpPaymentsCount(s.i('debtsRepaidCount')),
        ),
        RpKpi(
          label: l10n.rpMoneyReceived,
          value: rpMoney(s.n('moneyIn')),
          hint: l10n.rpMoneyReceivedHint,
        ),
        RpKpi(
          label: l10n.rpCancelledOrders,
          value: rpMoney(s.n('cancelledAmount')),
          hint: l10n.rpOrdersCount(s.i('cancelledOrders')),
        ),
        RpKpi(
          label: l10n.rpOnTheHouse,
          value: rpMoney(s.n('writeOffs')),
          cur: s.n('writeOffs'),
          prev: p.n('writeOffs'),
          invert: true,
        ),
      ],
    );

    return RpBody(
      children: [
        RpPaperOnly(child: paper),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: RpHero(
                label: l10n.reportTurnover,
                value: rpMoney(s.n('revenue')),
                delta: rpDelta(s.n('revenue'), p.n('revenue')),
                // Начислено по счетам, без платы за поездку: её забирает
                // курьер. «Получено денег» рядом — про те же дни, но про
                // кассу.
                hint: l10n.salesRevenueHint,
              ),
            ),
            const SizedBox(width: AppSpace.g4),
            Expanded(
              child: RpHero(
                label: l10n.rpMoneyReceived,
                value: rpMoney(s.n('moneyIn')),
                hint: l10n.rpMoneyReceivedHint,
                color: AppColors.ok,
              ),
            ),
          ],
        ),
        // Откуда «Получено денег»: то же равенство, что написано под ним
        // словами. Возвраты стоят и тогда, когда их нет: ноль в равенстве —
        // тоже ответ.
        RpStrip(
          cells: [
            RpStripCell(label: l10n.rpPaidAtTill, value: rpMoney(s.n('paid'))),
            RpStripCell(
              op: '+',
              label: l10n.rpDebtsRepaid,
              value: rpMoney(s.n('debtsRepaid')),
              hint: l10n.rpPaymentsCount(s.i('debtsRepaidCount')),
              color: s.n('debtsRepaid') > 0 ? AppColors.ok : AppColors.ink,
            ),
            RpStripCell(
              op: '−',
              label: l10n.rpRefunds,
              value: rpMoney(refunds),
            ),
            RpStripCell(
              op: '=',
              label: l10n.rpMoneyReceived,
              value: rpMoney(s.n('moneyIn')),
              color: AppColors.ok,
            ),
          ],
        ),
        RpStrip(
          // Семь цифр в один ряд на широком экране, 5 + 2 на узком.
          minCell: 120,
          cells: [
            RpStripCell(
              label: l10n.rpOrders,
              value: '${s.i('orders')}',
              delta: rpDelta(s.n('orders'), p.n('orders')),
            ),
            RpStripCell(
              label: l10n.reportAverageCheck,
              value: rpMoney(s.n('avgCheck')),
              delta: rpDelta(s.n('avgCheck'), p.n('avgCheck')),
            ),
            RpStripCell(
              label: l10n.rpGuests,
              value: '${s.i('guests')}',
              delta: rpDelta(s.n('guests'), p.n('guests')),
            ),
            RpStripCell(
              label: l10n.reportDiscounts,
              value: rpMoney(s.n('discounts')),
              delta: rpDelta(s.n('discounts'), p.n('discounts'), invert: true),
            ),
            RpStripCell(
              label: l10n.rpOnTab,
              value: rpMoney(s.n('onTab')),
              hint: l10n.rpOrdersCount(s.i('onTabOrders')),
              color: s.n('onTab') > 0 ? AppColors.tintInk : AppColors.ink,
            ),
            RpStripCell(
              label: l10n.rpCancelledOrders,
              value: rpMoney(s.n('cancelledAmount')),
              hint: l10n.rpOrdersCount(s.i('cancelledOrders')),
              color: s.n('cancelledAmount') > 0
                  ? AppColors.tintInk
                  : AppColors.ink,
            ),
            RpStripCell(
              label: l10n.rpOnTheHouse,
              value: rpMoney(s.n('writeOffs')),
              delta: rpDelta(s.n('writeOffs'), p.n('writeOffs'), invert: true),
            ),
          ],
        ),
        // Панели — по вкладкам: на первом экране то, чем сверяют кассу, а
        // каналы, часы и дни — рядом. В дереве они лежат все и в прежнем
        // порядке — так их забирает печать.
        RpTabs(
          order: const [5, 0, 4, 2, 3, 1, 6],
          tabs: [
            // «Откуда выручка» (Расул, 17 дек 2026): те же деньги, разложенные
            // по источникам — какая станция сколько продала, сколько принесло
            // время столов и сколько пришло процентами. Бильярд считается
            // временем, а не наценкой: у Алтына это половина выручки.
            RpTabItem(
              label: l10n.rpSources,
              child: RpBody(
                children: [
                  RpPanel(
                    bare: true,
                    title: l10n.rpSources,
                    subtitle: l10n.rpSourcesHint,
                    child: RpBarList(
                      rows: [
                        for (final r in sources.l('stations'))
                          RpBar(
                            label: r.s('name') ?? l10n.rpSourceNoStation,
                            value: r.n('revenue'),
                            sub: '${r.i('lines')}',
                            color: AppColors.primary500,
                          ),
                        if (timeTotal > 0)
                          RpBar(
                            label: l10n.rpSourceTableTime,
                            value: timeTotal,
                            sub: '${sources.o('tableTime').i('sessions')}',
                            color: AppColors.feature500,
                          ),
                        if (chargeTotal > 0)
                          RpBar(
                            label: l10n.rpSourceCharges,
                            value: chargeTotal,
                            color: AppColors.info500,
                          ),
                      ],
                    ),
                  ),
                  // С каких именно процентов и скидок: сервис, VIP,
                  // персональная скидка — каждая своей строкой.
                  if (charges.isNotEmpty || discounts.isNotEmpty)
                    RpTwo(
                      left: _InnerPanel(
                        title: l10n.rpChargesByService,
                        child: RpBarList(
                          rows: [
                            for (final r in charges)
                              RpBar(
                                label: r.s('name') ?? '—',
                                value: r.n('amount'),
                                sub: '${r.i('orders')}',
                                color: AppColors.info500,
                              ),
                          ],
                        ),
                      ),
                      right: _InnerPanel(
                        title: l10n.rpDiscountsByService,
                        child: RpBarList(
                          rows: [
                            for (final r in discounts)
                              RpBar(
                                label: r.s('name') ?? '—',
                                value: r.n('amount'),
                                sub: '${r.i('orders')}',
                                color: AppColors.warning600,
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            RpTabItem(
              label: byShifts ? l10n.rpRevenueByShift : l10n.rpRevenueByDay,
              child: RpPanel(
                bare: true,
                title: byShifts ? l10n.rpRevenueByShift : l10n.rpRevenueByDay,
                child: RpColumns(
                  data: [
                    for (final r in byDay)
                      RpColumn(
                        label: byShifts
                            ? _shiftLabel(r)
                            : _dayLabel(r.s('date')),
                        value: r.n('revenue'),
                      ),
                  ],
                ),
              ),
            ),
            RpTabItem(
              label: l10n.reportGroupHours,
              child: RpPanel(
                bare: true,
                title: l10n.reportGroupHours,
                child: RpColumns(
                  height: 110,
                  data: [
                    for (var h = 0; h < 24; h++)
                      RpColumn(
                        label: h.toString().padLeft(2, '0'),
                        value: byHour[h]?.n('revenue') ?? 0,
                      ),
                  ],
                ),
              ),
            ),
            RpTabItem(
              label: l10n.reportGroupWeekdays,
              child: RpPanel(
                bare: true,
                title: l10n.reportGroupWeekdays,
                child: RpColumns(
                  height: 110,
                  data: [
                    for (var w = 1; w <= 7; w++)
                      RpColumn(
                        label: rpWeekdayShort(context, w),
                        value: byWeekday[w]?.n('revenue') ?? 0,
                      ),
                  ],
                ),
              ),
            ),
            RpTabItem(
              label: l10n.rpByChannel,
              child: RpPanel(
                bare: true,
                title: l10n.rpByChannel,
                child: RpBarList(
                  rows: [
                    for (final r in d.l('channels'))
                      RpBar(
                        label: rpChannelLabel(l10n, r.s('type')),
                        value: r.n('revenue'),
                        sub: '${r.i('orders')}',
                        color: rpChannelColor(r.s('type')),
                      ),
                  ],
                ),
              ),
            ),
            RpTabItem(
              label: paymentsTitle,
              child: RpPanel(
                bare: true,
                title: paymentsTitle,
                child: RpBarList(rows: payRows),
              ),
            ),
            RpTabItem(
              label: byShifts ? l10n.rpShiftByShift : l10n.rpDayByDay,
              child: RpPanel(
                bare: true,
                title: byShifts ? l10n.rpShiftByShift : l10n.rpDayByDay,
                child: RpTable(
                  empty: l10n.rpNoSales,
                  columns: [
                    RpCol(
                      byShifts ? l10n.rpByShiftColumn : l10n.rpDate,
                      flex: 2,
                    ),
                    RpCol(l10n.rpOrders, numeric: true),
                    RpCol(l10n.rpGuests, numeric: true),
                    RpCol(l10n.reportDiscounts, numeric: true),
                    RpCol(l10n.reportAverageCheck, numeric: true),
                    RpCol(l10n.reportTurnover, numeric: true),
                  ],
                  rows: [
                    for (final r in byDay)
                      [
                        byShifts
                            ? _shiftRowLabel(r)
                            : _dayLabel(r.s('date'), weekday: context),
                        '${r.i('orders')}',
                        '${r.i('guests')}',
                        rpMoney(r.n('discounts')),
                        rpMoney(
                          r.i('orders') == 0
                              ? 0
                              : r.n('revenue') / r.i('orders'),
                        ),
                        RpStrong(rpMoney(r.n('revenue'))),
                      ],
                  ],
                  totals: [
                    l10n.rpTotal,
                    '${rpSum(byDay, 'orders').round()}',
                    '${rpSum(byDay, 'guests').round()}',
                    rpMoney(rpSum(byDay, 'discounts')),
                    null,
                    rpMoney(rpSum(byDay, 'revenue')),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// A shift in the width of a column label: the day it opened and the hour.
  /// Two shifts of one day differ by the hour, which is the point of the
  /// panel; the day alone would print the same label twice.
  String _shiftLabel(ReportJson r) {
    final open = DateTime.tryParse(r.s('openedAt') ?? '')?.toLocal();
    if (open == null) return '';
    return '${rpDayMonth(open)}\n'
        '${open.hour.toString().padLeft(2, '0')}:'
        '${open.minute.toString().padLeft(2, '0')}';
  }

  /// The same shift in a table row, where there is room for both ends of it.
  String _shiftRowLabel(ReportJson r) {
    final open = DateTime.tryParse(r.s('openedAt') ?? '')?.toLocal();
    if (open == null) return '';
    final close = DateTime.tryParse(r.s('closedAt') ?? '')?.toLocal();
    String t(DateTime x) =>
        '${x.hour.toString().padLeft(2, '0')}:'
        '${x.minute.toString().padLeft(2, '0')}';
    final head = '${rpDayMonth(open)} ${t(open)}';
    if (close == null) return '$head → …';
    final sameDay =
        close.year == open.year &&
        close.month == open.month &&
        close.day == open.day;
    return '$head → ${sameDay ? '' : '${rpDayMonth(close)} '}${t(close)}';
  }

  String _dayLabel(String? ymd, {BuildContext? weekday}) {
    final day = rpYmd(ymd);
    if (day == null) return ymd ?? '';
    final base = rpDayMonth(day);
    return weekday == null
        ? base
        : '$base ${rpWeekdayShort(weekday, day.weekday)}';
  }
}

/// Панель внутри вкладки: заголовок есть, своей карточки нет — она уже в
/// карточке вкладок. Для печати это обычная [RpPanel].
class _InnerPanel extends StatelessWidget {
  const _InnerPanel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.g3),
          child: Text(
            title,
            style: AppStyle.body.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
        RpPanel(bare: true, title: title, child: child),
      ],
    );
  }
}

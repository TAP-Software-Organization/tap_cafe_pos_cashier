import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/report_json.dart';
import '../models/summary_report.dart';
import '../providers/language_provider.dart';
import '../providers/report_provider.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import 'reports/report_kit.dart';

/// What an owner opens the console for: what came in, when the room filled up,
/// what sold, and how long the kitchen took.
///
/// Every number on the screen is about the same window and arrives in one
/// answer, so they cannot disagree with each other halfway down the page.
class SummaryTabScreen extends StatefulWidget {
  const SummaryTabScreen({super.key});

  @override
  State<SummaryTabScreen> createState() => _SummaryTabScreenState();
}

class _SummaryTabScreenState extends State<SummaryTabScreen> {
  /// Whether the load chart is read by hour of the day or by day of the week.
  /// Both are the same window; they answer different questions about it.
  bool _byWeekday = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ReportProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final provider = context.watch<ReportProvider>();
    final report = provider.report;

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
              DsSegment<String>(
                value: provider.period,
                onChanged: (period) => provider.load(period: period),
                items: [
                  DsSegmentItem(value: 'today', label: l10n.periodToday),
                  DsSegmentItem(value: 'week', label: l10n.periodWeek),
                  DsSegmentItem(value: 'month', label: l10n.periodMonth),
                  // Everything there has ever been — the window starts at the
                  // first bill the branch ever closed, not at a round number
                  // of days back, so the dates beside it say how far that is.
                  DsSegmentItem(value: 'all', label: l10n.periodAll),
                ],
              ),
              // One flexible child, so the leftover width lands inside it and
              // the refresh button stays pinned to the right edge. With a
              // loose Flexible beside a Spacer the row split the free space
              // between them and left the unused half sitting after the
              // button, which is why it hung short of the edge.
              Expanded(
                child: report == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(left: AppSpace.s3),
                        child: Text(
                          _windowLabel(report),
                          style: AppStyle.paraSm.copyWith(
                            color: AppColors.textTertiary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
              ),
              DsButton(
                label: l10n.reportRefresh,
                icon: Icons.refresh,
                onPressed: () => provider.load(),
              ),
            ],
          ),
        ),
        Expanded(
          child: provider.isLoading && report == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: () => provider.load(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpace.s5),
                    children: [
                      if (provider.error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpace.s4),
                          child: Text(
                            provider.error!,
                            style: AppStyle.paraSm.copyWith(
                              color: AppColors.textError,
                            ),
                          ),
                        ),
                      if (report != null)
                        ..._body(context, report, provider.dashboard),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  /// The day as slots, from the first hour something happened in to the last.
  ///
  /// The server sends only the hours that had something; the quiet ones in
  /// between are drawn here, because a day with a dead afternoon should look
  /// like one rather than like two busy days side by side.
  List<_Slot> _hourSlots(List<HourlyLoad> hours) {
    if (hours.isEmpty) return const [];
    final byHour = {for (final h in hours) h.hour: h};
    return [
      for (var hour = hours.first.hour; hour <= hours.last.hour; hour++)
        _Slot(
          label: '$hour',
          orders: byHour[hour]?.orders,
          turnover: byHour[hour]?.turnover ?? 0,
        ),
    ];
  }

  /// The week as seven slots, Monday first — always seven, whatever the window
  /// holds. Over a single day six of them are empty by definition, which is
  /// itself the honest answer to which days are busy.
  List<_Slot> _weekdaySlots(BuildContext context, List<WeekdayLoad> days) {
    if (days.isEmpty) return const [];
    final l10n = l10nOf(context);
    final names = [
      l10n.weekdayMonShort,
      l10n.weekdayTueShort,
      l10n.weekdayWedShort,
      l10n.weekdayThuShort,
      l10n.weekdayFriShort,
      l10n.weekdaySatShort,
      l10n.weekdaySunShort,
    ];
    final byDay = {for (final d in days) d.weekday: d};
    return [
      for (var day = 1; day <= 7; day++)
        _Slot(
          label: names[day - 1],
          orders: byDay[day]?.orders,
          turnover: byDay[day]?.turnover ?? 0,
        ),
    ];
  }

  /// Which days the figures are about. Today and this month both end today,
  /// so without the dates the two windows read as the same answer when the
  /// month has nothing older in it.
  String _windowLabel(SummaryReport report) {
    String d(DateTime t) =>
        '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}';
    final to = '${d(report.to)}.${report.to.year}';
    return report.period == 'today' ? to : '${d(report.from)} — $to';
  }

  List<Widget> _body(
    BuildContext context,
    SummaryReport report,
    ReportJson? dashboard,
  ) {
    final l10n = l10nOf(context);
    final money = report.money;
    // «Получено денег»: what really came into the till in the window — paid
    // less refunds, plus debts paid back. Only a box from 1.1.13 on knows it;
    // an older one leaves the figure out rather than showing a nought.
    final received = dashboard?.o('kpis').o('revenue');

    return [
      Wrap(
        spacing: AppSpace.s3,
        runSpacing: AppSpace.s3,
        children: [
          // Что начислено по счетам, а не что пришло деньгами: рядом стоит
          // «Получено денег», и без подписи две цифры читаются как одна
          // ошибка. На Сводке в выручку входит и поездка — владельцу тут
          // нужен весь оборот, в отчёте «Продажи» она вычтена.
          if (received != null && received.has('value'))
            RpMoneyPair(
              revenue: RpKpi(
                inPair: true,
                label: l10n.reportTurnover,
                value: Money.format(money.turnover),
                hint: l10n.summaryTurnoverHint,
                tone: DsTone.brand,
              ),
              received: RpKpi(
                inPair: true,
                label: l10n.rpMoneyReceived,
                value: Money.format(received.n('value')),
                hint: received.n('debts') > 0
                    ? '${l10n.rpInclDebtsRepaid}: ${Money.format(received.n('debts'))}'
                    : null,
                tone: DsTone.brand,
              ),
            )
          else
            _Figure(
              label: l10n.reportTurnover,
              value: Money.format(money.turnover),
              hint: l10n.summaryTurnoverHint,
              tone: DsTone.brand,
            ),
          _Figure(label: l10n.reportOrders, value: '${money.orders}'),
          _Figure(
            label: l10n.reportAverageCheck,
            // Nothing sold is no average, not an average of nothing.
            value: money.averageCheck == null
                ? '—'
                : Money.format(money.averageCheck!),
          ),
          _Figure(
            label: l10n.reportServiceCharge,
            value: Money.format(money.serviceCharge),
          ),
          if (money.discounts > 0)
            _Figure(
              label: l10n.reportDiscounts,
              value: Money.format(money.discounts),
            ),
          if (money.writeOff > 0)
            _Figure(
              label: l10n.reportWriteOff,
              value: Money.format(money.writeOff),
              tone: DsTone.error,
            ),
          if (money.cancelledOrders > 0)
            _Figure(
              label: l10n.reportCancelled,
              value: '${money.cancelledOrders}',
              tone: DsTone.error,
            ),
        ],
      ),
      if (money.orders == 0)
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s5),
          child: Text(
            l10n.reportNothingYet,
            style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
          ),
        ),
      const SizedBox(height: AppSpace.s6),
      _Section(
        title: l10n.reportByHour,
        trailing: DsSegment<bool>(
          value: _byWeekday,
          onChanged: (value) => setState(() => _byWeekday = value),
          items: [
            DsSegmentItem(value: false, label: l10n.reportGroupHours),
            DsSegmentItem(value: true, label: l10n.reportGroupWeekdays),
          ],
        ),
        child: _LoadChart(
          slots: _byWeekday
              ? _weekdaySlots(context, report.byWeekday)
              : _hourSlots(report.byHour),
        ),
      ),
      const SizedBox(height: AppSpace.s6),
      _Section(
        title: l10n.reportTopDishes,
        child: _TopDishes(dishes: report.topDishes),
      ),
      const SizedBox(height: AppSpace.s6),
      _Section(
        title: l10n.reportKitchen,
        child: _Kitchen(kitchen: report.kitchen),
      ),
    ];
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.value,
    this.tone = DsTone.neutral,
    this.hint,
  });

  final String label;
  final String value;
  final DsTone tone;

  /// A small line under the figure: what it includes.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.backgroundTertiary,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        border: Border.all(color: AppColors.borderDefault),
        boxShadow: AppShadow.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppStyle.h4Semibold.copyWith(
              color: tone == DsTone.brand
                  ? AppColors.textBrand
                  : tone == DsTone.error
                  ? AppColors.textError
                  : AppColors.textPrimary,
            ),
          ),
          if (hint != null) ...[
            const SizedBox(height: 4),
            Text(
              hint!,
              style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;

  /// Sits on the title's line — a switch that changes how the section is read,
  /// not what window it is about.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: AppStyle.labelMd.copyWith(color: AppColors.textPrimary),
            ),
            if (trailing != null) ...[const Spacer(), trailing!],
          ],
        ),
        const SizedBox(height: AppSpace.s3),
        Container(
          padding: const EdgeInsets.all(AppSpace.s4),
          decoration: BoxDecoration(
            color: AppColors.backgroundTertiary,
            borderRadius: BorderRadius.circular(AppRadius.r12),
            border: Border.all(color: AppColors.borderDefault),
            boxShadow: AppShadow.xs,
          ),
          child: child,
        ),
      ],
    );
  }
}

/// One column of the load chart: a slot of the window, what was closed in it
/// and what it came to.
class _Slot {
  const _Slot({
    required this.label,
    required this.orders,
    required this.turnover,
  });

  final String label;

  /// Null when nothing was closed in this slot — an hour the room was empty,
  /// a weekday the window never reached.
  final int? orders;
  final double turnover;
}

/// The window as two bands sharing one axis: how many orders each slot took
/// above the hours, and what they came to below them.
///
/// Both questions used to be answered in one field — bars for orders, a line
/// for money drawn over them. Each had its own scale, so the line's height
/// meant nothing next to a bar's, and with no scale printed on either side
/// there was nothing to read it against: the line looked like marks scratched
/// across the bars. They are two charts now, one above the axis and one below,
/// and each prints its own figure over every bar. The comparison the single
/// field was for — a busy hour that took little, a quiet one that paid well —
/// is still there, read as two bars in the same column instead of a gap
/// between a bar and a line.
class _LoadChart extends StatelessWidget {
  const _LoadChart({required this.slots});

  final List<_Slot> slots;

  /// Orders get the taller band: it is the one read first, and it carries the
  /// shape of the day. Money only has to be comparable with itself.
  static const double _ordersBar = 110;
  static const double _moneyBar = 70;

  /// Room for the figure over a bar. Fixed, so the bars of both bands start
  /// from the axis at the same place in every column.
  static const double _figureBand = 18;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    if (slots.every((s) => s.orders == null)) {
      return Text(
        l10n.reportNothingYet,
        style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
      );
    }

    var maxOrders = 0;
    var maxMoney = 0.0;
    for (final s in slots) {
      if ((s.orders ?? 0) > maxOrders) maxOrders = s.orders!;
      if (s.turnover > maxMoney) maxMoney = s.turnover;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BandTitle(l10n.reportOrders),
        SizedBox(
          height: _figureBand + _ordersBar,
          child: Row(
            children: [
              for (final s in slots)
                Expanded(
                  child: _Bar(
                    figure: s.orders == null ? null : '${s.orders}',
                    height: _barHeight(
                      s.orders?.toDouble(),
                      maxOrders,
                      _ordersBar,
                    ),
                    color: AppColors.accentBrand,
                    figureBand: _figureBand,
                    downwards: false,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Container(height: 1, color: AppColors.borderDefault),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final s in slots)
              Expanded(
                child: Text(
                  s.label,
                  textAlign: TextAlign.center,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        // The currency goes in the title, not over every bar: at twenty-four
        // hours a column is about fifty pixels wide and the figure has to fit.
        _BandTitle('${l10n.reportTurnover}, ${Money.currency}'),
        SizedBox(
          height: _figureBand + _moneyBar,
          child: Row(
            children: [
              for (final s in slots)
                Expanded(
                  child: _Bar(
                    figure: s.orders == null
                        ? null
                        : s.turnover.round().toString(),
                    height: _barHeight(
                      s.orders == null ? null : s.turnover,
                      maxMoney,
                      _moneyBar,
                    ),
                    color: AppColors.textSecondary,
                    figureBand: _figureBand,
                    downwards: true,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// A slot with something in it never draws as nothing: the shortest bar is
  /// still a bar, or a quiet hour reads as a closed one. A slot with nothing
  /// gets the 2px stub `_Bar` draws for a null figure.
  static double _barHeight(double? value, num max, double maxBar) {
    if (value == null) return 0;
    if (max <= 0) return 4;
    final h = (value / max) * maxBar;
    return h < 4 ? 4 : h;
  }
}

/// Which band is which. Without it a dark bar under the axis is just a dark
/// bar.
class _BandTitle extends StatelessWidget {
  const _BandTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: Text(
        label,
        style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
      ),
    );
  }
}

/// One column of one band: the bar, and its own figure on the far side of it
/// from the axis.
///
/// `downwards` hangs the bar below the axis instead of standing it on top,
/// which is the whole trick of the two bands — the same column, read up for
/// how many and down for how much.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.figure,
    required this.height,
    required this.color,
    required this.figureBand,
    required this.downwards,
  });

  /// Null for a slot nothing was closed in: no figure, and the bar is a stub.
  final String? figure;
  final double height;
  final Color color;
  final double figureBand;
  final bool downwards;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.vertical(
      top: Radius.circular(downwards ? 0 : AppRadius.r4),
      bottom: Radius.circular(downwards ? AppRadius.r4 : 0),
    );

    final bar = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Container(
        height: figure == null ? 2 : height,
        decoration: BoxDecoration(
          color: figure == null ? AppColors.borderDefault : color,
          borderRadius: radius,
        ),
      ),
    );

    final caption = SizedBox(
      height: figureBand,
      child: figure == null
          ? null
          : Center(
              // Long takings in a narrow column shrink rather than clip:
              // a figure cut in half is worse than a small one.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  figure!,
                  maxLines: 1,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: downwards
          ? MainAxisAlignment.start
          : MainAxisAlignment.end,
      children: downwards ? [bar, caption] : [caption, bar],
    );
  }
}

class _TopDishes extends StatelessWidget {
  const _TopDishes({required this.dishes});

  final List<DishSales> dishes;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    if (dishes.isEmpty) {
      return Text(
        l10n.reportNothingYet,
        style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
      );
    }

    final lang = LanguageProvider.instance.lang;
    final best = dishes.first.quantity;

    return Column(
      children: [
        for (final dish in dishes)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s3),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    dish.nameForLang(lang),
                    style: AppStyle.labelSm.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.r4),
                    child: LinearProgressIndicator(
                      value: best == 0 ? 0 : dish.quantity / best,
                      minHeight: 8,
                      backgroundColor: AppColors.backgroundSecondary,
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.accentBrand,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.s3),
                SizedBox(
                  width: 70,
                  child: Text(
                    l10n.reportPieces(dish.quantity),
                    textAlign: TextAlign.right,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: Text(
                    Money.format(dish.turnover),
                    textAlign: TextAlign.right,
                    style: AppStyle.labelSm.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Kitchen extends StatelessWidget {
  const _Kitchen({required this.kitchen});

  final KitchenPerformance kitchen;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpace.s3,
          runSpacing: AppSpace.s3,
          children: [
            _Figure(
              label: l10n.reportCookTime,
              // A kitchen that only prints never answers, and a zero here
              // would claim it cooked instantly.
              value: kitchen.cookMinutes == null
                  ? '—'
                  : l10n.reportMinutes(kitchen.cookMinutes!),
            ),
            _Figure(label: l10n.reportCooked, value: '${kitchen.cooked}'),
            // Only when it happened. A nought here every day teaches the eye
            // to skip the row, and this figure is worth looking at.
            if (kitchen.forgotten > 0)
              _Figure(
                label: l10n.reportForgottenTickets,
                value: '${kitchen.forgotten}',
                tone: DsTone.error,
              ),
            _Figure(
              label: l10n.reportRefusals,
              value: '${kitchen.refusals}',
              tone: kitchen.refusals > 0 ? DsTone.error : DsTone.neutral,
            ),
          ],
        ),
        if (kitchen.cooked == 0) ...[
          const SizedBox(height: AppSpace.s3),
          Text(
            l10n.reportNoScreenKitchen,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ] else if (kitchen.forgotten > 0) ...[
          const SizedBox(height: AppSpace.s3),
          Text(
            l10n.reportForgottenHint,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ],
        if (kitchen.refusalsByReason.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s3),
          Wrap(
            spacing: AppSpace.s2,
            runSpacing: AppSpace.s2,
            children: [
              for (final refusal in kitchen.refusalsByReason)
                DsBadge(
                  label:
                      '${_reasonLabel(context, refusal.reason)} · ${refusal.count}',
                  tone: DsTone.warning,
                ),
            ],
          ),
        ],
      ],
    );
  }

  String _reasonLabel(BuildContext context, String reason) {
    final l10n = l10nOf(context);
    return switch (reason) {
      'OUT_OF_STOCK' => l10n.cancelReasonOutOfStock,
      'QUALITY' => l10n.cancelReasonQuality,
      'GUEST_CHANGED_MIND' => l10n.cancelReasonGuestChangedMind,
      'TOO_SLOW' => l10n.cancelReasonTooSlow,
      'WRONG_ITEM' => l10n.cancelReasonWrongItem,
      _ => l10n.cancelReasonOther,
    };
  }
}

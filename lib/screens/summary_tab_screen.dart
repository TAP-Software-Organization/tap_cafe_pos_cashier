import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/summary_report.dart';
import '../providers/language_provider.dart';
import '../providers/report_provider.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';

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
                ],
              ),
              if (report != null) ...[
                const SizedBox(width: AppSpace.s3),
                Flexible(
                  child: Text(
                    _windowLabel(report),
                    style: AppStyle.paraSm.copyWith(
                      color: AppColors.textTertiary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const Spacer(),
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
                      if (report != null) ..._body(context, report),
                    ],
                  ),
                ),
        ),
      ],
    );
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

  List<Widget> _body(BuildContext context, SummaryReport report) {
    final l10n = l10nOf(context);
    final money = report.money;

    return [
      Wrap(
        spacing: AppSpace.s3,
        runSpacing: AppSpace.s3,
        children: [
          _Figure(
            label: l10n.reportTurnover,
            value: Money.format(money.turnover),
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
        child: _byWeekday
            ? _WeekdayChart(days: report.byWeekday)
            : _HourlyChart(hours: report.byHour),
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
  });

  final String label;
  final String value;
  final DsTone tone;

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

/// The day as bars, drawn from the hours that had something in them.
///
/// The server sends only those; the gaps are drawn here, because a day with a
/// quiet afternoon should look like a day with a quiet afternoon rather than
/// like two busy days side by side.
class _HourlyChart extends StatelessWidget {
  const _HourlyChart({required this.hours});

  final List<HourlyLoad> hours;

  @override
  Widget build(BuildContext context) {
    if (hours.isEmpty) {
      return Text(
        l10nOf(context).reportNothingYet,
        style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
      );
    }

    final byHour = {for (final h in hours) h.hour: h};
    final first = hours.first.hour;
    final last = hours.last.hour;
    final busiest = hours
        .map((h) => h.turnover)
        .reduce((a, b) => a > b ? a : b);

    return SizedBox(
      height: 180,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var hour = first; hour <= last; hour++)
            Expanded(
              child: _LoadBar(
                label: '$hour',
                orders: byHour[hour]?.orders,
                turnover: byHour[hour]?.turnover ?? 0,
                busiest: busiest,
              ),
            ),
        ],
      ),
    );
  }
}

/// The week as seven bars, Monday first.
///
/// Always seven, whatever the window holds: a week with a dead Monday should
/// show the dead Monday, and over a single day six of the seven are empty by
/// definition — which is itself the honest answer to "which days are busy".
class _WeekdayChart extends StatelessWidget {
  const _WeekdayChart({required this.days});

  final List<WeekdayLoad> days;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    if (days.isEmpty) {
      return Text(
        l10n.reportNothingYet,
        style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
      );
    }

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
    final busiest = days
        .map((d) => d.turnover)
        .reduce((a, b) => a > b ? a : b);

    return SizedBox(
      height: 180,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var day = 1; day <= 7; day++)
            Expanded(
              child: _LoadBar(
                label: names[day - 1],
                orders: byDay[day]?.orders,
                turnover: byDay[day]?.turnover ?? 0,
                busiest: busiest,
              ),
            ),
        ],
      ),
    );
  }
}

/// One column of a load chart: how many orders, how tall, and what it is.
///
/// A slot nothing happened in is drawn flat and grey rather than skipped, so a
/// quiet Tuesday looks like a quiet Tuesday and not like the week has six days.
class _LoadBar extends StatelessWidget {
  const _LoadBar({
    required this.label,
    required this.orders,
    required this.turnover,
    required this.busiest,
  });

  final String label;

  /// Null when nothing was closed in this slot.
  final int? orders;
  final double turnover;
  final double busiest;

  @override
  Widget build(BuildContext context) {
    final share = busiest == 0 ? 0.0 : turnover / busiest;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (orders != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '$orders',
                style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
              ),
            ),
          Container(
            height: (share * 120).clamp(orders == null ? 0 : 4, 120).toDouble(),
            decoration: BoxDecoration(
              color: orders == null
                  ? AppColors.borderDefault
                  : AppColors.accentBrand,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.r4),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ],
      ),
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
              value: kitchen.averageMinutes == null
                  ? '—'
                  : l10n.reportMinutes(kitchen.averageMinutes!),
            ),
            _Figure(label: l10n.reportCooked, value: '${kitchen.cooked}'),
            _Figure(
              label: l10n.reportRefusals,
              value: '${kitchen.refusals}',
              tone: kitchen.refusals > 0 ? DsTone.error : DsTone.neutral,
            ),
          ],
        ),
        if (kitchen.averageMinutes == null) ...[
          const SizedBox(height: AppSpace.s3),
          Text(
            l10n.reportNoScreenKitchen,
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
                  label: '${_reasonLabel(context, refusal.reason)} · ${refusal.count}',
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

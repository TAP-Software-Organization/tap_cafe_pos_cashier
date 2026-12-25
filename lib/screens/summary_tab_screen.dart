import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/report_json.dart';
import '../models/summary_report.dart';
import '../providers/language_provider.dart';
import '../providers/report_provider.dart';
import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import 'reports/report_glass.dart';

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

/// Что показывает карточка «Когда заполняется зал»: заказы или выручка, по
/// часам или по дням недели.
enum _Load { hours, weekdays, hoursMoney, weekdaysMoney }

class _SummaryTabScreenState extends State<SummaryTabScreen> {
  /// Whether the load chart is read by hour of the day or by day of the week.
  /// Both are the same window; they answer different questions about it.
  /// Выручка по тем же часам и дням — под «Ещё»: на макете её графика нет.
  _Load _load = _Load.hours;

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

    final g = GlassLayout.of(context);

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
                    // Период — сегментом, как на макете GlassSummary.
                    Flexible(
                      child: RgSegment<String>(
                        key: const ValueKey('summary-period'),
                        value: provider.period,
                        onChanged: (period) => provider.load(period: period),
                        items: [
                          RgPill('today', l10n.periodToday),
                          RgPill('week', l10n.periodWeek),
                          RgPill('month', l10n.periodMonth),
                          // Everything there has ever been — the window
                          // starts at the first bill the branch ever closed,
                          // not at a round number of days back, so the dates
                          // beside it say how far that is.
                          RgPill('all', l10n.periodAll),
                        ],
                      ),
                    ),
                    if (report != null) ...[
                      const SizedBox(width: 14),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 190),
                        child: RgText(
                          _windowLabel(report),
                          size: 14,
                          weight: rgW6,
                          color: AppColors.ink3,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpace.g4),
                Expanded(
                  child: provider.isLoading && report == null
                      ? const Center(child: CircularProgressIndicator())
                      : LayoutBuilder(
                          builder: (context, box) => RgViewport(
                            height: box.maxHeight,
                            child: RefreshIndicator(
                              onRefresh: () => provider.load(),
                              child: SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: RgFill(
                                  minFill: 330,
                                  children: [
                                    if (provider.error != null)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpace.g5,
                                        ),
                                        child: Text(
                                          provider.error!,
                                          style: AppStyle.label.copyWith(
                                            color: AppColors.tintInk,
                                          ),
                                        ),
                                      ),
                                    if (report != null)
                                      ..._body(
                                        context,
                                        report,
                                        provider.dashboard,
                                      )
                                    else
                                      const SizedBox.shrink(),
                                  ],
                                ),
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
                GlassActionTile.wide(
                  label: l10n.reportRefresh,
                  icon: Icons.swap_vert,
                  onPressed: () => provider.load(),
                ),
              ],
            ),
          ),
        ],
      ),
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

  /// Карточки сводки сверху вниз; последняя — график с блюдами и строка
  /// кухни под ними — тянется до низа экрана ([RgFill]).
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

    final byWeekday = _load == _Load.weekdays || _load == _Load.weekdaysMoney;
    final byMoney = _load == _Load.hoursMoney || _load == _Load.weekdaysMoney;
    final slots = byWeekday
        ? _weekdaySlots(context, report.byWeekday)
        : _hourSlots(report.byHour);

    final narrowChart = GlassLayout.of(context).narrow;
    final Widget titleRow = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: RgText(l10n.reportByHour, size: 16, weight: rgW8, lh: 20),
        ),
        const SizedBox(width: 10),
        RgText(
          // The currency goes in the title, not over every bar.
          byMoney
              ? '${l10n.reportTurnover}, ${Money.currency}'
              : l10n.reportOrders,
          size: 13,
          weight: rgW6,
          color: AppColors.ink3,
        ),
      ],
    );
    final Widget loadTabs = RgPills<_Load>(
      key: const ValueKey('summary-load-tabs'),
      flat: true,
      height: 40,
      padding: 16,
      gap: 4,
      value: _load,
      onChanged: (v) => setState(() => _load = v),
      pills: [
        RgPill(_Load.hours, l10n.reportGroupHours),
        RgPill(_Load.weekdays, l10n.reportGroupWeekdays),
      ],
      // Графика выручки на макете нет; данные остались — под
      // «Ещё».
      extra: [
        RgPill(_Load.hoursMoney, l10n.repGlassRevenueByHour),
        RgPill(_Load.weekdaysMoney, l10n.repGlassRevenueByWeekday),
      ],
    );

    final chart = RgCard(
      key: const ValueKey('summary-load'),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Широкий экран — название и вкладки одной строкой, как на макете;
          // на узком вкладки уходят под название.
          if (narrowChart) ...[
            titleRow,
            const SizedBox(height: 6),
            Align(alignment: Alignment.centerLeft, child: loadTabs),
          ] else
            LayoutBuilder(
              builder: (context, box) => Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: titleRow),
                  const SizedBox(width: AppSpace.g3),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.6),
                    child: loadTabs,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: RgColumns(
              empty: l10n.reportNothingYet,
              data: [
                for (final s in slots)
                  byMoney
                      ? RgColumn(
                          s.label,
                          s.orders == null ? 0 : s.turnover,
                          text: s.orders == null
                              ? null
                              : Money.amount(s.turnover),
                        )
                      : RgColumn(
                          s.label,
                          (s.orders ?? 0).toDouble(),
                          text: s.orders == null ? null : '${s.orders}',
                        ),
              ],
            ),
          ),
        ],
      ),
    );
    final top = RgCard(
      key: const ValueKey('summary-top'),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 40,
            child: Align(
              alignment: Alignment.centerLeft,
              child: RgText(
                l10n.reportTopDishes,
                size: 16,
                weight: rgW8,
                lh: 20,
              ),
            ),
          ),
          // Строки делят высоту карточки поровну, как на макете; не входят —
          // листаются.
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: _TopDishes(dishes: report.topDishes),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    final narrow = GlassLayout.of(context).narrow;

    return [
      // Первая пара крупных чисел — «Выручка» и «Получено денег».
      RgHeroes(
        height: 150,
        children: [
          RgHero(
            label: l10n.reportTurnover,
            value: Money.format(money.turnover),
            // Что начислено по счетам, а не что пришло деньгами: рядом
            // стоит «Получено денег», и без подписи две цифры читаются как
            // одна ошибка. На Сводке в выручку входит и поездка —
            // владельцу тут нужен весь оборот, в отчёте «Продажи» она
            // вычтена.
            note: TextSpan(text: l10n.summaryTurnoverHint),
          ),
          if (received != null && received.has('value'))
            RgHero(
              label: l10n.rpMoneyReceived,
              value: Money.format(received.n('value')),
              color: AppColors.ok,
              note: received.n('debts') > 0
                  ? TextSpan(
                      text:
                          '${l10n.rpInclDebtsRepaid}: '
                          '${Money.format(received.n('debts'))}',
                    )
                  : null,
            ),
        ],
      ),
      () {
        final stats = [
          RgStat(label: l10n.reportOrders, value: '${money.orders}'),
          RgStat(
            label: l10n.reportAverageCheck,
            // Nothing sold is no average, not an average of nothing.
            value: money.averageCheck == null
                ? '—'
                : Money.format(money.averageCheck!),
          ),
          RgStat(
            label: l10n.reportServiceCharge,
            value: Money.format(money.serviceCharge),
          ),
          if (money.discounts > 0)
            RgStat(
              label: l10n.reportDiscounts,
              value: Money.format(money.discounts),
            ),
          if (money.writeOff > 0)
            RgStat(
              label: l10n.reportWriteOff,
              value: Money.format(money.writeOff),
              color: AppColors.tintInk,
            ),
          if (money.cancelledOrders > 0)
            RgStat(
              label: l10n.reportCancelled,
              value: '${money.cancelledOrders}',
              color: AppColors.tintInk,
            ),
        ];
        return RgStats(
          key: const ValueKey('summary-stats'),
          // На узком экране ячейке — ширина по её подписи и числу: поровну
          // «Отменённых заказов» в свою шестую часть не входит.
          flex: GlassLayout.of(context).narrow
              ? [
                  for (final s in stats)
                    [
                      s.label.length * 10,
                      s.value.length * 15,
                      60,
                    ].reduce((a, b) => a > b ? a : b),
                ]
              : null,
          children: stats,
        );
      }(),
      if (money.orders == 0)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.g5),
          child: Text(
            l10n.reportNothingYet,
            style: AppStyle.label.copyWith(color: AppColors.ink2),
          ),
        ),
      // Загрузка зала слева, блюда справа, под ними «Кухня» одной строкой —
      // всё до низа экрана, как на макете.
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: chart),
                const SizedBox(width: AppSpace.g4),
                SizedBox(width: narrow ? 290 : 392, child: top),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.g4),
          _Kitchen(kitchen: report.kitchen),
        ],
      ),
    ];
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

class _TopDishes extends StatelessWidget {
  const _TopDishes({required this.dishes});

  final List<DishSales> dishes;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    if (dishes.isEmpty) {
      return Text(
        l10n.reportNothingYet,
        style: AppStyle.label.copyWith(color: AppColors.ink3),
      );
    }

    final lang = LanguageProvider.instance.lang;
    final best = dishes.first.quantity;

    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        for (final dish in dishes)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.g2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      // Название, которое не вошло, — целиком в подсказке
                      // по касанию: «Шашлык из ба…» блюда не называет.
                      child: Tooltip(
                        message: dish.nameForLang(lang),
                        triggerMode: TooltipTriggerMode.tap,
                        child: Text(
                          dish.nameForLang(lang),
                          style: AppStyle.body.copyWith(color: AppColors.ink),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.g3),
                    Text(
                      l10n.reportPieces(dish.quantity),
                      maxLines: 1,
                      style: AppStyle.caption.copyWith(color: AppColors.ink3),
                    ),
                    const SizedBox(width: AppSpace.g5),
                    Text(
                      Money.format(dish.turnover),
                      maxLines: 1,
                      style: AppStyle.body.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: best == 0 ? 0 : dish.quantity / best,
                    minHeight: 6,
                    backgroundColor: AppColors.soft2,
                    valueColor: const AlwaysStoppedAnimation(AppColors.time),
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

    Widget inline(String label, String value, {Color? color}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: RgText(label, size: 13, weight: rgW6, color: AppColors.ink3),
        ),
        const SizedBox(width: 8),
        RgText(value, size: 16, weight: rgW8, color: color ?? AppColors.ink),
      ],
    );
    final hint = kitchen.cooked == 0
        ? l10n.reportNoScreenKitchen
        : kitchen.forgotten > 0
        ? l10n.reportForgottenHint
        : null;

    // Макет: «Кухня» одной строкой 56 px — слово, три числа в строку и
    // причины отказов метками справа. Пояснение, когда оно есть, — второй
    // строкой той же карточки.
    return RgCard(
      key: const ValueKey('summary-kitchen'),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 26,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      RgText(l10n.reportKitchen, size: 16, weight: rgW8),
                      inline(
                        l10n.reportCookTime,
                        // A kitchen that only prints never answers, and a
                        // zero here would claim it cooked instantly.
                        kitchen.cookMinutes == null
                            ? '—'
                            : l10n.reportMinutes(kitchen.cookMinutes!),
                      ),
                      inline(l10n.reportCooked, '${kitchen.cooked}'),
                      // Only when it happened. A nought here every day
                      // teaches the eye to skip the row, and this figure is
                      // worth looking at.
                      if (kitchen.forgotten > 0)
                        inline(
                          l10n.reportForgottenTickets,
                          '${kitchen.forgotten}',
                          color: AppColors.tintInk,
                        ),
                      inline(
                        l10n.reportRefusals,
                        '${kitchen.refusals}',
                        color: kitchen.refusals > 0 ? AppColors.tintInk : null,
                      ),
                    ],
                  ),
                ),
                if (kitchen.refusalsByReason.isNotEmpty) ...[
                  const SizedBox(width: AppSpace.g4),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: GlassLayout.of(context).narrow ? 280 : 440,
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final refusal in kitchen.refusalsByReason)
                          GlassChip(
                            label:
                                '${_reasonLabel(context, refusal.reason)} · ${refusal.count}',
                            kind: GlassChipKind.wait,
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            if (hint != null) ...[
              const SizedBox(height: 4),
              RgText(
                hint,
                size: 13,
                weight: rgW6,
                color: AppColors.ink3,
                maxLines: 2,
              ),
            ],
          ],
        ),
      ),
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

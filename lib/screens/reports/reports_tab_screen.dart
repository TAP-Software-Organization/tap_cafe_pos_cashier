import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_period.dart';
import '../../printing/paper.dart';
import '../../printing/paper_preview.dart';
import '../../printing/report_paper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/setup_provider.dart';
import '../../services/reports_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'cancellations_report.dart';
import 'debts_report.dart';
import 'delivery_report.dart';
import 'dishes_report.dart';
import 'journal_report.dart';
import 'sales_report.dart';
import 'shift_cash_report.dart';
import 'staff_report.dart';
import 'stock_report.dart';
import 'table_time_report.dart';

/// The sections of the «Отчёты» tab, in the cabinet's order.
enum ReportSection {
  sales,
  cash,
  dishes,
  tableTime,
  staff,
  cancellations,
  journal,
  debts,
  delivery,
  stock,
}

/// «Отчёты»: every report of the cloud cabinet, read from the box — so the
/// cafe has them with the internet down (Rasul, 8 Dec 2026: «добавь все
/// отчеты которые в онлайн админке в локальную кассу»). The box (1.1.13 on)
/// answers the same JSON the cabinet reads; an older box answers 404, and the
/// report says to update it.
///
/// [showSales] opens the reports guarded by `reports.view`, [showStock] the
/// stock ones (`stock.view` / `stock.manage` / `menu.manage`) — the box
/// checks the same rights.
class ReportsTabScreen extends StatefulWidget {
  const ReportsTabScreen({
    super.key,
    this.api,
    this.showSales = true,
    this.showStock = true,
    this.showTableTime = false,
    this.now,
    this.initialPeriod,
  });

  final ReportsApiService? api;
  final bool showSales;
  final bool showStock;

  /// Продаёт ли кафе время столов. Нет — отчёта по ним в списке нет: он
  /// показывал бы пустую таблицу любому кафе без бильярда.
  final bool showTableTime;

  /// Today, for tests; the till's clock otherwise.
  final DateTime? now;

  /// The period to open on, for tests; today otherwise.
  final ReportPeriod? initialPeriod;

  @override
  State<ReportsTabScreen> createState() => _ReportsTabScreenState();
}

class _ReportsTabScreenState extends State<ReportsTabScreen> {
  late final ReportsApiService _api = widget.api ?? ReportsApiService();
  late ReportPeriod _period =
      widget.initialPeriod ??
      ReportPeriod.preset(ReportPreset.today, now: widget.now);
  ReportSection? _section;

  @override
  void initState() {
    super.initState();
    _api.hoursSupported.addListener(_onHoursSupport);
  }

  @override
  void dispose() {
    _api.hoursSupported.removeListener(_onHoursSupport);
    super.dispose();
  }

  /// A box older than 1.1.16 ignores hours: drop them and show whole days,
  /// and the «Часы» button says to update the box.
  void _onHoursSupport() {
    if (!mounted) return;
    setState(() {
      if (_api.hoursSupported.value == false && _period.hours != null) {
        _period = _period.withHours(null);
      }
    });
  }

  /// Bumped by «Обновить»: part of every report's reload key.
  int _refresh = 0;

  /// Откуда печать забирает отчёт. Ставится при каждой перерисовке тела:
  /// переключили раздел — и печатается уже новый.
  BuildContext? _bodyContext;

  List<ReportSection> get _sections => [
    if (widget.showSales) ...[
      ReportSection.sales,
      ReportSection.cash,
      ReportSection.dishes,
      if (widget.showTableTime) ReportSection.tableTime,
      ReportSection.staff,
      ReportSection.cancellations,
      ReportSection.journal,
      ReportSection.debts,
      ReportSection.delivery,
    ],
    if (widget.showStock) ReportSection.stock,
  ];

  /// Отчёт на бумагу — тот самый, что сейчас на экране.
  ///
  /// Печатаем видимое, а не запрашиваем заново: кассир смотрит на цифры и
  /// хочет их же на листе. Отчёт, который ещё грузится, печатать нечем —
  /// говорим об этом, а не выдаём пустой лист (Расул, 21 дек 2026).
  Future<void> _print(String title, bool usesPeriod) async {
    final l10n = l10nOfRead(context);
    final body = _bodyContext;
    final blocks = body == null || !body.mounted
        ? const <PaperBlock>[]
        : harvestPaper(body);
    if (blocks.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.reportPrintNothing)));
      return;
    }

    final String cafe = context.read<SetupProvider>().branchName ?? '';
    final who = context.read<AuthProvider>().user?.username;
    final lang = context.read<LanguageProvider>().lang;
    final period = usesPeriod ? _periodLabel(l10n) : l10n.rpDebtsPeriodNote;
    final paper = await Paper.load();
    if (!mounted) return;

    await showPaperPreview(
      context,
      title: title,
      fileName: 'otchet.pdf',
      document: () => reportPdf(
        paper: paper,
        title: title,
        cafe: cafe,
        blocks: blocks,
        period: period,
        printedBy: who,
        locale: lang,
      ),
    );
  }

  String _label(AppLocalizations l10n, ReportSection s) => switch (s) {
    ReportSection.tableTime => l10n.ttTab,
    ReportSection.sales => l10n.rpSales,
    ReportSection.cash => l10n.rpShiftCash,
    ReportSection.dishes => l10n.rpDishes,
    ReportSection.staff => l10n.staff,
    ReportSection.cancellations => l10n.rpCancellationsTab,
    ReportSection.journal => l10n.rpJournal,
    ReportSection.debts => l10n.debtsTab,
    ReportSection.delivery => l10n.rpDelivery,
    ReportSection.stock => l10n.stockTab,
  };

  Future<void> _pickRange() async {
    final now = widget.now ?? DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: DateTimeRange(start: _period.from, end: _period.to),
    );
    if (picked == null || !mounted) return;
    setState(
      () => _period = ReportPeriod.custom(
        picked.start,
        picked.end,
        hours: _period.hours,
      ),
    );
  }

  /// «Всё время»: the window opens at the day the cafe closed its first bill,
  /// which only the box knows. Until it answers the screen already shows the
  /// longest window a report reaches, so the figures on screen are never a
  /// different period than the button says; the answer then moves the start
  /// back to the real first day.
  Future<void> _pickAllTime() async {
    setState(
      () => _period = ReportPeriod.preset(
        ReportPreset.all,
        now: widget.now,
        hours: _period.hours,
      ),
    );
    final DateTime first;
    try {
      first = await _api.firstDay();
    } catch (_) {
      // No answer — keep the longest window rather than an error: it holds
      // every bill of all but the oldest cafes.
      return;
    }
    if (!mounted || _period.preset != ReportPreset.all) return;
    setState(
      () => _period = ReportPeriod.allTime(
        first,
        now: widget.now,
        hours: _period.hours,
      ),
    );
  }

  Future<void> _pickHours() async {
    final choice = await showDialog<_HoursChoice>(
      context: context,
      builder: (_) => _HoursDialog(period: _period),
    );
    if (choice == null || !mounted) return;
    setState(() => _period = _period.withHours(choice.hours));
  }

  /// The period line: the dates, and daily hours as «18:00–23:00 каждый день».
  String _periodLabel(AppLocalizations l10n) {
    final h = _period.hours;
    if (h == null || h.mode == ReportTimeMode.span) return _period.label;
    return '${_period.label} · ${h.label} ${l10n.rpHoursEveryDay}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final sections = _sections;
    if (sections.isEmpty) {
      return Center(child: Text(l10n.rpNoRights));
    }
    final section = sections.contains(_section) ? _section! : sections.first;
    final reloadKey = Object.hash(_period, _refresh);
    // A debt is a balance, not a sale of the period.
    final usesPeriod = section != ReportSection.debts;

    final body = switch (section) {
      ReportSection.sales => SalesReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.cash => ShiftCashReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.dishes => DishesReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.staff => StaffReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.cancellations => CancellationsReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.journal => JournalReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.tableTime => TableTimeReportView(
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.debts => DebtsReport(api: _api, reloadKey: _refresh),
      ReportSection.delivery => DeliveryReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
      ReportSection.stock => StockReport(
        api: _api,
        period: _period,
        reloadKey: reloadKey,
      ),
    };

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: DsSegment<ReportSection>(
                  value: section,
                  onChanged: (s) => setState(() => _section = s),
                  items: [
                    for (final s in sections)
                      DsSegmentItem(value: s, label: _label(l10n, s)),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s3),
              Row(
                children: [
                  if (usesPeriod)
                    // The buttons get the lion's share of the row: six of them
                    // now, and they are what the screen is driven by. The
                    // dates beside them are a label — it shortens with an
                    // ellipsis, while a period button scrolled out of sight
                    // looks like it is not there at all.
                    Flexible(
                      flex: 5,
                      child: DsSegment<ReportPreset>(
                        compact: true,
                        value: _period.preset,
                        onChanged: (p) {
                          if (p == ReportPreset.custom) {
                            _pickRange();
                          } else if (p == ReportPreset.all) {
                            _pickAllTime();
                          } else {
                            setState(
                              () => _period = ReportPeriod.preset(
                                p,
                                now: widget.now,
                                hours: _period.hours,
                              ),
                            );
                          }
                        },
                        items: [
                          DsSegmentItem(
                            value: ReportPreset.today,
                            label: l10n.periodToday,
                          ),
                          DsSegmentItem(
                            value: ReportPreset.yesterday,
                            label: l10n.rpYesterday,
                          ),
                          DsSegmentItem(
                            value: ReportPreset.week,
                            label: l10n.rp7Days,
                          ),
                          DsSegmentItem(
                            value: ReportPreset.month,
                            label: l10n.rp30Days,
                          ),
                          DsSegmentItem(
                            value: ReportPreset.all,
                            label: l10n.periodAll,
                          ),
                          DsSegmentItem(
                            value: ReportPreset.custom,
                            label: l10n.rpCustomPeriod,
                          ),
                        ],
                      ),
                    ),
                  if (usesPeriod)
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpace.s2),
                      child: ValueListenableBuilder<bool?>(
                        valueListenable: _api.hoursSupported,
                        builder: (context, supported, _) => DsButton(
                          key: const ValueKey('report-hours'),
                          size: DsButtonSize.sm,
                          variant: _period.hours != null
                              ? DsButtonVariant.primary
                              : DsButtonVariant.stroke,
                          icon: Icons.schedule,
                          label: supported == false
                              ? l10n.rpHoursNeedBox
                              : _period.hours?.label ?? l10n.rpHours,
                          onPressed: supported == false ? null : _pickHours,
                        ),
                      ),
                    ),
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppSpace.s3),
                      child: Text(
                        usesPeriod
                            ? _periodLabel(l10n)
                            : l10n.rpDebtsPeriodNote,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.paraSm.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                  ),
                  // Печать рядом с обновлением: оба про то, что сейчас на
                  // экране, и оба нужны, когда отчёт уже посмотрели.
                  DsButton(
                    label: l10n.reportPrint,
                    icon: Icons.print_outlined,
                    onPressed: () => _print(_label(l10n, section), usesPeriod),
                  ),
                  const SizedBox(width: AppSpace.s2),
                  DsButton(
                    label: l10n.reportRefresh,
                    icon: Icons.refresh,
                    onPressed: () => setState(() => _refresh++),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.s5),
            // Ключ — чтобы печать нашла именно отчёт, а не всю вкладку с
            // кнопками и выбором периода.
            child: KeyedSubtree(
              key: ValueKey(section),
              child: Builder(
                builder: (context) {
                  _bodyContext = context;
                  return body;
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// What the hours dialog decided; [hours] null — whole days.
class _HoursChoice {
  const _HoursChoice(this.hours);
  final ReportHours? hours;
}

/// «Часы»: every day or start to end, and the two times.
class _HoursDialog extends StatefulWidget {
  const _HoursDialog({required this.period});

  final ReportPeriod period;

  @override
  State<_HoursDialog> createState() => _HoursDialogState();
}

class _HoursDialogState extends State<_HoursDialog> {
  late ReportHours _hours =
      widget.period.hours ?? const ReportHours(18 * 60, 23 * 60);

  Future<void> _time(bool start) async {
    final min = start ? _hours.fromMin : _hours.toMin;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: min ~/ 60, minute: min % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    final m = picked.hour * 60 + picked.minute;
    setState(
      () => _hours = start
          ? _hours.copyWith(fromMin: m)
          : _hours.copyWith(toMin: m),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final backwards = widget.period.withHours(_hours).hoursBackwards;
    return AlertDialog(
      title: Text(l10n.rpHours),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DsSegment<ReportTimeMode>(
              value: _hours.mode,
              onChanged: (m) =>
                  setState(() => _hours = _hours.copyWith(mode: m)),
              items: [
                DsSegmentItem(
                  value: ReportTimeMode.daily,
                  label: l10n.rpHoursModeDaily,
                ),
                DsSegmentItem(
                  value: ReportTimeMode.span,
                  label: l10n.rpHoursModeSpan,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            Row(
              children: [
                Expanded(
                  child: DsButton(
                    key: const ValueKey('report-hours-from'),
                    label: '${l10n.rpHoursFrom} ${_hours.from}',
                    icon: Icons.schedule,
                    onPressed: () => _time(true),
                  ),
                ),
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: DsButton(
                    key: const ValueKey('report-hours-to'),
                    label: '${l10n.rpHoursTo} ${_hours.toLabel}',
                    icon: Icons.schedule,
                    onPressed: () => _time(false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s3),
            Text(
              l10n.rpHoursHint,
              style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
            ),
            if (backwards) ...[
              const SizedBox(height: AppSpace.s2),
              Text(
                l10n.rpHoursBackwards,
                style: AppStyle.paraSm.copyWith(color: AppColors.textError),
              ),
            ],
          ],
        ),
      ),
      actions: [
        DsButton(
          label: l10n.rpHoursAllDay,
          variant: DsButtonVariant.ghost,
          onPressed: () => Navigator.of(context).pop(const _HoursChoice(null)),
        ),
        DsButton.primary(
          key: const ValueKey('report-hours-apply'),
          label: l10n.rpHoursApply,
          onPressed: backwards
              ? null
              : () => Navigator.of(context).pop(_HoursChoice(_hours)),
        ),
      ],
    );
  }
}

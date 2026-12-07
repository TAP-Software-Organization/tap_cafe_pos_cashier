import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_period.dart';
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
import 'staff_report.dart';
import 'stock_report.dart';

/// The sections of the «Отчёты» tab, in the cabinet's order.
enum ReportSection {
  sales,
  dishes,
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
    this.now,
  });

  final ReportsApiService? api;
  final bool showSales;
  final bool showStock;

  /// Today, for tests; the till's clock otherwise.
  final DateTime? now;

  @override
  State<ReportsTabScreen> createState() => _ReportsTabScreenState();
}

class _ReportsTabScreenState extends State<ReportsTabScreen> {
  late final ReportsApiService _api = widget.api ?? ReportsApiService();
  late ReportPeriod _period = ReportPeriod.preset(
    ReportPreset.today,
    now: widget.now,
  );
  ReportSection? _section;

  /// Bumped by «Обновить»: part of every report's reload key.
  int _refresh = 0;

  List<ReportSection> get _sections => [
    if (widget.showSales) ...[
      ReportSection.sales,
      ReportSection.dishes,
      ReportSection.staff,
      ReportSection.cancellations,
      ReportSection.journal,
      ReportSection.debts,
      ReportSection.delivery,
    ],
    if (widget.showStock) ReportSection.stock,
  ];

  String _label(AppLocalizations l10n, ReportSection s) => switch (s) {
    ReportSection.sales => l10n.rpSales,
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
    setState(() => _period = ReportPeriod.custom(picked.start, picked.end));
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
                    Flexible(
                      child: DsSegment<ReportPreset>(
                        compact: true,
                        value: _period.preset,
                        onChanged: (p) {
                          if (p == ReportPreset.custom) {
                            _pickRange();
                          } else {
                            setState(
                              () => _period = ReportPeriod.preset(
                                p,
                                now: widget.now,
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
                            value: ReportPreset.custom,
                            label: l10n.rpCustomPeriod,
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppSpace.s3),
                      child: Text(
                        usesPeriod ? _period.label : l10n.rpDebtsPeriodNote,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.paraSm.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                  ),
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
            child: KeyedSubtree(key: ValueKey(section), child: body),
          ),
        ),
      ],
    );
  }
}

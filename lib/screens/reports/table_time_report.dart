import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_period.dart';
import '../../models/table_time.dart';
import '../../services/table_time_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/table_time_format.dart';
import '../../utils/tokens.dart';

/// «Время столов» в отчётах: часы занятости и выручка на стол.
///
/// Главный отчёт бильярдной. По нему видно, какие столы кормят, а какие
/// стоят, и стоит ли двигать цену вечера. Выручка делится на время и еду —
/// без этого владелец не поймёт, на чём зарабатывает заведение.
///
/// Жил в своей вкладке и считал период по-своему — «сегодня, неделя, месяц».
/// Теперь это отчёт среди отчётов и берёт период оттуда же, откуда берут
/// продажи и смены: владелец, сверяющий вечер пятницы, выбирает дни один раз
/// на всю вкладку.
class TableTimeReportView extends StatefulWidget {
  const TableTimeReportView({
    super.key,
    required this.period,
    required this.reloadKey,
    this.api,
  });

  final ReportPeriod period;
  final Object reloadKey;
  final TableTimeApiService? api;

  @override
  State<TableTimeReportView> createState() => _TableTimeReportViewState();
}

class _TableTimeReportViewState extends State<TableTimeReportView> {
  late final TableTimeApiService _api =
      widget.api ?? TableTimeApiService.instance;
  TableTimeReport? _report;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(TableTimeReportView old) {
    super.didUpdateWidget(old);
    if (old.period != widget.period || old.reloadKey != widget.reloadKey) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final q = widget.period.instantQuery;
      final report = await _api.report(
        from: DateTime.parse(q['from']!),
        to: DateTime.parse(q['to']!),
      );
      if (!mounted) return;
      setState(() {
        _report = report;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final report = _report;
    // Пустые столы вниз: сверху те, что приносят деньги.
    final rows = (report?.rows ?? const <TableTimeReportRow>[]).toList()
      ..sort((a, b) => b.revenue.compareTo(a.revenue));

    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Text(
        _error!,
        style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
      );
    }
    if (report == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _Total(
                label: l10n.ttReportTime,
                value: Money.format(report.timeRevenue),
              ),
            ),
            Expanded(
              child: _Total(
                label: l10n.ttReportFood,
                value: Money.format(report.foodRevenue),
              ),
            ),
            Expanded(
              child: _Total(
                label: l10n.ttReportTotal,
                value: Money.format(report.revenue),
              ),
            ),
            Expanded(
              child: _Total(
                label: l10n.ttReportHours,
                value: humanMinutes(l10n, report.minutes),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s2),
            child: Material(
              color: AppColors.backgroundSecondary,
              borderRadius: BorderRadius.circular(AppRadius.r12),
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.s4),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${row.hallName} · ${row.tableName}',
                            style: AppStyle.b1Medium,
                          ),
                          Text(
                            [
                              l10n.ttReportSessionsN(row.sessions),
                              humanMinutes(l10n, row.minutes),
                              l10n.ttReportOccupancyN(row.occupancy),
                            ].join(' · '),
                            style: AppStyle.paraXs.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            Money.format(row.revenue),
                            style: AppStyle.labelLg,
                          ),
                          Text(
                            '${l10n.ttReportTime}: ${Money.format(row.timeRevenue)}'
                            ' · '
                            '${l10n.ttReportFood}: ${Money.format(row.foodRevenue)}',
                            style: AppStyle.paraXs.copyWith(
                              color: AppColors.textTertiary,
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
      ),
      Text(value, style: AppStyle.h4Semibold),
    ],
  );
}

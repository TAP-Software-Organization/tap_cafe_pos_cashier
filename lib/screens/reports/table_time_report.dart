import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_period.dart';
import '../../models/table_time.dart';
import '../../services/table_time_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/table_time_format.dart';
import '../../widgets/ds/ds.dart';
import 'report_kit.dart';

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

    final share = report.revenue == 0
        ? null
        : (report.timeRevenue / report.revenue * 100).toStringAsFixed(0);

    // Отчёт выглядит как остальные: те же карточки с тоном, та же панель и
    // та же таблица. Раньше экран был писан отдельно и оттого серый —
    // сводка без выделений, а столы простым списком (Расул, 17 дек 2026).
    return RpBody(
      children: [
        RpKpiGrid(
          children: [
            RpKpi(
              label: l10n.ttReportTotal,
              value: rpMoney(report.revenue),
              tone: DsTone.brand,
            ),
            RpKpi(
              label: l10n.ttReportTime,
              value: rpMoney(report.timeRevenue),
              hint: share == null ? null : l10n.ttReportShareOfTime(share),
            ),
            RpKpi(
              label: l10n.ttReportFood,
              value: rpMoney(report.foodRevenue),
            ),
            RpKpi(
              label: l10n.ttReportHours,
              value: humanMinutes(l10n, report.minutes),
              hint: l10n.ttReportSessionsN(
                rows.fold<int>(0, (sum, r) => sum + r.sessions),
              ),
            ),
          ],
        ),
        RpPanel(
          title: l10n.ttReportByTable,
          child: RpBarList(
            empty: l10n.ttReportEmpty,
            rows: [
              for (final row in rows)
                RpBar(
                  label: '${row.hallName} · ${row.tableName}',
                  value: row.revenue,
                  sub: humanMinutes(l10n, row.minutes),
                  color: AppColors.primary500,
                ),
            ],
          ),
        ),
        RpPanel(
          title: l10n.ttReportTables,
          child: RpTable(
            empty: l10n.ttReportEmpty,
            columns: [
              RpCol(l10n.ttReportTable, flex: 4),
              RpCol(l10n.ttReportSessions, numeric: true),
              RpCol(l10n.ttReportHours, numeric: true),
              RpCol(l10n.ttReportOccupancy, numeric: true),
              RpCol(l10n.ttReportTime, numeric: true),
              RpCol(l10n.ttReportFood, numeric: true),
              RpCol(l10n.ttReportTotal, numeric: true),
            ],
            rows: [
              for (final row in rows)
                [
                  RpTwoLine(row.tableName, row.hallName, bold: true),
                  '${row.sessions}',
                  humanMinutes(l10n, row.minutes),
                  '${row.occupancy}%',
                  rpMoney(row.timeRevenue),
                  rpMoney(row.foodRevenue),
                  RpStrong(rpMoney(row.revenue)),
                ],
            ],
            totals: [
              l10n.rpTotal,
              '${rows.fold<int>(0, (sum, r) => sum + r.sessions)}',
              humanMinutes(l10n, report.minutes),
              null,
              rpMoney(report.timeRevenue),
              rpMoney(report.foodRevenue),
              rpMoney(report.revenue),
            ],
          ),
        ),
      ],
    );
  }
}

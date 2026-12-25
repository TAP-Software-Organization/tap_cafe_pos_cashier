import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_period.dart';
import '../../models/table_time.dart';
import '../../services/table_time_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/table_time_format.dart';
import '../../widgets/ds/ds.dart';
import 'report_glass.dart';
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
      return RgText(
        _error!,
        weight: rgW6,
        color: AppColors.tintInk,
        maxLines: 4,
      );
    }
    if (report == null) return const SizedBox.shrink();

    final share = report.revenue == 0
        ? null
        : (report.timeRevenue / report.revenue * 100).toStringAsFixed(0);

    // Отчёт выглядит как остальные: те же карточки с тоном, та же панель и
    // та же таблица. Раньше экран был писан отдельно и оттого серый —
    // сводка без выделений, а столы простым списком (Расул, 17 дек 2026).
    final sessions = rows.fold<int>(0, (sum, r) => sum + r.sessions);
    final top = rows.fold<double>(0, (m, r) => r.revenue > m ? r.revenue : m);
    Widget n(String text, TableTimeReportRow r, {bool strong = false}) => RgNum(
      text,
      weight: strong ? rgW8 : rgW7,
      color: r.revenue == 0 ? AppColors.ink3 : AppColors.ink,
    );
    Widget sum(String text) => RgNum(text, weight: rgW8);

    return RgFill(
      children: [
        // Прежний экран — листу: четыре цифры, полоски и таблица.
        RpPaperOnly(
          child: RpBody(
            children: [
              RpKpiGrid(
                children: [
                  RpKpi(
                    label: l10n.ttReportTotal,
                    value: rpPaperMoney(report.revenue),
                    tone: DsTone.brand,
                  ),
                  RpKpi(
                    label: l10n.ttReportTime,
                    value: rpPaperMoney(report.timeRevenue),
                    hint: share == null
                        ? null
                        : l10n.ttReportShareOfTime(share),
                  ),
                  RpKpi(
                    label: l10n.ttReportFood,
                    value: rpPaperMoney(report.foodRevenue),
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
                        rpPaperMoney(row.timeRevenue),
                        rpPaperMoney(row.foodRevenue),
                        RpStrong(rpPaperMoney(row.revenue)),
                      ],
                  ],
                  totals: [
                    l10n.rpTotal,
                    '${rows.fold<int>(0, (sum, r) => sum + r.sessions)}',
                    humanMinutes(l10n, report.minutes),
                    null,
                    rpPaperMoney(report.timeRevenue),
                    rpPaperMoney(report.foodRevenue),
                    rpPaperMoney(report.revenue),
                  ],
                ),
              ),
            ],
          ),
        ),
        RgHeroes(
          height: 140,
          children: [
            RgHero(
              label: l10n.ttReportTotal,
              value: rpMoney(report.revenue),
              note: TextSpan(text: l10n.ttReportHint),
            ),
            RgHero(
              label: l10n.ttReportHours,
              value: humanMinutes(l10n, report.minutes),
              note: TextSpan(text: l10n.ttReportSessionsN(sessions)),
            ),
          ],
        ),
        RgStats(
          children: [
            RgStat(
              label: share == null
                  ? l10n.ttReportTime
                  : '${l10n.ttReportTime} · ${l10n.ttReportShareOfTime(share)}',
              value: rpMoney(report.timeRevenue),
            ),
            RgStat(
              label: l10n.ttReportFood,
              value: rpMoney(report.foodRevenue),
            ),
            RgStat(label: l10n.ttReportSessions, value: '$sessions'),
          ],
        ),
        RgCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: RgHead(
                  title: l10n.ttReportTables,
                  sub: l10n.repGlassTableTimeHint,
                  subRight: true,
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: RgTable(
                  empty: l10n.ttReportEmpty,
                  rowHeight: 46,
                  headHeight: 24,
                  minFlexWidth: 80,
                  columns: [
                    RgCol(l10n.ttReportTable, width: 190),
                    const RgCol(''),
                    RgCol(l10n.ttReportSessions, width: 64, right: true),
                    RgCol(l10n.ttReportHours, width: 92, right: true),
                    RgCol(l10n.ttReportOccupancy, width: 76, right: true),
                    RgCol(l10n.ttReportTime, width: 92, right: true),
                    RgCol(l10n.ttReportFood, width: 92, right: true),
                    RgCol(l10n.ttReportTotal, width: 96, right: true),
                  ],
                  rows: [
                    for (final row in rows)
                      RgRow([
                        Row(
                          children: [
                            Flexible(
                              child: RgText(
                                row.tableName,
                                weight: rgW8,
                                color: row.revenue == 0
                                    ? AppColors.ink3
                                    : AppColors.ink,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: RgText(
                                row.hallName,
                                size: 13,
                                weight: rgW6,
                                color: AppColors.ink3,
                              ),
                            ),
                          ],
                        ),
                        RgBar(
                          share: top <= 0 ? 0 : row.revenue / top,
                          height: 10,
                        ),
                        n('${row.sessions}', row),
                        n(humanMinutes(l10n, row.minutes), row),
                        n('${row.occupancy}%', row),
                        n(rpMoney(row.timeRevenue), row),
                        n(rpMoney(row.foodRevenue), row),
                        n(rpMoney(row.revenue), row, strong: true),
                      ]),
                  ],
                  total: [
                    RgText(l10n.rpTotal, weight: rgW8),
                    null,
                    sum('$sessions'),
                    sum(humanMinutes(l10n, report.minutes)),
                    null,
                    sum(rpMoney(report.timeRevenue)),
                    sum(rpMoney(report.foodRevenue)),
                    sum(rpMoney(report.revenue)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

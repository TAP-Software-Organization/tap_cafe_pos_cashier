import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/app_permissions.dart';
import '../../models/table_time.dart';
import '../../providers/auth_provider.dart';
import '../../services/table_time_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'table_time_report_sheet.dart';
import 'table_time_sheets.dart';

/// «Время столов»: бильярд и всё, что продаётся часами.
///
/// Администратор бильярдной весь вечер смотрит в этот экран: ему нужно с
/// одного взгляда видеть, какой стол играет, сколько натикало и где вот-вот
/// кончится оплаченное время. Считает всё бокс — экран тикает секундами
/// между его ответами, чтобы цифра не стояла на месте.
class TableTimeTabScreen extends StatefulWidget {
  const TableTimeTabScreen({super.key, this.api});

  final TableTimeApiService? api;

  @override
  State<TableTimeTabScreen> createState() => _TableTimeTabScreenState();
}

class _TableTimeTabScreenState extends State<TableTimeTabScreen> {
  late final TableTimeApiService _api = widget.api ?? TableTimeApiService.instance;

  List<TableTimeTile> _tiles = const [];
  bool _loading = true;
  String? _error;

  /// Когда бокс отдал эти цифры: от этой минуты экран считает сам.
  DateTime _fetchedAt = DateTime.now();
  Timer? _tick;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    // Секунда — чтобы таймер шёл, двадцать секунд — чтобы цифры не разошлись
    // с боксом: сеанс могли закрыть с другой кассы.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _poll = Timer.periodic(const Duration(seconds: 20), (_) => _load(quiet: true));
  }

  @override
  void dispose() {
    _tick?.cancel();
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) setState(() => _loading = true);
    try {
      final tiles = await _api.board();
      if (!mounted) return;
      setState(() {
        _tiles = tiles;
        _fetchedAt = DateTime.now();
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _loading = false;
      });
    }
  }

  Future<void> _openTable(TableTimeTile tile) async {
    final changed = await showDsDrawer<bool>(
      context: context,
      builder: (_) => TableTimeSheet(tile: tile, tiles: _tiles, api: _api),
    );
    if (changed ?? false) await _load();
  }

  Future<void> _openTariffs() async {
    final changed = await showDsDrawer<bool>(
      context: context,
      builder: (_) => TableTariffsSheet(api: _api),
    );
    if (changed ?? false) await _load();
  }

  Future<void> _openReport() async {
    await showDsDrawer<void>(
      context: context,
      builder: (_) => TableTimeReportSheet(api: _api),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final user = context.watch<AuthProvider>().user;
    final byHall = <String, List<TableTimeTile>>{};
    for (final tile in _tiles) {
      byHall.putIfAbsent(tile.hallName, () => []).add(tile);
    }
    final playing = _tiles.where((t) => t.playing).length;

    return Padding(
      padding: const EdgeInsets.all(AppSpace.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.ttPlayingNow(playing),
                  style: AppStyle.b1Medium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (user?.canViewReports ?? false)
                DsButton(
                  label: l10n.ttReport,
                  icon: Icons.bar_chart_outlined,
                  onPressed: _openReport,
                ),
              if (user?.canManageSettings ?? false) ...[
                const SizedBox(width: AppSpace.s3),
                DsButton.primary(
                  label: l10n.ttTariffs,
                  icon: Icons.schedule_outlined,
                  onPressed: _openTariffs,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s3),
              child: Text(
                _error!,
                style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _tiles.every((t) => !t.sellsTime && !t.playing)
                ? Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Text(
                        l10n.ttEmpty,
                        textAlign: TextAlign.center,
                        style: AppStyle.b2Regular.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      children: [
                        for (final entry in byHall.entries) ...[
                          Padding(
                            padding: const EdgeInsets.only(
                              top: AppSpace.s2,
                              bottom: AppSpace.s3,
                            ),
                            child: Text(
                              entry.key,
                              style: AppStyle.labelLg.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          GridView.extent(
                            maxCrossAxisExtent: 260,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            childAspectRatio: 1.35,
                            crossAxisSpacing: AppSpace.s3,
                            mainAxisSpacing: AppSpace.s3,
                            children: [
                              for (final tile in entry.value)
                                TableTimeCard(
                                  tile: tile,
                                  since: _fetchedAt,
                                  onTap: () => _openTable(tile),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Плитка стола: имя, бегущее время, сумма и цена часа.
class TableTimeCard extends StatelessWidget {
  const TableTimeCard({
    super.key,
    required this.tile,
    required this.since,
    required this.onTap,
  });

  final TableTimeTile tile;

  /// Минута, в которую бокс отдал цифры: секунды экран дотикивает сам.
  final DateTime since;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final session = tile.session;
    final live = liveTime(tile, since);
    final warn = session?.prepaidOver ?? false;
    final soon = (session?.prepaidWarning ?? false) && !warn;

    final Color background = !tile.playing
        ? AppColors.backgroundSecondary
        : warn
        ? AppColors.tableBusyTint
        : AppColors.tableFreeTint;
    final Color border = warn
        ? AppColors.textError
        : soon
        ? AppColors.tableBookedText
        : AppColors.borderDefault;

    // Material берёт либо радиус, либо форму — рамку несёт форма.
    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r12),
        side: BorderSide(color: border, width: warn || soon ? 2 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tile.tableName,
                      style: AppStyle.labelLg,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (tile.playing)
                    DsPill(
                      label: session!.paused ? l10n.ttPaused : l10n.ttPlaying,
                      tone: session.paused ? DsTone.warning : DsTone.success,
                    )
                  else if (!tile.sellsTime)
                    DsPill(label: l10n.ttNoTariff, tone: DsTone.neutral),
                ],
              ),
              const Spacer(),
              if (tile.playing)
                Text(
                  formatClock(live.seconds),
                  style: AppStyle.h3Semibold.copyWith(
                    color: warn ? AppColors.textError : AppColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                )
              else
                Text(
                  tile.sellsTime ? l10n.ttFree : '—',
                  style: AppStyle.labelLg.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              const SizedBox(height: 2),
              Text(
                [
                  if (tile.playing) Money.format(live.amount),
                  if (tile.pricePerHour != null)
                    l10n.ttPerHour(Money.format(tile.pricePerHour!)),
                ].join(' · '),
                style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (session != null && session.prepaidEndsAt != null)
                Text(
                  warn
                      ? l10n.ttPrepaidOver
                      : l10n.ttPrepaidLeft(
                          minutesLeft(session.prepaidEndsAt!),
                        ),
                  style: AppStyle.paraXs.copyWith(
                    color: warn
                        ? AppColors.textError
                        : AppColors.tableBookedText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Сколько натикало и на сколько — с секундами, которые прошли после ответа
/// бокса. Пауза не тикает.
({int seconds, double amount}) liveTime(TableTimeTile tile, DateTime since) {
  final session = tile.session;
  if (session == null) return (seconds: 0, amount: 0);
  final base = session.elapsedSeconds;
  if (!session.running) {
    return (seconds: base, amount: session.amount);
  }
  final extra = DateTime.now().difference(since).inSeconds.clamp(0, 24 * 3600);
  final price = tile.pricePerHour ?? 0;
  return (
    seconds: base + extra,
    amount: session.amount + price * extra / 3600,
  );
}

int minutesLeft(DateTime until) {
  final left = until.difference(DateTime.now()).inMinutes;
  return left < 0 ? 0 : left;
}

/// «1:40:05» — часы бильярдной, где спорят о минутах.
String formatClock(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}

/// «1 ч 40 мин» — так время называют в чеке и в отчёте.
String humanMinutes(AppLocalizations l10n, int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return l10n.ttMinutesShort(m);
  if (m == 0) return l10n.ttHoursShort(h);
  return '${l10n.ttHoursShort(h)} ${l10n.ttMinutesShort(m)}';
}

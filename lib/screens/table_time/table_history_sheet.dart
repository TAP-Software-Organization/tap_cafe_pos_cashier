import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/table_time.dart';
import '../../services/table_time_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/table_time_format.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';

/// Кто играл на этом столе до нынешних гостей.
///
/// Вечер бильярдной — очередь компаний на одном столе: пришли, поиграли,
/// ушли, села следующая. Итог за день на это не отвечает, а спорят всегда об
/// одном сеансе: во сколько сели, сколько натикало, по какому тарифу. Бокс
/// это хранит с самого начала, показать было негде.
class TableHistorySheet extends StatefulWidget {
  const TableHistorySheet({
    super.key,
    required this.tableId,
    required this.tableName,
    this.api,
  });

  final String tableId;
  final String tableName;
  final TableTimeApiService? api;

  @override
  State<TableHistorySheet> createState() => _TableHistorySheetState();
}

class _TableHistorySheetState extends State<TableHistorySheet> {
  TableTimeApiService get _api => widget.api ?? TableTimeApiService.instance;

  List<TablePastSession> _rows = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await _api.history(widget.tableId);
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = apiErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return DsDrawerSheet(
      title: l10n.ttHistory,
      subtitle: widget.tableName,
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(AppSpace.s6),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Text(
              _error!,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
            )
          else if (_rows.isEmpty)
            Text(
              l10n.ttNoHistory,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textTertiary),
            )
          else
            for (final row in _rows) _Session(row: row, l10n: l10n),
        ],
      ),
    );
  }
}

class _Session extends StatelessWidget {
  const _Session({required this.row, required this.l10n});

  final TablePastSession row;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    String at(DateTime value) => TimeOfDay.fromDateTime(value).format(context);
    final running = row.endedAt == null;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.s3),
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: running ? AppColors.tableBusy : AppColors.borderDefault,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                running
                    ? '${at(row.startedAt)} · ${l10n.ttSessionNow}'
                    : l10n.ttSessionRange(at(row.startedAt), at(row.endedAt!)),
                style: AppStyle.b1Medium,
              ),
              Text(Money.format(row.amount), style: AppStyle.b1Medium),
            ],
          ),
          const SizedBox(height: AppSpace.s1),
          // Сначала сколько играли, потом за сколько взяли: гость, отыгравший
          // пять минут при минималке в полчаса, спрашивает ровно об этом, и
          // «30 мин» в ответ выглядит обманом.
          Text(
            [
              l10n.ttPlayed(humanMinutes(l10n, row.minutesPlayed)),
              if (row.minutesBilled != row.minutesPlayed)
                l10n.ttBilledFor(humanMinutes(l10n, row.minutesBilled)),
              if (row.pausedMinutes > 0) l10n.ttPausedFor(row.pausedMinutes),
            ].join(' · '),
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
          // Отрезки по тарифам: игра, начатая днём и кончившаяся вечером,
          // стоит двумя строками — об этом и спорят у стойки.
          if (row.spans.length > 1) ...[
            const SizedBox(height: AppSpace.s2),
            for (final span in row.spans)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s1),
                child: Text(
                  '${span.name} · ${humanMinutes(l10n, span.minutes)} · '
                  '${l10n.ttPerHour(Money.format(span.pricePerHour))} · '
                  '${Money.format(span.amount)}',
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// История стола панелью, как и всё остальное время столов.
Future<void> showTableHistoryDrawer(
  BuildContext context, {
  required String tableId,
  required String tableName,
  TableTimeApiService? api,
}) => showDsDrawer<void>(
  context: context,
  builder: (_) =>
      TableHistorySheet(tableId: tableId, tableName: tableName, api: api),
);

import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/table_time.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/table_time_format.dart';
import '../../utils/tokens.dart';

/// Игра — в карточке своего счёта.
///
/// Один заказ — одна игра (Расул, 15 дек 2026), поэтому время игры стоит там
/// же, где её деньги: во сколько сели, сколько играли, за сколько взяли. Пока
/// это жило отдельной «историей стола», кассир сверял два списка — счета в
/// одном окне, сеансы в другом — и сам угадывал, какой чей.
class OrderGameBand extends StatelessWidget {
  const OrderGameBand({super.key, required this.sessions});

  /// Сеансы этого счёта, новые сверху. Обычно один: второй появляется, когда
  /// счёт не закрыли и за стол села следующая компания.
  final List<TablePastSession> sessions;

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s5,
        vertical: AppSpace.s3,
      ),
      color: AppColors.backgroundSecondary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final row in sessions) ...[
            if (row != sessions.first) const SizedBox(height: AppSpace.s3),
            PastGameRow(row: row),
          ],
        ],
      ),
    );
  }
}

/// Одна игра: во сколько, сколько играли и за сколько взяли.
class PastGameRow extends StatelessWidget {
  const PastGameRow({super.key, required this.row, this.tableName});

  final TablePastSession row;

  /// Стол игры — когда счёт стоит за другим столом или игр несколько.
  final String? tableName;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    String at(DateTime value) => TimeOfDay.fromDateTime(value).format(context);
    final where = tableName == null || tableName!.isEmpty
        ? ''
        : '$tableName · ';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              row.endedAt == null
                  ? Icons.timer_outlined
                  : Icons.timer_off_outlined,
              size: 16,
              color: row.endedAt == null
                  ? AppColors.tableBusy
                  : AppColors.textTertiary,
            ),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: Text(
                row.endedAt == null
                    ? '$where${at(row.startedAt)} · ${l10n.ttSessionNow}'
                    : where +
                          l10n.ttSessionRange(
                            at(row.startedAt),
                            at(row.endedAt!),
                          ),
                style: AppStyle.b2Medium,
              ),
            ),
            Text(Money.format(row.amount), style: AppStyle.b2Medium),
          ],
        ),
        const SizedBox(height: AppSpace.s1),
        // Сначала сколько играли, потом за сколько взяли: гость,
        // отыгравший пять минут при минималке в полчаса, спрашивает
        // ровно об этом, и «30 мин» в ответ выглядит обманом.
        Padding(
          padding: const EdgeInsets.only(left: 24),
          child: Text(
            [
              l10n.ttPlayed(humanMinutes(l10n, row.minutesPlayed)),
              if (row.minutesBilled != row.minutesPlayed)
                l10n.ttBilledFor(humanMinutes(l10n, row.minutesBilled)),
              if (row.pausedMinutes > 0) l10n.ttPausedFor(row.pausedMinutes),
            ].join(' · '),
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ),
        // Отрезки по тарифам: игра, начатая днём и кончившаяся вечером,
        // стоит двумя строками — об этом и спорят у стойки.
        if (row.spans.length > 1)
          for (final span in row.spans)
            Padding(
              padding: const EdgeInsets.only(left: 24, top: AppSpace.s1),
              child: Text(
                '${span.name} · ${humanMinutes(l10n, span.minutes)} · '
                '${l10n.ttPerHour(Money.format(span.pricePerHour))} · '
                '${Money.format(span.amount)}',
                style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
              ),
            ),
      ],
    );
  }
}

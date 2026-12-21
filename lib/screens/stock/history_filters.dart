import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../utils/period_picker.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/side_scroll.dart';

/// Фильтры, общие для всех историй склада (Расул, 18 дек 2026).
///
/// Приходы, инвентаризации и списания человек спрашивает одинаково: «за
/// какое время» и «чьё». Один набор чипов на три экрана — чтобы период в
/// одном месте не значил неделю, а в другом месяц.

/// Отрезок времени, за который спрашивают историю.
///
/// [day] — сегодняшний день, [custom] — выбранный в календаре (Расул,
/// 21 дек 2026: на приходе, инвентаризации и списаниях нужен свой период, и
/// везде должно получаться выбрать один день).
enum StockPeriod { day, week, month, quarter, all, custom }

/// Что спрашивают у коробки: с какого момента и по какой.
///
/// Пресет считается от «сейчас», свой период — от выбранных дней, с первого
/// мгновения начального и до последнего конечного, чтобы день, выбранный и
/// началом и концом, означал этот день целиком, а не его полночь.
class StockRange {
  const StockRange(this.period, {this.from, this.to});

  const StockRange.month() : this(StockPeriod.month);

  final StockPeriod period;

  /// Только для [StockPeriod.custom] — дни, выбранные в календаре.
  final DateTime? from;
  final DateTime? to;

  DateTime? get start {
    final day = from;
    if (period == StockPeriod.custom) {
      return day == null ? null : DateTime(day.year, day.month, day.day);
    }
    final now = DateTime.now();
    return switch (period) {
      StockPeriod.day => DateTime(now.year, now.month, now.day),
      StockPeriod.week => now.subtract(const Duration(days: 7)),
      StockPeriod.month => now.subtract(const Duration(days: 30)),
      StockPeriod.quarter => now.subtract(const Duration(days: 90)),
      StockPeriod.all || StockPeriod.custom => null,
    };
  }

  /// Конец отрезка; `null` — по сейчас.
  DateTime? get end {
    if (period != StockPeriod.custom) return null;
    final day = to;
    if (day == null) return null;
    return DateTime(
      day.year,
      day.month,
      day.day + 1,
    ).subtract(const Duration(milliseconds: 1));
  }
}

/// Начало отрезка. `null` — «всё», и коробка тогда отдаёт свежие сверху.
DateTime? stockPeriodFrom(StockPeriod period) => StockRange(period).start;

String stockPeriodWord(
  AppLocalizations l10n,
  StockPeriod period, {
  StockRange? range,
}) => switch (period) {
  StockPeriod.day => l10n.stockHistoryDay,
  StockPeriod.week => l10n.stockHistoryWeek,
  StockPeriod.month => l10n.stockHistoryMonth,
  StockPeriod.quarter => l10n.stockHistoryQuarter,
  StockPeriod.all => l10n.stockHistoryAll,
  // Выбранный период называет себя датами: чип «Свой период», под которым
  // лежит неизвестно что, заставляет открывать календарь, чтобы вспомнить.
  StockPeriod.custom => _customWord(l10n, range),
};

String _customWord(AppLocalizations l10n, StockRange? range) {
  final from = range?.from;
  final to = range?.to;
  if (from == null || to == null) return l10n.stockHistoryCustom;
  String d(DateTime t) =>
      '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}';
  return d(from) == d(to) ? d(from) : '${d(from)} — ${d(to)}';
}

/// Чипы в строку со скролльбаром: поставщиков и причин бывает больше, чем
/// влезает в ширину панели, а чип, которому дали всю ширину, растягивается.
Widget stockChipRow(List<Widget> chips) => SideScroll(
  builder: (context, controller) => SingleChildScrollView(
    controller: controller,
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (var i = 0; i < chips.length; i++) ...[
          chips[i],
          if (i < chips.length - 1) const SizedBox(width: AppSpace.s2),
        ],
      ],
    ),
  ),
);

/// Период одной строкой чипов.
///
/// «Свой период» открывает календарь и отдаёт выбранное; отказались —
/// прежний период остаётся, чип не переключается впустую.
Widget stockPeriodChips({
  required AppLocalizations l10n,
  required StockRange selected,
  required ValueChanged<StockRange> onPick,
  required BuildContext context,
}) => stockChipRow([
  for (final p in StockPeriod.values)
    DsChoiceChip(
      label: stockPeriodWord(l10n, p, range: selected),
      selected: selected.period == p,
      onTap: () async {
        if (p != StockPeriod.custom) {
          onPick(StockRange(p));
          return;
        }
        final picked = await pickDayRange(
          context,
          initial: selected.from == null || selected.to == null
              ? null
              : DateTimeRange(start: selected.from!, end: selected.to!),
        );
        if (picked == null) return;
        onPick(
          StockRange(StockPeriod.custom, from: picked.start, to: picked.end),
        );
      },
    ),
]);

/// Любой другой фильтр: «все» первым чипом, затем сами значения.
Widget stockPickerChips<T>({
  required String allLabel,
  required List<T> values,
  required String Function(T) labelOf,
  required T? selected,
  required ValueChanged<T?> onPick,
}) => stockChipRow([
  DsChoiceChip(
    label: allLabel,
    selected: selected == null,
    onTap: () => onPick(null),
  ),
  for (final v in values)
    DsChoiceChip(
      label: labelOf(v),
      selected: selected == v,
      onTap: () => onPick(v),
    ),
]);

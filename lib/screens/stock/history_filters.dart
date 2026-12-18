import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/side_scroll.dart';

/// Фильтры, общие для всех историй склада (Расул, 18 дек 2026).
///
/// Приходы, инвентаризации и списания человек спрашивает одинаково: «за
/// какое время» и «чьё». Один набор чипов на три экрана — чтобы период в
/// одном месте не значил неделю, а в другом месяц.

/// Отрезок времени, за который спрашивают историю.
enum StockPeriod { week, month, quarter, all }

/// Начало отрезка. `null` — «всё», и коробка тогда отдаёт свежие сверху.
DateTime? stockPeriodFrom(StockPeriod period) => switch (period) {
  StockPeriod.week => DateTime.now().subtract(const Duration(days: 7)),
  StockPeriod.month => DateTime.now().subtract(const Duration(days: 30)),
  StockPeriod.quarter => DateTime.now().subtract(const Duration(days: 90)),
  StockPeriod.all => null,
};

String stockPeriodWord(AppLocalizations l10n, StockPeriod period) =>
    switch (period) {
      StockPeriod.week => l10n.stockHistoryWeek,
      StockPeriod.month => l10n.stockHistoryMonth,
      StockPeriod.quarter => l10n.stockHistoryQuarter,
      StockPeriod.all => l10n.stockHistoryAll,
    };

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
Widget stockPeriodChips({
  required AppLocalizations l10n,
  required StockPeriod selected,
  required ValueChanged<StockPeriod> onPick,
}) => stockChipRow([
  for (final p in StockPeriod.values)
    DsChoiceChip(
      label: stockPeriodWord(l10n, p),
      selected: selected == p,
      onTap: () => onPick(p),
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

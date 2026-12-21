import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';

/// Выбор отрезка дат — один на все экраны, где спрашивают «за какое время».
///
/// Один день выбирается так же, как любой другой отрезок: нажать на день и
/// нажать на него ещё раз (Расул, 21 дек 2026 — «везде, где можно выбирать
/// период времени, сделай возможным выбирать 1 день»). Системный календарь
/// это умеет, но молчит об этом, и человек, выбрав день, упирается в
/// неактивное «Сохранить». Подсказка в шапке — там, где её видно, пока
/// выбирают.
///
/// Возвращает null, если отказались.
Future<DateTimeRange?> pickDayRange(
  BuildContext context, {
  DateTimeRange? initial,
  DateTime? now,
  int yearsBack = 3,
}) {
  final l10n = l10nOfRead(context);
  final today = now ?? DateTime.now();
  final last = DateTime(today.year, today.month, today.day);
  return showDateRangePicker(
    context: context,
    firstDate: DateTime(today.year - yearsBack),
    lastDate: last,
    initialDateRange: initial,
    helpText: l10n.periodPickHelp,
  );
}

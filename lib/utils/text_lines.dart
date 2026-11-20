import 'package:flutter/widgets.dart';

/// Сколько строк займёт текст в заданной ширине.
///
/// Нужно сетке: у всех карточек раздела одна высота, и чтобы она была ростом
/// с содержимое, а не с худший случай, надо знать, скольким строкам и правда
/// есть что показать. «Латте» без состава и «Дальневосточный салат с мидиями»
/// с длинным перечнем — это разные карточки, и раздел из одних коротких имён
/// не должен держать пустоту под вторую строку.
///
/// Считается ровно тем же, чем рисует `Text`: тот же стиль, та же ширина, тот
/// же масштаб шрифта. Иначе мерка разойдётся с рисунком — и место под строку
/// то останется лишним, то кончится на полслове.
int linesOf(
  String? text,
  TextStyle style,
  double maxWidth, {
  required int maxLines,
  TextScaler scaler = TextScaler.noScaling,
  String? locale,
}) {
  final value = text?.trim() ?? '';
  if (value.isEmpty || maxWidth <= 0 || maxLines <= 0) return 0;

  final painter = TextPainter(
    text: TextSpan(text: value, style: style),
    maxLines: maxLines,
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout(maxWidth: maxWidth);
  final lines = painter.computeLineMetrics().length;
  painter.dispose();
  return lines.clamp(1, maxLines);
}

/// Самое длинное из списка: сколько строк нужно разделу, чтобы ни одно блюдо
/// не обрезалось.
int maxLinesOf(
  Iterable<String?> texts,
  TextStyle style,
  double maxWidth, {
  required int maxLines,
  TextScaler scaler = TextScaler.noScaling,
}) {
  var most = 0;
  for (final text in texts) {
    final lines = linesOf(
      text,
      style,
      maxWidth,
      maxLines: maxLines,
      scaler: scaler,
    );
    if (lines > most) most = lines;
    if (most >= maxLines) break;
  }
  return most;
}

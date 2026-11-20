import 'dart:math' as math;

import 'package:flutter/widgets.dart';

// Kept in step by hand with the copy in the sibling app: the guest tablet
// and the till are meant to look like one product, so a token changed here
// is changed there too.
/// The proportions of the dish grid, shared by the till and the guest tablet.
///
/// Both used to pin the cell *height* at 268 and let the width fall out of
/// however much room the app had. The two apps have different room — the
/// tablet gives the grid 1137px, the console 964 — so the same 268 produced a
/// 218-wide card in one and a 232-wide card in the other, and the console's
/// looked squat beside it.
///
/// Height is derived from width instead. Whatever the sidebar or the basket
/// rail is doing, a dish card has the shape the design drew.
class MenuGrid {
  const MenuGrid._();

  /// Cells are at most this wide; the row takes as many as fit.
  ///
  /// Not the design's own 210: CSS `auto-fill` counts `floor(width / min)` and
  /// Flutter counts `ceil(width / max)`, so the same number here would give
  /// six to a row where the mock has five.
  static const double maxCrossAxisExtent = 260;

  /// 210 × 268 in the mock. Width over height, the way Flutter wants it.
  static const double cardAspectRatio = 210 / 268;

  /// The photo is 150 of the mock's 268, and scales with the card rather than
  /// staying 150 while the card around it grows.
  static const double photoAspectRatio = 210 / 150;

  static const double spacing = 12;

  // ------------------------------------------------------------- подвал

  /// Имя блюда: 16px с высотой строки 22, и ему отведены две строки.
  static const double nameFontSize = 16;
  static const double nameLineHeight = 22;
  static const int nameMaxLines = 2;

  /// Состав: 12px с высотой строки 16, тоже две строки, и отступ в 2 над ним.
  static const double partsFontSize = 12;
  static const double partsLineHeight = 16;
  static const int partsMaxLines = 2;
  static const double partsGap = 2;

  /// Всё, что в подвале не текст: отступ над именем (12) и нижняя строка —
  /// кнопка «+» высотой 32 с отступом 14 под ней — итого 46. Полоска
  /// «− 1 +» ниже на два пикселя (44), и считаем по большей из двух:
  /// карточка не должна дёргаться от того, положили блюдо в чек или нет.
  static const double footerChrome = 12 + 32 + 14;

  /// Сколько места подвалу нужно на самом деле — в пикселях, а не долей
  /// карточки.
  ///
  /// Высота карточки выводилась из её ширины, и подвалу доставалась доля:
  /// 118 из 210. Доля ужимается вместе с колонкой, а кегль — нет, и на узкой
  /// сетке имя, которому отведены две жёсткие строки, упиралось в низ
  /// карточки: состав уступал ему место первым, а когда и это кончалось,
  /// подвал переполнялся. На планшете гостя та же арифметика резала вторую
  /// строку имени пополам.
  ///
  /// Теперь подвал считается от того, что в нём лежит, и растёт вместе с
  /// системным размером шрифта: касса с крупным шрифтом получает карточку
  /// выше, а не обрезанное имя.
  /// [nameLines] и [partsLines] — сколько строк и правда нужно самому
  /// длинному блюду раздела. Закладывать всегда худший случай — две строки
  /// имени и две состава — значит держать пустоту под карточкой блюда,
  /// которое зовётся «Латте» и состава не имеет: на экране кассы это
  /// половина высоты подвала, отданная ни за что. Строки считаются один раз
  /// на раздел, поэтому ряд остаётся ровным.
  static double footerHeight(
    TextScaler scaler, {
    int nameLines = nameMaxLines,
    int partsLines = partsMaxLines,
  }) {
    final names = nameLines.clamp(1, nameMaxLines);
    final parts = partsLines.clamp(0, partsMaxLines);
    return footerChrome +
        line(scaler, nameFontSize, nameLineHeight) * names +
        (parts == 0
            ? 0
            : partsGap + line(scaler, partsFontSize, partsLineHeight) * parts);
  }

  /// Высота одной строки при таком размере шрифта.
  ///
  /// Вверх: движок кладёт строку в целое число пикселей, и недостача в
  /// полпикселя — это та же срезанная строка.
  static double line(TextScaler scaler, double fontSize, double lineHeight) =>
      (scaler.scale(fontSize) * (lineHeight / fontSize)).ceilToDouble();

  /// Сколько колонок сетка раздаст на такой ширине.
  ///
  /// Повторяет арифметику SliverGridDelegateWithMaxCrossAxisExtent: иначе
  /// высоту пришлось бы считать для ширины, которой у карточки нет.
  static int columns(double crossAxisExtent) =>
      math.max(1, (crossAxisExtent / (maxCrossAxisExtent + spacing)).ceil());

  /// Ширина одной ячейки на такой ширине сетки.
  static double cellWidth(double crossAxisExtent) {
    final count = columns(crossAxisExtent);
    final usable = math.max(0.0, crossAxisExtent - spacing * (count - 1));
    return usable / count;
  }

  /// Высота карточки: снимок плюс подвал в пикселях.
  static double cardHeight(
    double cellWidth,
    TextScaler scaler, {
    int nameLines = nameMaxLines,
    int partsLines = partsMaxLines,
  }) =>
      cellWidth / photoAspectRatio +
      footerHeight(scaler, nameLines: nameLines, partsLines: partsLines);

  /// Высота карточки для сетки шириной [crossAxisExtent] — то, что уходит
  /// в mainAxisExtent.
  static double cardExtent(
    double crossAxisExtent,
    TextScaler scaler, {
    int nameLines = nameMaxLines,
    int partsLines = partsMaxLines,
  }) => cardHeight(
    cellWidth(crossAxisExtent),
    scaler,
    nameLines: nameLines,
    partsLines: partsLines,
  );

  /// Ширина текста в карточке: ячейка минус её боковые поля.
  static const double footerSidePadding = 14;

  static double textWidth(double cellWidth) =>
      math.max(0, cellWidth - footerSidePadding * 2);
}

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
///
/// Мерок две. [regular] — та самая витрина: крупный снимок, имя в две
/// строки, состав под ним. [compact] — для экрана быстрого заказа, где меню
/// делит планшет с открытой корзиной: карточка вдвое уже, снимок ниже, имя в
/// одну строку, состава нет. Там блюдо не разглядывают, а находят, и чем
/// больше их помещается на экран, тем меньше прокрутки под разговор по
/// телефону.
class MenuGrid {
  const MenuGrid._({
    required this.maxCrossAxisExtent,
    required this.spacing,
    required this.cardAspectRatio,
    required this.photoAspectRatio,
    required this.cardRadius,
    required this.nameFontSize,
    required this.nameLineHeight,
    required this.nameMaxLines,
    required this.partsFontSize,
    required this.partsLineHeight,
    required this.partsMaxLines,
    required this.partsGap,
    required this.footerChrome,
    required this.footerSidePadding,
    required this.footerTopPadding,
    required this.footerBottomPadding,
    required this.addButtonSize,
    required this.stripHeight,
  });

  /// Витрина: карточка как в макете.
  static const MenuGrid regular = MenuGrid._(
    maxCrossAxisExtent: 260,
    spacing: 12,
    cardAspectRatio: 210 / 268,
    photoAspectRatio: 210 / 150,
    cardRadius: 18,
    nameFontSize: 16,
    nameLineHeight: 22,
    nameMaxLines: 2,
    partsFontSize: 12,
    partsLineHeight: 16,
    partsMaxLines: 2,
    partsGap: 2,
    footerChrome: 12 + 32 + 14,
    footerSidePadding: 14,
    footerTopPadding: 12,
    footerBottomPadding: 14,
    addButtonSize: 32,
    stripHeight: 44,
  );

  /// Быстрый заказ: та же карточка, ужатая до «найти и положить».
  ///
  /// Ужатая, но не крошечная. На 156 в ряд вставало на одно блюдо больше, и
  /// снимок стал меньше имени под ним: блюдо узнают по фотографии, а на
  /// карточке размером с кнопку узнавать нечего. 200 — это четыре в ряд там,
  /// где было пять, и снимок, по которому видно, что привезут.
  static const MenuGrid compact = MenuGrid._(
    maxCrossAxisExtent: 200,
    spacing: 10,
    cardAspectRatio: 200 / 218,
    photoAspectRatio: 200 / 124,
    cardRadius: 14,
    nameFontSize: 14,
    nameLineHeight: 19,
    nameMaxLines: 2,
    partsFontSize: 11,
    partsLineHeight: 14,
    // Состав — то, что первым уходит с тесной карточки: кассир ищет блюдо по
    // имени, а что в нём, спрашивают в зале, а не по телефону.
    partsMaxLines: 0,
    partsGap: 2,
    footerChrome: 10 + 28 + 10,
    footerSidePadding: 10,
    footerTopPadding: 10,
    footerBottomPadding: 10,
    addButtonSize: 28,
    stripHeight: 34,
  );

  /// Cells are at most this wide; the row takes as many as fit.
  ///
  /// Not the design's own 210: CSS `auto-fill` counts `floor(width / min)` and
  /// Flutter counts `ceil(width / max)`, so the same number here would give
  /// six to a row where the mock has five.
  final double maxCrossAxisExtent;

  final double spacing;

  /// Карточка целиком: ширина к высоте, как в макете. Высота считается не
  /// отсюда, а из снимка и подвала; это соотношение нужно там, где карточке
  /// задают размер снаружи.
  final double cardAspectRatio;

  /// Снимок: ширина к высоте. Он масштабируется вместе с карточкой, а не
  /// остаётся 150 высотой, пока карточка вокруг растёт.
  final double photoAspectRatio;

  final double cardRadius;

  /// Имя блюда и сколько строк ему отведено.
  final double nameFontSize;
  final double nameLineHeight;
  final int nameMaxLines;

  /// Состав. Ноль строк — не показываем вовсе.
  final double partsFontSize;
  final double partsLineHeight;
  final int partsMaxLines;
  final double partsGap;

  /// Всё, что в подвале не текст: отступ над именем и нижняя строка — кнопка
  /// «+» с отступом под ней. Полоска «− 1 +» чуть ниже кнопки, и считаем по
  /// большей из двух: карточка не должна дёргаться от того, положили блюдо в
  /// чек или нет.
  final double footerChrome;

  final double footerSidePadding;
  final double footerTopPadding;
  final double footerBottomPadding;

  final double addButtonSize;

  /// Высота полоски «− 1 +» во всю ширину карточки.
  final double stripHeight;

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
  double footerHeight(TextScaler scaler, {int? nameLines, int? partsLines}) {
    final names = (nameLines ?? nameMaxLines).clamp(1, nameMaxLines);
    final parts = (partsLines ?? partsMaxLines).clamp(0, partsMaxLines);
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
  int columns(double crossAxisExtent) =>
      math.max(1, (crossAxisExtent / (maxCrossAxisExtent + spacing)).ceil());

  /// Ширина одной ячейки на такой ширине сетки.
  double cellWidth(double crossAxisExtent) {
    final count = columns(crossAxisExtent);
    final usable = math.max(0.0, crossAxisExtent - spacing * (count - 1));
    return usable / count;
  }

  /// Высота карточки: снимок плюс подвал в пикселях.
  double cardHeight(
    double cellWidth,
    TextScaler scaler, {
    int? nameLines,
    int? partsLines,
  }) =>
      cellWidth / photoAspectRatio +
      footerHeight(scaler, nameLines: nameLines, partsLines: partsLines);

  /// Высота карточки для сетки шириной [crossAxisExtent] — то, что уходит
  /// в mainAxisExtent.
  double cardExtent(
    double crossAxisExtent,
    TextScaler scaler, {
    int? nameLines,
    int? partsLines,
  }) => cardHeight(
    cellWidth(crossAxisExtent),
    scaler,
    nameLines: nameLines,
    partsLines: partsLines,
  );

  /// Ширина текста в карточке: ячейка минус её боковые поля.
  double textWidth(double cellWidth) =>
      math.max(0, cellWidth - footerSidePadding * 2);
}

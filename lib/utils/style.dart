import 'package:flutter/material.dart';

/// Шкала текста стиля «Стекло».
///
/// Один шрифт на всё — семейство задаёт [fontFamily], и меняется оно этой
/// одной константой (и записью в pubspec.yaml).
///
/// Прежние имена H1–H5 / B1–B4 и label/para/sub оставлены: ими написана вся
/// касса. Переназначено то, что отличает новый стиль:
///
///  * вес. «Спокойный текст»: обычный — 600, названия и кнопки — 700,
///    заголовок и сумма — 800. Поэтому `Regular` теперь 600, `Medium` и
///    `Semibold` — 700, `Bold` — 800. Тонкого текста (400–500) на кассе нет;
///  * размер. Читаемого текста мельче 13 px на кассе нет: B3 (было 12) и
///    B4 (было 11) стали 13;
///  * трекинг убран: он был подобран под Inter.
///
/// Новые стили названы, как в дизайн-системе: [amount], [tableNumber],
/// [total], [title], [buttonPrimary], [sum], [body], [label], [caption],
/// [tag]. Новые экраны пишутся ими.
class AppStyle {
  /// Семейство шрифта всей кассы.
  static const String fontFamily = 'Nunito';

  /// Откуда брать знаки, которых в [fontFamily] нет. В Nunito нет стрелок
  /// («→» в текстах кассы) — они берутся из InterDisplay, который и так лежит
  /// в сборке ради печати чеков.
  static const List<String> fontFamilyFallback = <String>['InterDisplay'];

  static const FontWeight _regular = FontWeight.w600;
  static const FontWeight _medium = FontWeight.w600;
  static const FontWeight _semibold = FontWeight.w700;
  static const FontWeight _bold = FontWeight.w800;

  static TextStyle _style({
    required double size,
    required FontWeight weight,
    required double lineHeight,
    double trackingPercent = 0,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontWeight: weight,
    fontSize: size,
    height: lineHeight / size,
    letterSpacing: size * trackingPercent / 100,
  );

  // ------------------------------------------------------------ «Стекло»

  /// Сумма к оплате, главное число смены. 56 / 60, 800.
  static TextStyle get amount =>
      _style(size: 56, weight: FontWeight.w800, lineHeight: 60);

  /// Номер стола в цветном блоке плитки. 40 / 42, 900.
  static TextStyle get tableNumber =>
      _style(size: 40, weight: FontWeight.w900, lineHeight: 42);

  /// Итог чека. 28 / 32, 800.
  static TextStyle get total =>
      _style(size: 28, weight: FontWeight.w800, lineHeight: 32);

  /// Заголовок экрана в верхней полосе. 21 / 26, 800.
  static TextStyle get title =>
      _style(size: 21, weight: FontWeight.w800, lineHeight: 26);

  /// Подпись главной кнопки. 18 / 22, 800.
  static TextStyle get buttonPrimary =>
      _style(size: 18, weight: FontWeight.w800, lineHeight: 22);

  /// Сумма и номер заказа в строке списка. 18 / 22, 800.
  static TextStyle get sum =>
      _style(size: 18, weight: FontWeight.w800, lineHeight: 22);

  /// Название блюда, строка чека и списка, вкладка, кнопка. 15 / 19, 700.
  static TextStyle get body =>
      _style(size: 15, weight: FontWeight.w700, lineHeight: 19);

  /// Подпись плитки действия, второй текст. 14 / 18, 700.
  static TextStyle get label =>
      _style(size: 14, weight: FontWeight.w700, lineHeight: 18);

  /// Третий текст: вес, время, пояснение. 13 / 17, 600. Мельче читаемого
  /// текста на кассе нет.
  static TextStyle get caption =>
      _style(size: 13, weight: FontWeight.w600, lineHeight: 17);

  /// 12 / 15, 800. Только подпись в цветном блоке состояния и под значком
  /// закрытой шторки — больше нигде.
  static TextStyle get tag =>
      _style(size: 12, weight: FontWeight.w800, lineHeight: 15);

  // ---------------------------------------------------------------- headings

  // H1 — 40px / 48
  static TextStyle get h1Regular =>
      _style(size: 40, weight: _regular, lineHeight: 48);
  static TextStyle get h1Medium => h1Regular.copyWith(fontWeight: _medium);
  static TextStyle get h1Semibold => h1Regular.copyWith(fontWeight: _semibold);
  static TextStyle get h1Bold => h1Regular.copyWith(fontWeight: _bold);

  // H2 — 32px / 40
  static TextStyle get h2Regular =>
      _style(size: 32, weight: _regular, lineHeight: 40);
  static TextStyle get h2Medium => h2Regular.copyWith(fontWeight: _medium);
  static TextStyle get h2Semibold => h2Regular.copyWith(fontWeight: _semibold);
  static TextStyle get h2Bold => h2Regular.copyWith(fontWeight: _bold);

  // H3 — 24px / 32
  static TextStyle get h3Regular =>
      _style(size: 24, weight: _regular, lineHeight: 32);
  static TextStyle get h3Medium => h3Regular.copyWith(fontWeight: _medium);
  static TextStyle get h3Semibold => h3Regular.copyWith(fontWeight: _semibold);
  static TextStyle get h3Bold => h3Regular.copyWith(fontWeight: _bold);

  // H4 — 20px / 28
  static TextStyle get h4Regular =>
      _style(size: 20, weight: _regular, lineHeight: 28);
  static TextStyle get h4Medium => h4Regular.copyWith(fontWeight: _medium);
  static TextStyle get h4Semibold => h4Regular.copyWith(fontWeight: _semibold);
  static TextStyle get h4Bold => h4Regular.copyWith(fontWeight: _bold);

  // H5 — 18px / 24
  static TextStyle get h5Regular =>
      _style(size: 18, weight: _regular, lineHeight: 24);
  static TextStyle get h5Medium => h5Regular.copyWith(fontWeight: _medium);
  static TextStyle get h5Semibold => h5Regular.copyWith(fontWeight: _semibold);
  static TextStyle get h5Bold => h5Regular.copyWith(fontWeight: _bold);

  // ------------------------------------------------------------------- body

  // B1 — 16px / 24
  static TextStyle get b1Regular =>
      _style(size: 16, weight: _regular, lineHeight: 24);
  static TextStyle get b1Medium => b1Regular.copyWith(fontWeight: _medium);
  static TextStyle get b1Semibold => b1Regular.copyWith(fontWeight: _semibold);
  static TextStyle get b1Bold => b1Regular.copyWith(fontWeight: _bold);

  // B2 — 14px / 20
  static TextStyle get b2Regular =>
      _style(size: 14, weight: _regular, lineHeight: 20);
  static TextStyle get b2Medium => b2Regular.copyWith(fontWeight: _medium);
  static TextStyle get b2Semibold => b2Regular.copyWith(fontWeight: _semibold);
  static TextStyle get b2Bold => b2Regular.copyWith(fontWeight: _bold);

  // B3 — 13px / 17. Было 12 / 16: мельче 13 px на кассе не пишут.
  static TextStyle get b3Regular =>
      _style(size: 13, weight: _regular, lineHeight: 17);
  static TextStyle get b3Medium => b3Regular.copyWith(fontWeight: _medium);
  static TextStyle get b3Semibold => b3Regular.copyWith(fontWeight: _semibold);
  static TextStyle get b3Bold => b3Regular.copyWith(fontWeight: _bold);

  // B4 — 13px / 16. Было 11 / 14 — для значков и подписей; мельче 13 px
  // на кассе не пишут, поэтому теперь это B3 с более тесной строкой.
  static TextStyle get b4Regular =>
      _style(size: 13, weight: _regular, lineHeight: 16);
  static TextStyle get b4Medium => b4Regular.copyWith(fontWeight: _medium);
  static TextStyle get b4Semibold => b4Regular.copyWith(fontWeight: _semibold);

  // ------------------------------------------------- прежние псевдонимы

  /// Заголовки.
  static TextStyle get titleH5 => h3Medium;
  static TextStyle get titleH6 => h4Medium;

  /// Подписи — текст, который называет элемент управления.
  static TextStyle get labelLg => h5Medium;
  static TextStyle get labelMd => b1Medium;
  static TextStyle get labelSm => b2Medium;
  static TextStyle get labelXs => b3Medium;

  /// Абзацы — проза и значения.
  static TextStyle get paraLg =>
      _style(size: 18, weight: _regular, lineHeight: 32);
  static TextStyle get paraMd => b1Regular;
  static TextStyle get paraSm => b2Regular;
  static TextStyle get paraXs => b3Regular;

  /// Подзаголовки разделов — прописные с разрядкой. Во Flutter нет
  /// `text-transform`, поэтому строку переводят в верхний регистр на месте.
  static TextStyle get subSm =>
      _style(size: 14, weight: _medium, lineHeight: 20, trackingPercent: 6);

  /// Было 12 / 16: поднято до 13.
  static TextStyle get subXs =>
      _style(size: 13, weight: _medium, lineHeight: 17, trackingPercent: 4);

  /// Было 11 / 12: поднято до 13.
  static TextStyle get sub2xs =>
      _style(size: 13, weight: _medium, lineHeight: 16, trackingPercent: 2);

  static TextStyle get textStyle => b2Regular;
}

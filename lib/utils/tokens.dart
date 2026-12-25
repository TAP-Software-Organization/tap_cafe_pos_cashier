import 'package:flutter/material.dart';

import 'colors.dart';

/// Скругления, тени, отступы и размеры стиля «Стекло».
///
/// Значения — из `design-system/tokens.json`. Прежние имена (`r10`, `s4`,
/// `AppShadow.card`…) оставлены: ими пользуются сотни мест. Имя скругления
/// больше не равно числу — `r12` теперь 14 px: вся касса округлилась разом,
/// не трогая экраны. В новом коде берите смысловые имена: [AppRadius.chip],
/// [AppRadius.inner], [AppRadius.tile], [AppRadius.card], [AppRadius.pill].
class AppRadius {
  const AppRadius._();

  // ------------------------------------------------------------ «Стекло»

  /// Чип состояния, значок количества.
  static const double chip = 12;

  /// То, что лежит внутри карточки: строка гостя, клавиша, пункт шторки.
  static const double inner = 14;

  /// Плитка блюда, стола, действия; главная кнопка.
  static const double tile = 22;

  /// Карточка, чек, шторка.
  static const double card = 30;

  /// Таблетка, вкладка, круглая кнопка.
  static const double pill = 999;

  // ------------------------------------------- прежние имена, новые значения

  static const double r2 = 2;
  static const double r4 = 4;
  static const double r6 = 8;
  static const double r8 = 10;
  static const double r10 = chip;
  static const double r12 = inner;
  static const double r14 = 18;
  static const double r16 = tile;
  static const double r20 = 26;
  static const double r24 = card;
  static const double full = pill;

  static BorderRadius all(double r) => BorderRadius.circular(r);
}

/// Тени холодные и мягкие; цветная — только у красной кнопки.
///
/// В CSS у стекла ещё «inset 0 0 0 1px» — светлая кромка внутрь. Во Flutter
/// это рамка 1 px цвета [AppColors.glassEdge], её ставит сама поверхность
/// (`GlassSurface`), в списки теней она не входит.
class AppShadow {
  const AppShadow._();

  // ------------------------------------------------------------ «Стекло»

  /// Стекло: карточка, плитка, таблетка, шторка.
  static const List<BoxShadow> glass = [
    BoxShadow(
      color: Color(0x1A282C50), // rgba(40,44,80,.10)
      blurRadius: 30,
      offset: Offset(0, 10),
    ),
  ];

  /// Плотное стекло внутри карточки.
  static const List<BoxShadow> inset = [
    BoxShadow(
      color: Color(0x12282C50), // rgba(40,44,80,.07)
      blurRadius: 10,
      offset: Offset(0, 3),
    ),
  ];

  /// Выбранная чёрная таблетка.
  static const List<BoxShadow> selected = [
    BoxShadow(
      color: Color(0x40171717), // rgba(23,23,23,.25)
      blurRadius: 20,
      offset: Offset(0, 8),
    ),
  ];

  /// Свечение главной красной кнопки.
  static const List<BoxShadow> primary = [
    BoxShadow(
      color: Color(0x66E5231A), // rgba(229,35,26,.40)
      blurRadius: 30,
      offset: Offset(0, 14),
    ),
  ];

  /// Выбранный пункт шторки.
  static const List<BoxShadow> railItem = [
    BoxShadow(
      color: Color(0x1F282C50), // rgba(40,44,80,.12)
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  // ------------------------------------------- прежние имена, новые значения

  static const List<BoxShadow> xs = [
    BoxShadow(
      color: Color(0x0F282C50), // rgba(40,44,80,.06)
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> sm = inset;

  static const List<BoxShadow> md = [
    BoxShadow(
      color: Color(0x1F282C50),
      blurRadius: 32,
      spreadRadius: -12,
      offset: Offset(0, 16),
    ),
  ];

  /// Парящая карточка. Кольца-волоска больше нет: у стекла рамок нет.
  static const List<BoxShadow> card = glass;

  /// Панель внутри раздела.
  static const List<BoxShadow> panel = glass;

  /// Right-hand drawers and modal sheets.
  static const List<BoxShadow> overlay = [
    BoxShadow(
      color: Color(0x29282C50),
      blurRadius: 48,
      spreadRadius: -12,
      offset: Offset(-8, 0),
    ),
  ];

  static List<BoxShadow> buttonStroke = xs;
}

class AppSpace {
  const AppSpace._();

  // ------------------------------------------------------------ «Стекло»
  // Шаг 2 px. Между стеклянными поверхностями зазор 8–12 px, чтобы сквозь
  // него было видно сияние.

  /// Между значком и подписью в плитке.
  static const double g1 = 4;

  /// Между таблетками в одном ряду, между строками гостя.
  static const double g2 = 6;

  /// Между плитками действий в правой колонке.
  static const double g3 = 8;

  /// Между плитками блюд и столов; между блоками внутри чека.
  static const double g4 = 10;

  /// Поле экрана и зазор между колонками.
  static const double g5 = 12;

  /// Поле внутри карточки и плитки.
  static const double g6 = 14;

  /// Поле большой панели (оплата, смена).
  static const double g7 = 20;

  /// Между разделами страницы.
  static const double g8 = 24;

  // ------------------------------------------------------- прежняя шкала

  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s7 = 28;
  static const double s8 = 32;
  static const double s10 = 40;
  static const double s12 = 48;
  static const double s14 = 56;
  static const double s16 = 64;
}

/// Размеры, на которых держится раскладка кассы. Логические px; касса
/// рассчитана на 1366×768 и 1024×768 при масштабе Windows 100 %.
class AppLayout {
  const AppLayout._();

  // ------------------------------------------------------------ «Стекло»

  /// Самая маленькая зона нажатия где угодно.
  static const double touchMin = 44;

  /// Таблетка, вкладка, кнопка в строке списка.
  static const double control = 48;

  /// Клавиша экранной клавиатуры.
  static const double key = 52;

  /// Главная кнопка экрана.
  static const double buttonPrimary = 64;

  /// Плитка действия: на экране заказа и в разделах.
  static const double actionTileWidth = 108;
  static const double actionTileWideWidth = 128;
  static const double actionTileHeight = 86;

  /// Строка списка заказов.
  static const double listRow = 78;

  /// Строка гостя в чеке: телефон, адрес, курьер.
  static const double infoRow = 46;

  /// Фото блюда в плитке.
  static const double dishPhoto = 52;

  /// Ширина чека на 1366 px.
  static const double check = 372;

  /// Поле экрана и зазор между колонками.
  static const double screenPad = 12;

  // ------------------------------------------- прежние имена, новые значения

  /// Верхняя полоса экрана.
  static const double headerHeight = 60;

  /// Кнопка под палец: таблетка, вкладка, кнопка в строке. Было 44.
  static const double touchTarget = control;

  /// Раскрытая шторка разделов. В макете 252; здесь на 12 шире — под
  /// туркменские подписи («Ulgam sazlamalary»), которые в 252 не входят.
  static const double sidebarWidth = 264;

  /// Закрытая шторка: значок и подпись под ним.
  static const double sidebarRailWidth = 88;

  /// Width of a right-hand drawer.
  static const double drawerWidth = 460;

  /// Width of the wider drawers (basket, dish view).
  static const double drawerWideWidth = 520;

  /// The scrim behind a drawer.
  static const Color scrim = Color(0x66171717);
}

/// The scrim colour used behind modal surfaces.
const Color kScrimColor = AppLayout.scrim;

/// Заливка и тень панели одним украшением — для мест, которым не нужен
/// целый виджет. Это стекло без размытия (заливка 0,86): украшение размыть
/// фон не может. Где размытие нужно, берите `GlassSurface`.
BoxDecoration panelDecoration({
  double radius = AppRadius.card,
  Color? color,
  List<BoxShadow>? shadow,
}) => BoxDecoration(
  color: color ?? AppColors.glassFallback,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: AppColors.glassEdge),
  boxShadow: shadow ?? AppShadow.panel,
);

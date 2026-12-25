import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Размеры раскладки «Стекла», которые зависят от ширины экрана.
///
/// Макеты нарисованы под 1366×768, но наименьший экран кассы — 1024×768
/// (Расул, 25 дек 2026). Всё, что на 1024 с макетными ширинами не входит,
/// берёт ширину отсюда, а не константой:
///
///  * ширина ≥ [breakpoint] — как на макетах;
///  * ширина < [breakpoint] — «узкий» режим: уже шторка, плитки действий и
///    чек, в сетках на столбец меньше, у таблеток меньше поля.
///
/// Высоты под палец от режима не зависят: высота экрана та же, 768. Зона
/// нажатия не ниже 44 px, кнопка 48, главная 64 — это [AppLayout].
///
/// ```dart
/// final g = GlassLayout.of(context);
/// SizedBox(width: g.checkWidth, child: check);
/// GridView.count(crossAxisCount: g.dishColumns, …);
/// ```
@immutable
class GlassLayout {
  const GlassLayout._({required this.narrow});

  /// По ширине окна кассы.
  factory GlassLayout.of(BuildContext context) =>
      GlassLayout.forWidth(MediaQuery.sizeOf(context).width);

  /// По заданной ширине — для тестов и для частей, которые сами знают,
  /// сколько им дали места.
  factory GlassLayout.forWidth(double width) =>
      width < breakpoint ? compact : regular;

  /// Ниже этой ширины экрана включается узкий режим.
  static const double breakpoint = 1200;

  static const GlassLayout regular = GlassLayout._(narrow: false);
  static const GlassLayout compact = GlassLayout._(narrow: true);

  /// Узкий режим: экран уже [breakpoint].
  final bool narrow;

  /// Закрытая шторка разделов.
  double get railWidth => narrow ? 72 : AppLayout.sidebarRailWidth;

  /// Плитка действия на экране заказа.
  double get actionTileWidth => narrow ? 96 : AppLayout.actionTileWidth;

  /// Плитка действия в разделах и плитка типа заказа.
  double get actionTileWideWidth => narrow ? 96 : AppLayout.actionTileWideWidth;

  double get actionTileHeight => narrow ? 80 : AppLayout.actionTileHeight;

  /// Ширина чека.
  double get checkWidth => narrow ? 320 : AppLayout.check;

  /// Столбцов в сетке блюд (строк — четыре).
  int get dishColumns => narrow ? 4 : 5;

  /// Столбцов в сетке столов одного зала. На макете `GlassHall` их четыре
  /// (5 строк); в узком режиме — на один меньше.
  int get tableColumns => narrow ? 3 : 4;

  /// Поле слева и справа у подписи таблетки.
  double get pillPadding => narrow ? 12 : 18;

  /// То же у вкладки в ряду вкладок.
  double get tabPadding => narrow ? 12 : 16;

  /// Поле экрана и зазор между колонками — одинаковы в обоих режимах.
  double get screenPad => AppLayout.screenPad;
}

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../utils/colors.dart';
import '../../utils/glass_prefs.dart';
import '../../utils/tokens.dart';

/// Фон-сияние: основа `ground` и три радиальных пятна — тёплое из левого
/// верхнего угла, холодное из правого верхнего, фиолетовое снизу по центру.
///
/// Один на весь экран и не двигается. Размеры пятен заданы для 1366×768 и
/// растягиваются вместе с экраном, так что на 1024×768 и на планшете
/// пропорции те же.
///
/// Непрозрачный: экран кладёт его под себя целиком —
/// `Scaffold(backgroundColor: Colors.transparent, body: GlassBackground(child: …))`.
/// Рисуется один раз и лежит в своём слое: содержимое поверх может
/// перерисовываться сколько угодно, градиенты заново не считаются.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        const Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(painter: _AuroraPainter(), isComplex: true),
          ),
        ),
        ?child,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter();

  // radial-gradient(1000px 700px at -5% -10%, #FFB9AC 0%, transparent 62%)
  // radial-gradient( 900px 700px at 105%   0%, #B9D0FF 0%, transparent 60%)
  // radial-gradient(1000px 760px at  55% 118%, #D6C2FF 0%, transparent 62%)
  //
  // В CSS два размера эллипса — это его полуоси, а не диаметры.
  static const _spots = <_Spot>[
    _Spot(AppColors.auroraWarm, -0.05, -0.10, 1000, 700, 0.62),
    _Spot(AppColors.auroraCool, 1.05, 0.0, 900, 700, 0.60),
    _Spot(AppColors.auroraViolet, 0.55, 1.18, 1000, 760, 0.62),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = AppColors.ground);

    final kx = size.width / 1366;
    final ky = size.height / 768;
    canvas.save();
    canvas.clipRect(rect);
    for (final spot in _spots) {
      final rx = spot.rx * kx;
      final ry = spot.ry * ky;
      if (rx <= 0 || ry <= 0) continue;
      canvas.save();
      canvas.translate(spot.x * size.width, spot.y * size.height);
      canvas.scale(rx, ry);
      canvas.drawCircle(
        Offset.zero,
        1,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            1,
            [spot.color, spot.color.withValues(alpha: 0)],
            [0, spot.fade],
          ),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AuroraPainter oldDelegate) => false;
}

class _Spot {
  const _Spot(this.color, this.x, this.y, this.rx, this.ry, this.fade);

  final Color color;

  /// Центр в долях экрана.
  final double x;
  final double y;

  /// Полуоси в px макета 1366×768.
  final double rx;
  final double ry;

  /// На какой доле радиуса цвет сходит в прозрачный.
  final double fade;
}

/// Из чего сделана поверхность.
enum GlassLevel {
  /// Стекло: карточка, плитка, таблетка, шторка. Заливка 0,5 и размытие
  /// фона; без размытия — заливка 0,86 и та же тень.
  glass,

  /// Плотное стекло — то, что лежит внутри карточки: строка гостя, клавиша.
  /// Заливка 0,66, малая тень, своего размытия нет.
  strong,

  /// Непрозрачный белый: выбранный пункт шторки, поле ввода.
  solid,

  /// Углубление без стекла: служебная клавиша, выключенная кнопка.
  soft,

  /// Выбранное: чёрная таблетка с тенью.
  selected,
}

/// Стеклянная поверхность: полупрозрачная заливка, светлая кромка 1 px,
/// холодная тень и размытие фона под ней.
///
/// Размытие — с выключателем. Оно дорого для старых POS-компьютеров, поэтому
/// на Windows выключено по умолчанию; включают его в настройках кассы на
/// устройстве (`GlassPrefs.blur`). Без размытия стекло — белая заливка 0,86
/// с той же тенью; раскладка и цвета не меняются.
///
/// Поверхность сама решает, размывать ли: спрашивает [GlassScope]. Параметр
/// [blur] нужен, чтобы запретить размытие на месте — у строк длинного
/// списка, который листается (`blur: false`), — или включить его в превью.
///
/// Нажимаемая поверхность — с [onTap]: рябь рисуется внутри скругления.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    this.child,
    this.level = GlassLevel.glass,
    this.radius = AppRadius.card,
    this.padding,
    this.width,
    this.height,
    this.blur,
    this.color,
    this.shadow,
    this.edge = true,
    this.onTap,
    this.onLongPress,
    this.alignment,
    this.clip = false,
  });

  final Widget? child;
  final GlassLevel level;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;

  /// Null — как решено в настройках устройства. `false` — никогда (строки
  /// длинного списка). `true` — всегда.
  final bool? blur;

  /// Своя заливка вместо заливки уровня: цветной блок состояния, красная
  /// кнопка.
  final Color? color;

  /// Своя тень вместо тени уровня. Пустой список — без тени.
  final List<BoxShadow>? shadow;

  /// Светлая кромка 1 px. У выбранной чёрной и у углубления её нет.
  final bool edge;

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final AlignmentGeometry? alignment;

  /// Обрезать содержимое по скруглению: плитка стола, у которой цветной
  /// блок доходит до края.
  final bool clip;

  /// Размывается ли фон под поверхностью [level] при таких настройках.
  static bool blurs(BuildContext context, GlassLevel level, bool? blur) =>
      level == GlassLevel.glass && (blur ?? GlassScope.blurOf(context));

  @override
  Widget build(BuildContext context) {
    final blurred = blurs(context, level, blur);
    final borderRadius = BorderRadius.circular(radius);

    final Color fill;
    final Color? edgeColor;
    final List<BoxShadow> levelShadow;
    switch (level) {
      case GlassLevel.glass:
        fill = blurred ? AppColors.glass : AppColors.glassFallback;
        edgeColor = AppColors.glassEdge;
        levelShadow = AppShadow.glass;
      case GlassLevel.strong:
        fill = AppColors.glassStrong;
        edgeColor = AppColors.glassStrongEdge;
        levelShadow = AppShadow.inset;
      case GlassLevel.solid:
        fill = AppColors.solid;
        edgeColor = null;
        levelShadow = AppShadow.railItem;
      case GlassLevel.soft:
        fill = AppColors.soft;
        edgeColor = null;
        levelShadow = const [];
      case GlassLevel.selected:
        fill = AppColors.selected;
        edgeColor = null;
        levelShadow = AppShadow.selected;
    }

    Widget? content = child;
    if (padding != null) content = Padding(padding: padding!, child: content);
    if (alignment != null) {
      content = Align(alignment: alignment!, child: content);
    }

    if (onTap != null || onLongPress != null) {
      final dark = level == GlassLevel.selected;
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: borderRadius,
          splashColor: dark ? const Color(0x33FFFFFF) : const Color(0x14171717),
          highlightColor: dark
              ? const Color(0x1FFFFFFF)
              : const Color(0x0A171717),
          child: content,
        ),
      );
    }

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? fill,
        borderRadius: borderRadius,
        border: edge && edgeColor != null ? Border.all(color: edgeColor) : null,
      ),
      child: clip || (onTap != null || onLongPress != null)
          ? ClipRRect(borderRadius: borderRadius, child: content)
          : content,
    );

    if (blurred) {
      surface = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: surface,
        ),
      );
    }

    final shadows = shadow ?? levelShadow;
    if (shadows.isNotEmpty) {
      // Тень — только снаружи, как `box-shadow` в CSS. Обычная тень Flutter
      // ложится и под саму коробку; под полупрозрачным стеклом она видна
      // и делает его серым.
      surface = CustomPaint(
        painter: _OuterShadowPainter(radius: radius, shadows: shadows),
        child: surface,
      );
    }

    if (width != null || height != null) {
      surface = SizedBox(width: width, height: height, child: surface);
    }
    return surface;
  }
}

class _OuterShadowPainter extends CustomPainter {
  const _OuterShadowPainter({required this.radius, required this.shadows});

  final double radius;
  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    var reach = Rect.zero;
    for (final s in shadows) {
      reach = reach.expandToInclude(
        (Offset.zero & size)
            .shift(s.offset)
            .inflate(s.blurRadius * 2 + s.spreadRadius.abs()),
      );
    }
    canvas.save();
    canvas.clipPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(reach.expandToInclude(Offset.zero & size)),
        Path()..addRRect(box),
      ),
    );
    for (final s in shadows) {
      canvas.drawRRect(
        box.shift(s.offset).inflate(s.spreadRadius),
        s.toPaint(),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OuterShadowPainter old) =>
      old.radius != radius || old.shadows != shadows;
}

/// Карточка: стекло со скруглением 30 и полем 14.
///
/// То же, что [GlassSurface], с умолчаниями карточки — чтобы экран не
/// повторял их у каждой панели.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.g6),
    this.radius = AppRadius.card,
    this.width,
    this.height,
    this.blur,
    this.onTap,
    this.clip = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double? width;
  final double? height;
  final bool? blur;
  final VoidCallback? onTap;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      radius: radius,
      padding: padding,
      width: width,
      height: height,
      blur: blur,
      onTap: onTap,
      clip: clip,
      child: child,
    );
  }
}

import 'package:flutter/material.dart';
import 'glass_icons.dart';

import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';

/// Виды кнопки. Имена — от прежнего набора, вид — стиля «Стекло»: кнопка
/// теперь таблетка.
enum DsButtonVariant {
  /// Главное действие: красный градиент со свечением. Одна на экран.
  primary,

  /// Обычная кнопка: белая таблетка с мягкой тенью. Рамки нет.
  stroke,

  /// Без заливки и тени — третье по важности действие в плотной строке.
  ghost,

  /// Серая заливка: тихое действие внутри строки настроек.
  neutral,

  /// Опасное действие: красная подпись на бледно-красной таблетке.
  danger,
}

/// Высота кнопки: 48 px — обычная, 44 px — в плотной строке. Меньше 44 px
/// под палец не бывает (было 44 и 36).
enum DsButtonSize { md, sm }

class DsButton extends StatelessWidget {
  const DsButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = DsButtonVariant.stroke,
    this.size = DsButtonSize.md,
    this.icon,
    this.trailingIcon,
    this.expand = false,
    this.busy = false,
  });

  const DsButton.primary({
    super.key,
    required this.label,
    this.onPressed,
    this.size = DsButtonSize.md,
    this.icon,
    this.trailingIcon,
    this.expand = false,
    this.busy = false,
  }) : variant = DsButtonVariant.primary;

  final String label;
  final VoidCallback? onPressed;
  final DsButtonVariant variant;
  final DsButtonSize size;
  final IconData? icon;
  final IconData? trailingIcon;

  /// Stretch to the width of the parent instead of hugging the label.
  final bool expand;

  /// Swap the leading icon for a spinner and ignore taps.
  final bool busy;

  bool get _enabled => onPressed != null && !busy;

  double get _height =>
      size == DsButtonSize.md ? AppLayout.touchTarget : AppLayout.touchMin;
  double get _radius => _height / 2;
  EdgeInsets get _padding => EdgeInsets.symmetric(
    horizontal: size == DsButtonSize.md ? AppSpace.s4 : AppSpace.s3,
  );
  TextStyle get _labelStyle =>
      size == DsButtonSize.md ? AppStyle.labelSm : AppStyle.labelXs;
  double get _iconSize => size == DsButtonSize.md ? 18 : 16;

  bool get _isGradient => _enabled && variant == DsButtonVariant.primary;

  Color get _fill {
    if (!_enabled) {
      return variant == DsButtonVariant.ghost
          ? Colors.transparent
          : AppColors.soft;
    }
    switch (variant) {
      case DsButtonVariant.primary:
        // Под градиентом; виден, только если тот не нарисован.
        return AppColors.brand;
      case DsButtonVariant.stroke:
        return AppColors.solid;
      case DsButtonVariant.ghost:
        return Colors.transparent;
      case DsButtonVariant.neutral:
        return AppColors.soft2;
      case DsButtonVariant.danger:
        return AppColors.tint;
    }
  }

  Color get _foreground {
    if (!_enabled) return AppColors.textDisabled;
    switch (variant) {
      case DsButtonVariant.primary:
        return AppColors.onBrand;
      case DsButtonVariant.stroke:
      case DsButtonVariant.neutral:
        return AppColors.ink;
      case DsButtonVariant.ghost:
        return AppColors.ink2;
      case DsButtonVariant.danger:
        return AppColors.tintInk;
    }
  }

  List<BoxShadow>? get _shadow {
    if (!_enabled) return null;
    switch (variant) {
      case DsButtonVariant.primary:
        // Свечение главной кнопки, вполсилы: таких кнопок на старых
        // экранах бывает несколько рядом, и полное свечение сливалось бы.
        return const [
          BoxShadow(
            color: Color(0x47E5231A),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ];
      case DsButtonVariant.stroke:
        return AppShadow.inset;
      case DsButtonVariant.ghost:
      case DsButtonVariant.neutral:
      case DsButtonVariant.danger:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = _foreground;
    final labelStyle = _labelStyle.copyWith(
      color: fg,
      fontWeight: variant == DsButtonVariant.primary
          ? FontWeight.w800
          : FontWeight.w700,
    );

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy)
          SizedBox(
            width: _iconSize,
            height: _iconSize,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        else if (icon != null)
          GlassGlyph.of(icon, size: _iconSize, color: fg),
        if (busy || icon != null) const SizedBox(width: AppSpace.s2),
        Flexible(
          child: Text(
            label,
            style: labelStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (trailingIcon != null) ...[
          const SizedBox(width: AppSpace.s2),
          GlassGlyph.of(trailingIcon, size: _iconSize, color: fg),
        ],
      ],
    );

    final primary = variant == DsButtonVariant.primary;
    final button = Material(
      color: _fill,
      borderRadius: BorderRadius.circular(_radius),
      child: InkWell(
        onTap: _enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(_radius),
        splashColor: primary ? const Color(0x33FFFFFF) : null,
        highlightColor: primary ? const Color(0x1AFFFFFF) : null,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_radius),
            gradient: _isGradient
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.brandTop, AppColors.brandBottom],
                  )
                : null,
          ),
          child: Container(
            height: _height,
            padding: _padding,
            // Only an expanding button centres its content: a Container with
            // an alignment grows to whatever width the parent allows, so a
            // hugging button inside a Wrap or a stretched Column quietly took
            // the whole line. The row of stock actions is where that showed.
            alignment: expand ? Alignment.center : null,
            child: content,
          ),
        ),
      ),
    );

    // Тень — под кнопкой, отдельным слоем. В украшении Ink она ложилась
    // поверх заливки Material и серила белую таблетку.
    final shadow = _shadow;
    if (shadow == null) return button;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: shadow,
      ),
      child: button,
    );
  }
}

/// Кнопка из одного значка, без заливки: крестик панели, корзина в шапке.
/// Рябь круглая. Стеклянная круглая кнопка — `GlassIconButton`.
class DsIconButton extends StatelessWidget {
  const DsIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.size = AppLayout.touchTarget,
    this.iconSize = 20,
    this.color,
    this.badgeCount,
    this.showDot = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final double iconSize;
  final Color? color;

  /// Renders a count bubble on the top-right corner, as on the basket button.
  final int? badgeCount;

  /// Renders a plain unread dot instead of a count.
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    Widget button = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: SizedBox(
          width: size,
          height: size,
          child: GlassGlyph.of(
            icon,
            size: iconSize,
            color: enabled
                ? (color ?? AppColors.textSecondary)
                : AppColors.textDisabled,
          ),
        ),
      ),
    );

    if (badgeCount != null && badgeCount! > 0) {
      button = Stack(
        clipBehavior: Clip.none,
        children: [
          button,
          Positioned(
            top: 2,
            right: 0,
            child: Container(
              constraints: const BoxConstraints(minWidth: 20),
              height: 20,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.backgroundBrand,
                borderRadius: BorderRadius.circular(AppRadius.full),
                border: Border.all(
                  color: AppColors.backgroundTertiary,
                  width: 2,
                ),
              ),
              child: Text(
                badgeCount! > 99 ? '99+' : '$badgeCount',
                style: AppStyle.tag.copyWith(
                  color: AppColors.textOnBrand,
                  height: 1,
                ),
              ),
            ),
          ),
        ],
      );
    } else if (showDot) {
      button = Stack(
        clipBehavior: Clip.none,
        children: [
          button,
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.backgroundError,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.backgroundTertiary,
                  width: 2,
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

import 'package:flutter/material.dart';

import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';

/// Button variants from the AlignUI dashboard kit.
enum DsButtonVariant {
  /// Solid brand fill, white label. One per view.
  primary,

  /// White fill with a hairline ring. The default for secondary actions.
  stroke,

  /// No fill, no ring. For tertiary actions inside a dense row.
  ghost,

  /// Grey fill. The kit's bare `.btn`, used for destructive-but-not-scary
  /// actions like Delete inside a settings row.
  neutral,

  /// Red label on a soft red fill, for genuinely destructive actions.
  danger,
}

/// Button heights. The console mock enlarges the web kit's 36/30 to stay
/// thumb-friendly on a tablet.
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

  double get _height => size == DsButtonSize.md ? AppLayout.touchTarget : 36;
  double get _radius => size == DsButtonSize.md ? AppRadius.r10 : AppRadius.r8;
  EdgeInsets get _padding => EdgeInsets.symmetric(
    horizontal: size == DsButtonSize.md ? AppSpace.s4 : AppSpace.s3,
  );
  TextStyle get _labelStyle =>
      size == DsButtonSize.md ? AppStyle.labelSm : AppStyle.labelXs;
  double get _iconSize => size == DsButtonSize.md ? 18 : 16;

  Color get _fill {
    if (!_enabled) return AppColors.backgroundSecondary;
    switch (variant) {
      case DsButtonVariant.primary:
        return AppColors.backgroundBrand;
      case DsButtonVariant.stroke:
        return AppColors.backgroundTertiary;
      case DsButtonVariant.ghost:
        return Colors.transparent;
      case DsButtonVariant.neutral:
        return AppColors.backgroundSecondary;
      case DsButtonVariant.danger:
        return AppColors.backgroundErrorSoft;
    }
  }

  Color get _foreground {
    if (!_enabled) return AppColors.textDisabled;
    switch (variant) {
      case DsButtonVariant.primary:
        return AppColors.textOnBrand;
      case DsButtonVariant.stroke:
      case DsButtonVariant.neutral:
        return AppColors.textPrimary;
      case DsButtonVariant.ghost:
        return AppColors.textSecondary;
      case DsButtonVariant.danger:
        return AppColors.textError;
    }
  }

  BoxBorder? get _border => variant == DsButtonVariant.stroke
      ? Border.all(color: AppColors.borderDefault)
      : null;

  List<BoxShadow>? get _shadow {
    if (!_enabled) return null;
    switch (variant) {
      case DsButtonVariant.primary:
      case DsButtonVariant.stroke:
        return AppShadow.xs;
      case DsButtonVariant.ghost:
      case DsButtonVariant.neutral:
      case DsButtonVariant.danger:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = _foreground;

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
          Icon(icon, size: _iconSize, color: fg),
        if (busy || icon != null) const SizedBox(width: AppSpace.s2),
        Flexible(
          child: Text(
            label,
            style: _labelStyle.copyWith(color: fg),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (trailingIcon != null) ...[
          const SizedBox(width: AppSpace.s2),
          Icon(trailingIcon, size: _iconSize, color: fg),
        ],
      ],
    );

    return Material(
      color: _fill,
      borderRadius: BorderRadius.circular(_radius),
      child: InkWell(
        onTap: _enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(_radius),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_radius),
            border: _border,
            boxShadow: _shadow,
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
  }
}

/// A square icon-only button — the kit's `.icon-btn`.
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
      borderRadius: BorderRadius.circular(AppRadius.r10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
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
              constraints: const BoxConstraints(minWidth: 18),
              height: 18,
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
                style: AppStyle.b4Semibold.copyWith(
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

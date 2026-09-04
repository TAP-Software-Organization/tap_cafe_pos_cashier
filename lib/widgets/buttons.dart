import 'package:flutter/material.dart';

import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
// Kept in step by hand with the copy in the sibling app: the guest tablet
// and the till are meant to look like one product, so a token changed here
// is changed there too.
class AppPressable extends StatefulWidget {
  const AppPressable({
    super.key,
    required this.child,
    required this.onPressed,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.pressedScale = 0.97,
    this.pressedOffset = const Offset(0, 1),
  });

  final Widget child;
  final VoidCallback? onPressed;
  final BorderRadius borderRadius;
  final double pressedScale;
  final Offset pressedOffset;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value || widget.onPressed == null) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _isPressed ? widget.pressedScale : 1,
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: _isPressed
            ? Offset(
                widget.pressedOffset.dx / 100,
                widget.pressedOffset.dy / 100,
              )
            : Offset.zero,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onPressed,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            borderRadius: widget.borderRadius,
            splashColor: AppColors.primary.withValues(alpha: 0.12),
            highlightColor: AppColors.primary.withValues(alpha: 0.06),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class BistroButton extends StatelessWidget {
  const BistroButton({
    super.key,
    required this.onPressed,
    this.text,
    this.child,
    this.width,
    this.height,
    this.style,
    this.radius = AppRadius.r10,
    this.textAlign = TextAlign.center,
    this.color = AppColors.backgroundBrand,
    this.textColor,
    this.fontSize = 14,
    this.fontWeight = FontWeight.w500,
    this.padding = EdgeInsets.zero,
    this.boxShadow,
    this.bordered = false,
  });

  const BistroButton.primary({
    super.key,
    required this.onPressed,
    this.text,
    this.child,
    this.width,
    this.height,
    this.radius = AppRadius.r10,
    this.fontSize = 14,
    this.style,
    this.textAlign = TextAlign.center,
    this.color = AppColors.backgroundBrand,
    this.textColor = AppColors.textOnBrand,
    this.fontWeight = FontWeight.w500,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.boxShadow = AppShadow.xs,
    this.bordered = false,
  });

  const BistroButton.secondary({
    super.key,
    required this.onPressed,
    this.text,
    this.child,
    this.width,
    this.height,
    this.radius = AppRadius.r10,
    this.fontSize = 14,
    this.textAlign = TextAlign.center,
    this.color = AppColors.backgroundTertiary,
    this.textColor = AppColors.textPrimary,
    this.fontWeight = FontWeight.w500,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.style,
    this.boxShadow = AppShadow.xs,
    this.bordered = true,
  });

  final String? text;
  final Widget? child;
  final VoidCallback onPressed;
  final Color color;

  /// The label's colour. Null on the plain constructor, where it is worked
  /// out from the fill — that constructor exists to be handed an arbitrary
  /// `color`, and a fixed default is how a white label ended up on a white
  /// button.
  final Color? textColor;
  final double? width;
  final double? height;
  final double radius;
  final double fontSize;
  final FontWeight fontWeight;
  final TextAlign textAlign;
  final EdgeInsets padding;
  final List<BoxShadow>? boxShadow;
  final TextStyle? style;

  /// Draws the hairline ring the design gives white-filled buttons.
  final bool bordered;

  /// What the label is painted in, in order of who gets to decide: the caller
  /// naming a colour outright, then a colour carried by the style it passed
  /// (the red on a delete), and failing both, whatever the fill can carry.
  Color get _labelColor {
    if (textColor != null) return textColor!;
    if (style?.color != null) return style!.color!;
    return color.computeLuminance() > 0.5
        ? AppColors.textPrimary
        : AppColors.textOnBrand;
  }

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onPressed: onPressed,
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: width,
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
          border: bordered ? Border.all(color: AppColors.borderDefault) : null,
          boxShadow: boxShadow,
        ),
        child: Center(
          child:
              child ??
              Text(
                text ?? '',
                textAlign: textAlign,
                // A style passed in is for size and weight; without an
                // explicit colour it would otherwise inherit the near-black
                // Flutter gives page text, which is unreadable on a brand
                // fill and looks deliberate.
                style:
                    (style ??
                            AppStyle.labelSm.copyWith(
                              fontSize: fontSize,
                              fontWeight: fontWeight,
                            ))
                        .copyWith(color: _labelColor),
              ),
        ),
      ),
    );
  }
}

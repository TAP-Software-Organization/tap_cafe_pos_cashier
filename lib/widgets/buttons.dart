import 'package:baytown_admin/utils/colors.dart';
import 'package:flutter/material.dart';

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
    this.radius = 50,
    this.textAlign = TextAlign.center,
    this.color = AppColors.primary,
    this.textColor = AppColors.textBlack,
    this.fontSize = 24,
    this.fontWeight = FontWeight.w600,
    this.padding = EdgeInsets.zero,
    this.boxShadow,
  });

  const BistroButton.primary({
    super.key,
    required this.onPressed,
    this.text,
    this.child,
    this.width,
    this.height,
    this.radius = 50,
    this.fontSize = 24,
    this.style,
    this.textAlign = TextAlign.center,
    this.color = AppColors.primary,
    this.textColor = AppColors.textBlack,
    this.fontWeight = FontWeight.w600,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
    this.boxShadow = const [
      BoxShadow(
        color: AppColors.primaryShadow,
        blurRadius: 0,
        offset: Offset(0, 3),
      ),
    ],
  });

  const BistroButton.secondary({
    super.key,
    required this.onPressed,
    this.text,
    this.child,
    this.width,
    this.height,
    this.radius = 50,
    this.fontSize = 24,
    this.textAlign = TextAlign.center,
    this.color = AppColors.white,
    this.textColor = AppColors.textBlack,
    this.fontWeight = FontWeight.w600,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
    this.style,
    this.boxShadow = const [
      BoxShadow(
        color: AppColors.secondaryShadow,
        blurRadius: 0,
        offset: Offset(0, 3),
      ),
    ],
  });

  final String? text;
  final Widget? child;
  final VoidCallback onPressed;
  final Color color;
  final Color textColor;
  final double? width;
  final double? height;
  final double radius;
  final double fontSize;
  final FontWeight fontWeight;
  final TextAlign textAlign;
  final EdgeInsets padding;
  final List<BoxShadow>? boxShadow;
  final TextStyle? style;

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
          boxShadow: boxShadow,
        ),
        child: Center(
          child:
              child ??
              Text(
                text ?? '',
                textAlign: textAlign,
                style:
                    style ??
                    TextStyle(
                      color: textColor,
                      fontSize: fontSize,
                      fontWeight: fontWeight,
                    ),
              ),
        ),
      ),
    );
  }
}

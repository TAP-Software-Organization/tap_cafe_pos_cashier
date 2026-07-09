import 'package:baytown_admin/utils/colors.dart';
import 'package:flutter/material.dart';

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
        offset: const Offset(0, 3),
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
        offset: const Offset(0, 3),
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
    return GestureDetector(
      onTap: onPressed,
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

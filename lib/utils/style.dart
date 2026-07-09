import 'package:flutter/material.dart';

/// Bistro-Tablet text styles (Inter Display, percent letter spacing).
class AppStyle {
  static const String fontFamily = 'InterDisplay';

  static double _letterSpacing(double fontSize, double percent) {
    return 0;
  }

  // H1 — 40px, -1%
  static TextStyle get h1Regular => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 40,
    letterSpacing: _letterSpacing(40, -1),
  );

  static TextStyle get h1Medium => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 40,
    letterSpacing: _letterSpacing(40, -1),
  );

  static TextStyle get h1Semibold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 40,
    letterSpacing: _letterSpacing(40, -1),
  );

  static TextStyle get h1Bold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 40,
    letterSpacing: _letterSpacing(40, -1),
  );

  // H2 — 32px, -2%
  static TextStyle get h2Regular => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 32,
    letterSpacing: _letterSpacing(32, -2),
  );

  static TextStyle get h2Medium => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 32,
    letterSpacing: _letterSpacing(32, -2),
  );

  static TextStyle get h2Semibold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 32,
    letterSpacing: _letterSpacing(32, -2),
  );

  static TextStyle get h2Bold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 32,
    letterSpacing: _letterSpacing(32, -2),
  );

  // H3 — 24px, -2%
  static TextStyle get h3Regular => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 24,
    letterSpacing: _letterSpacing(24, -2),
  );

  static TextStyle get h3Medium => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 24,
    letterSpacing: _letterSpacing(24, -2),
  );

  static TextStyle get h3Semibold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 24,
    letterSpacing: _letterSpacing(24, -2),
  );

  static TextStyle get h3Bold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 24,
    letterSpacing: _letterSpacing(24, -2),
  );

  // H4 — 20px, -1%
  static TextStyle get h4Regular => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 20,
    letterSpacing: _letterSpacing(20, -1),
  );

  static TextStyle get h4Medium => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 20,
    letterSpacing: _letterSpacing(20, -1),
  );

  static TextStyle get h4Semibold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 20,
    letterSpacing: _letterSpacing(20, -1),
  );

  static TextStyle get h4Bold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 20,
    letterSpacing: _letterSpacing(20, -1),
  );

  // H5 — 18px, -1%
  static TextStyle get h5Regular => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 18,
    letterSpacing: _letterSpacing(18, -1),
  );

  static TextStyle get h5Medium => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 18,
    letterSpacing: _letterSpacing(18, -1),
  );

  static TextStyle get h5Semibold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 18,
    letterSpacing: _letterSpacing(18, -1),
  );

  static TextStyle get h5Bold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 18,
    letterSpacing: _letterSpacing(18, -1),
  );

  // B1 — 16px, -1%
  static TextStyle get b1Regular => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 16,
    letterSpacing: _letterSpacing(16, -1),
  );

  static TextStyle get b1Medium => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16,
    letterSpacing: _letterSpacing(16, -1),
  );

  static TextStyle get b1Semibold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 16,
    letterSpacing: _letterSpacing(16, -1),
  );

  static TextStyle get b1Bold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 16,
    letterSpacing: _letterSpacing(16, -1),
  );

  // B2 — 14px, -1%
  static TextStyle get b2Regular => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 14,
    letterSpacing: _letterSpacing(14, -1),
  );

  static TextStyle get b2Medium => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 14,
    letterSpacing: _letterSpacing(14, -1),
  );

  static TextStyle get b2Semibold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 14,
    letterSpacing: _letterSpacing(14, -1),
  );

  static TextStyle get b2Bold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 14,
    letterSpacing: _letterSpacing(14, -1),
  );

  // B3 — 12px, -1%
  static TextStyle get b3Regular => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w400,
    fontSize: 12,
    letterSpacing: _letterSpacing(12, -1),
  );

  static TextStyle get b3Medium => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 12,
    letterSpacing: _letterSpacing(12, -1),
  );

  static TextStyle get b3Semibold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 12,
    letterSpacing: _letterSpacing(12, -1),
  );

  static TextStyle get b3Bold => TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 12,
    letterSpacing: _letterSpacing(12, -1),
  );

  static TextStyle get textStyle => b2Regular;
}

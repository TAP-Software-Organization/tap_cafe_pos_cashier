import 'package:flutter/material.dart';

// Kept in step by hand with the copy in the sibling app: the guest tablet
// and the till are meant to look like one product, so a token changed here
// is changed there too.
/// Type scale ported from the AlignUI design system the apps were drawn against.
///
/// The existing H1–H5 / B1–B3 names are kept so screens do not have to change;
/// their sizes already lined up with AlignUI's. What is new is that letter
/// spacing and line height are real values rather than defaults, and that the
/// AlignUI names (label/para/sub/title) are available for new components.
///
/// The design specifies Inter for body and Inter Display for titles. Only
/// Inter Display is bundled, and it is used for both — the two cuts differ
/// mainly in optical sizing at large display sizes.
class AppStyle {
  static const String fontFamily = 'InterDisplay';

  /// AlignUI expresses tracking as a percentage of the font size; Flutter wants
  /// logical pixels.
  static double _letterSpacing(double fontSize, double percent) {
    return fontSize * percent / 100;
  }

  static TextStyle _style({
    required double size,
    required FontWeight weight,
    required double lineHeight,
    required double trackingPercent,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontWeight: weight,
    fontSize: size,
    height: lineHeight / size,
    letterSpacing: _letterSpacing(size, trackingPercent),
  );

  // ---------------------------------------------------------------- headings

  // H1 — 40px / 48, -1%
  static TextStyle get h1Regular => _style(
    size: 40,
    weight: FontWeight.w400,
    lineHeight: 48,
    trackingPercent: -1,
  );
  static TextStyle get h1Medium =>
      h1Regular.copyWith(fontWeight: FontWeight.w500);
  static TextStyle get h1Semibold =>
      h1Regular.copyWith(fontWeight: FontWeight.w600);
  static TextStyle get h1Bold =>
      h1Regular.copyWith(fontWeight: FontWeight.w700);

  // H2 — 32px / 40, -0.5%
  static TextStyle get h2Regular => _style(
    size: 32,
    weight: FontWeight.w400,
    lineHeight: 40,
    trackingPercent: -0.5,
  );
  static TextStyle get h2Medium =>
      h2Regular.copyWith(fontWeight: FontWeight.w500);
  static TextStyle get h2Semibold =>
      h2Regular.copyWith(fontWeight: FontWeight.w600);
  static TextStyle get h2Bold =>
      h2Regular.copyWith(fontWeight: FontWeight.w700);

  // H3 — 24px / 32, 0
  static TextStyle get h3Regular => _style(
    size: 24,
    weight: FontWeight.w400,
    lineHeight: 32,
    trackingPercent: 0,
  );
  static TextStyle get h3Medium =>
      h3Regular.copyWith(fontWeight: FontWeight.w500);
  static TextStyle get h3Semibold =>
      h3Regular.copyWith(fontWeight: FontWeight.w600);
  static TextStyle get h3Bold =>
      h3Regular.copyWith(fontWeight: FontWeight.w700);

  // H4 — 20px / 28, 0
  static TextStyle get h4Regular => _style(
    size: 20,
    weight: FontWeight.w400,
    lineHeight: 28,
    trackingPercent: 0,
  );
  static TextStyle get h4Medium =>
      h4Regular.copyWith(fontWeight: FontWeight.w500);
  static TextStyle get h4Semibold =>
      h4Regular.copyWith(fontWeight: FontWeight.w600);
  static TextStyle get h4Bold =>
      h4Regular.copyWith(fontWeight: FontWeight.w700);

  // H5 — 18px / 24, -1.5%
  static TextStyle get h5Regular => _style(
    size: 18,
    weight: FontWeight.w400,
    lineHeight: 24,
    trackingPercent: -1.5,
  );
  static TextStyle get h5Medium =>
      h5Regular.copyWith(fontWeight: FontWeight.w500);
  static TextStyle get h5Semibold =>
      h5Regular.copyWith(fontWeight: FontWeight.w600);
  static TextStyle get h5Bold =>
      h5Regular.copyWith(fontWeight: FontWeight.w700);

  // ------------------------------------------------------------------- body

  // B1 — 16px / 24, -1.1%
  static TextStyle get b1Regular => _style(
    size: 16,
    weight: FontWeight.w400,
    lineHeight: 24,
    trackingPercent: -1.1,
  );
  static TextStyle get b1Medium =>
      b1Regular.copyWith(fontWeight: FontWeight.w500);
  static TextStyle get b1Semibold =>
      b1Regular.copyWith(fontWeight: FontWeight.w600);
  static TextStyle get b1Bold =>
      b1Regular.copyWith(fontWeight: FontWeight.w700);

  // B2 — 14px / 20, -0.6%
  static TextStyle get b2Regular => _style(
    size: 14,
    weight: FontWeight.w400,
    lineHeight: 20,
    trackingPercent: -0.6,
  );
  static TextStyle get b2Medium =>
      b2Regular.copyWith(fontWeight: FontWeight.w500);
  static TextStyle get b2Semibold =>
      b2Regular.copyWith(fontWeight: FontWeight.w600);
  static TextStyle get b2Bold =>
      b2Regular.copyWith(fontWeight: FontWeight.w700);

  // B3 — 12px / 16, 0
  static TextStyle get b3Regular => _style(
    size: 12,
    weight: FontWeight.w400,
    lineHeight: 16,
    trackingPercent: 0,
  );
  static TextStyle get b3Medium =>
      b3Regular.copyWith(fontWeight: FontWeight.w500);
  static TextStyle get b3Semibold =>
      b3Regular.copyWith(fontWeight: FontWeight.w600);
  static TextStyle get b3Bold =>
      b3Regular.copyWith(fontWeight: FontWeight.w700);

  // B4 — 11px / 14, 0. New: the design leans on 11px for badge and meta text.
  static TextStyle get b4Regular => _style(
    size: 11,
    weight: FontWeight.w400,
    lineHeight: 14,
    trackingPercent: 0,
  );
  static TextStyle get b4Medium =>
      b4Regular.copyWith(fontWeight: FontWeight.w500);
  static TextStyle get b4Semibold =>
      b4Regular.copyWith(fontWeight: FontWeight.w600);

  // ---------------------------------------------------- AlignUI aliases

  /// Titles (Inter Display, 500).
  static TextStyle get titleH5 => h3Medium;
  static TextStyle get titleH6 => h4Medium;

  /// Labels — UI text that names a control (Inter, 500).
  static TextStyle get labelLg => h5Medium;
  static TextStyle get labelMd => b1Medium;
  static TextStyle get labelSm => b2Medium;
  static TextStyle get labelXs => b3Medium;

  /// Paragraphs — prose and values (Inter, 400).
  static TextStyle get paraLg => _style(
    size: 18,
    weight: FontWeight.w400,
    lineHeight: 32,
    trackingPercent: -1.5,
  );
  static TextStyle get paraMd => b1Regular;
  static TextStyle get paraSm => b2Regular;
  static TextStyle get paraXs => b3Regular;

  /// Subheadings — tracked-out uppercase section labels (Inter, 500).
  /// Pair with `text-transform: uppercase`; Flutter has no such property, so
  /// uppercase the string at the call site.
  static TextStyle get subSm => _style(
    size: 14,
    weight: FontWeight.w500,
    lineHeight: 20,
    trackingPercent: 6,
  );
  static TextStyle get subXs => _style(
    size: 12,
    weight: FontWeight.w500,
    lineHeight: 16,
    trackingPercent: 4,
  );
  static TextStyle get sub2xs => _style(
    size: 11,
    weight: FontWeight.w500,
    lineHeight: 12,
    trackingPercent: 2,
  );

  static TextStyle get textStyle => b2Regular;
}

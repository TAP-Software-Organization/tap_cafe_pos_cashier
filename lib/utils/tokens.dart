import 'package:flutter/material.dart';

import 'colors.dart';

// Kept in step by hand with the copy in the sibling app: the guest tablet
// and the till are meant to look like one product, so a token changed here
// is changed there too.
/// Radii, shadows and spacing from the AlignUI design system.
///
/// Kept apart from [AppColors] and [AppStyle] so a screen can reach for one
/// without pulling in the others.
class AppRadius {
  const AppRadius._();

  static const double r2 = 2;
  static const double r4 = 4;
  static const double r6 = 6;
  static const double r8 = 8;
  static const double r10 = 10;
  static const double r12 = 12;
  static const double r14 = 14;
  static const double r16 = 16;
  static const double r20 = 20;
  static const double r24 = 24;
  static const double full = 999;

  static BorderRadius all(double r) => BorderRadius.circular(r);
}

class AppShadow {
  const AppShadow._();

  static const List<BoxShadow> xs = [
    BoxShadow(
      color: Color(0x080A0D14), // rgba(10,13,20,.03)
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> sm = [
    BoxShadow(
      color: Color(0x0A1B1C1D), // rgba(27,28,29,.04)
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> md = [
    BoxShadow(
      color: Color(0x1A0E121B), // rgba(14,18,27,.10)
      blurRadius: 32,
      spreadRadius: -12,
      offset: Offset(0, 16),
    ),
  ];

  /// `--shadow-card`: a hairline ring plus two soft drops. The ring is what
  /// separates a panel from the page, so it matters more than the blur.
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x0A171717), blurRadius: 0, spreadRadius: 1),
    BoxShadow(color: Color(0x0A1B1C1D), blurRadius: 4, offset: Offset(0, 2)),
    BoxShadow(
      color: Color(0x0F0E121B),
      blurRadius: 24,
      spreadRadius: -4,
      offset: Offset(0, 8),
    ),
  ];

  /// Panels inside the dashboard kit carry a lighter ring than a floating card.
  static const List<BoxShadow> panel = [
    BoxShadow(color: Color(0x08171717), blurRadius: 0, spreadRadius: 1),
    BoxShadow(color: Color(0x080A0D14), blurRadius: 2, offset: Offset(0, 1)),
  ];

  /// Right-hand drawers and modal sheets.
  static const List<BoxShadow> overlay = [
    BoxShadow(
      color: Color(0x1F0E121B),
      blurRadius: 48,
      spreadRadius: -12,
      offset: Offset(-8, 0),
    ),
  ];

  static List<BoxShadow> buttonStroke = const [
    BoxShadow(color: Color(0x080A0D14), blurRadius: 2, offset: Offset(0, 1)),
  ];
}

class AppSpace {
  const AppSpace._();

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

/// Fixed measurements the console layout depends on.
class AppLayout {
  const AppLayout._();

  /// Page header height.
  static const double headerHeight = 76;

  /// A control a finger has to hit on a tablet. The web kit's 36px controls are
  /// enlarged throughout the console mock for exactly this reason.
  static const double touchTarget = 44;

  /// Sidebar width. The kit specifies 260; the console adds a user card and
  /// Turkmen labels, which need a little more room.
  static const double sidebarWidth = 268;

  /// Collapsed rail: icon plus its hit area, nothing else.
  static const double sidebarRailWidth = 72;

  /// Width of a right-hand drawer.
  static const double drawerWidth = 460;

  /// Width of the wider drawers (basket, dish view).
  static const double drawerWideWidth = 520;

  /// The scrim behind a drawer.
  static const Color scrim = Color(0x66171717);
}

/// The scrim colour used behind modal surfaces.
const Color kScrimColor = AppLayout.scrim;

/// Convenience decoration for a white panel.
BoxDecoration panelDecoration({
  double radius = AppRadius.r14,
  Color? color,
  List<BoxShadow>? shadow,
}) => BoxDecoration(
  color: color ?? AppColors.backgroundTertiary,
  borderRadius: BorderRadius.circular(radius),
  boxShadow: shadow ?? AppShadow.panel,
);

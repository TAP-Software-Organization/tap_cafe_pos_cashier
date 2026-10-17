import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The Zakazet brand, drawn from the designer's SVGs (brand/zakazet in the
/// backend repo). Not to be confused with the cafe's own logo on the receipt —
/// that one is uploaded by the cafe and has nothing to do with these.
abstract final class ZakazetAssets {
  /// Lockup: the red brush-stroke Z, "zakaz" in ink, "et" in red.
  static const logo = 'assets/brand/zakazet_logo.svg';

  /// App icon: the white Z on a red square.
  static const appIcon = 'assets/brand/zakazet_app_icon.svg';
}

/// The app icon as a rounded tile, the way it sits on a home screen.
class ZakazetAppIcon extends StatelessWidget {
  const ZakazetAppIcon({super.key, required this.size, required this.radius});

  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SvgPicture.asset(
        ZakazetAssets.appIcon,
        width: size,
        height: size,
        semanticsLabel: 'Zakazet',
      ),
    );
  }
}

/// The full Zakazet lockup at a given height; the width follows the artwork.
class ZakazetLogo extends StatelessWidget {
  const ZakazetLogo({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      ZakazetAssets.logo,
      height: height,
      semanticsLabel: 'Zakazet',
    );
  }
}

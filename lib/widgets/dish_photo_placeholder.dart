import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../utils/colors.dart';

/// The app icon, drawn small enough to stand in for something else.
///
/// Given a [size] it uses it; given none, it takes a share of whatever box it
/// is handed, within what still reads as the mark and not as a stamp.
class ZakazetMark extends StatelessWidget {
  const ZakazetMark({super.key, this.size});

  final double? size;

  /// The same file the launcher icon is cut from, so the slot and the icon on
  /// the home screen are one thing.
  static const asset = 'assets/brand/zakazet_app_icon.svg';

  @override
  Widget build(BuildContext context) {
    final fixed = size;
    if (fixed != null) return _mark(fixed);
    return LayoutBuilder(
      builder: (context, constraints) {
        final box = constraints.biggest.shortestSide;
        // A slot with no bounds gives no share to take. The line thumbnails
        // are the smallest real one, so their size is the safe answer.
        final side = box.isFinite
            ? (box * 0.38).clamp(18.0, 64.0).toDouble()
            : 22.0;
        return _mark(side);
      },
    );
  }

  /// Centred, and sized from the outside as well as the inside. A slot that
  /// hands down a tight size — a thumbnail box, an error slot inside a fixed
  /// square — would otherwise stretch the mark to fill it, and so would the
  /// picture itself in the moment before the file is decoded.
  Widget _mark(double side) => Center(
    child: SizedBox(
      width: side,
      height: side,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(side * 0.22),
        child: SvgPicture.asset(asset, width: side, height: side),
      ),
    ),
  );
}

/// What stands where a dish or combo photo should be: none was uploaded, or
/// the one that was did not arrive.
///
/// It used to be a fork and knife on a grey ground — a glyph saying the thing
/// on the card is food, which the name, the price and the rest of the screen
/// say already. The mark says whose app this is, the way the icon on the home
/// screen does, and an empty slot reads as meant rather than broken.
///
/// [markSize] is for the places that sized the old glyph themselves; left out,
/// the mark sizes itself to the slot.
class DishPhotoPlaceholder extends StatelessWidget {
  const DishPhotoPlaceholder({super.key, this.markSize});

  final double? markSize;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.backgroundSecondary,
    child: Center(child: ZakazetMark(size: markSize)),
  );
}

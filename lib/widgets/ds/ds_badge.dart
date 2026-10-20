import 'package:flutter/material.dart';

import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';

/// Tone of a badge or pill. Each tone pairs a soft fill with a text colour dark
/// enough to read on it — the design's own pairings sit around 2–3:1, so the
/// text tones here come from a darker step of the same ramp.
enum DsTone { neutral, brand, success, warning, error, info, feature }

extension DsToneColors on DsTone {
  Color get fill {
    switch (this) {
      case DsTone.neutral:
        return AppColors.backgroundSecondary;
      case DsTone.brand:
        return AppColors.backgroundBrandSoft;
      case DsTone.success:
        return AppColors.backgroundSuccessSoft;
      case DsTone.warning:
        return AppColors.backgroundWarningSoft;
      case DsTone.error:
        return AppColors.backgroundErrorSoft;
      case DsTone.info:
        return AppColors.backgroundInfoSoft;
      case DsTone.feature:
        return const Color(0xFFF1ECFE);
    }
  }

  Color get foreground {
    switch (this) {
      case DsTone.neutral:
        return AppColors.textSecondary;
      case DsTone.brand:
        return AppColors.primary900;
      case DsTone.success:
        return AppColors.textSuccess;
      case DsTone.warning:
        return AppColors.textWarning;
      case DsTone.error:
        return AppColors.textError;
      case DsTone.info:
        return AppColors.info700;
      case DsTone.feature:
        return AppColors.feature800;
    }
  }

  /// Only the neutral pill is outlined in the kit.
  Color? get border => this == DsTone.neutral ? AppColors.borderDefault : null;
}

/// A rounded status badge — the kit's `.badge-green` / `.badge-yellow` family.
class DsBadge extends StatelessWidget {
  const DsBadge({
    super.key,
    required this.label,
    this.tone = DsTone.neutral,
    this.showDot = false,
    this.icon,
    this.maxWidth,
  });

  final String label;
  final DsTone tone;

  /// The small leading dot the kit uses on live-state badges.
  final bool showDot;
  final IconData? icon;

  /// Caps the badge's width; the label is cut short with an ellipsis rather
  /// than overflowing. Null hugs the label, as every badge always has.
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final fg = tone.foreground;
    final text = Text(
      label,
      style: AppStyle.b4Medium.copyWith(color: fg),
      maxLines: maxWidth == null ? null : 1,
      overflow: maxWidth == null ? null : TextOverflow.ellipsis,
    );
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: tone.border == null ? null : Border.all(color: tone.border!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          if (maxWidth == null) text else Flexible(child: text),
        ],
      ),
    );
    if (maxWidth == null) return badge;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth!),
      child: badge,
    );
  }
}

/// A squared-off chip — the kit's `.pill`. Used for counts, tags and the
/// slot/extra chips on an order line.
class DsPill extends StatelessWidget {
  const DsPill({
    super.key,
    required this.label,
    this.tone = DsTone.neutral,
    this.icon,
  });

  final String label;
  final DsTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = tone.foreground;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: BorderRadius.circular(AppRadius.r6),
        border: tone.border == null ? null : Border.all(color: tone.border!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          // Shrinks instead of widening its row: a pill in a narrow column
          // used to push the whole card past the panel it sat in.
          Flexible(
            child: Text(
              label,
              style: AppStyle.b4Medium.copyWith(color: fg),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// The square, softly-tinted icon tile that fronts a dish, printer or table row.
class DsIconTile extends StatelessWidget {
  const DsIconTile({
    super.key,
    required this.icon,
    this.tone = DsTone.neutral,
    this.size = 40,
    this.radius = AppRadius.r10,
  });

  final IconData icon;
  final DsTone tone;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: BorderRadius.circular(radius),
        border: tone.border == null ? null : Border.all(color: tone.border!),
      ),
      child: Icon(icon, size: size * 0.5, color: tone.foreground),
    );
  }
}

/// A circular monogram — staff rows and the sidebar user card.
class DsAvatar extends StatelessWidget {
  const DsAvatar({
    super.key,
    required this.initials,
    this.size = 40,
    this.tone = DsTone.brand,
  });

  final String initials;
  final double size;
  final DsTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tone.fill, shape: BoxShape.circle),
      child: Text(
        initials,
        style: AppStyle.labelSm.copyWith(color: tone.foreground),
      ),
    );
  }
}

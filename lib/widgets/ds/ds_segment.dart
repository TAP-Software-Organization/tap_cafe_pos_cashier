import 'package:flutter/material.dart';

import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../side_scroll.dart';

/// One choice in a [DsSegment].
class DsSegmentItem<T> {
  const DsSegmentItem({
    required this.value,
    required this.label,
    this.color,
    this.badge,
  });

  final T value;
  final String label;

  /// Tints the label while the item is *not* selected. The orders filter uses
  /// this so PENDING reads amber and CANCELLED reads red at a glance.
  final Color? color;

  /// A count rendered after the label.
  final int? badge;
}

/// The kit's `.segment`: a group of pills on a grey track, one raised.
///
/// Scrolls horizontally when the items do not fit rather than squeezing them —
/// the labels are translated, and Turkmen runs long.
class DsSegment<T> extends StatelessWidget {
  const DsSegment({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.compact = false,
  });

  final List<DsSegmentItem<T>> items;
  final T value;
  final ValueChanged<T> onChanged;

  /// Uses the web kit's tighter 30px height instead of a touch-sized one.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final height = compact ? 34.0 : AppLayout.touchTarget;
    return SideScroll(
      builder: (context, controller) => SingleChildScrollView(
        controller: controller,
        scrollDirection: Axis.horizontal,
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppColors.backgroundTertiary,
            borderRadius: BorderRadius.circular(AppRadius.r12),
            border: Border.all(color: AppColors.borderDefault),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in items)
                _SegmentButton<T>(
                  item: item,
                  selected: item.value == value,
                  height: height - 6,
                  onTap: () => onChanged(item.value),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentButton<T> extends StatelessWidget {
  const _SegmentButton({
    required this.item,
    required this.selected,
    required this.height,
    required this.onTap,
  });

  final DsSegmentItem<T> item;
  final bool selected;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? AppColors.textOnBrand
        : (item.color ?? AppColors.textSecondary);

    return Padding(
      padding: const EdgeInsets.only(right: 2),
      child: Material(
        color: selected ? AppColors.backgroundBrand : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.r10),
          child: Container(
            height: height,
            constraints: const BoxConstraints(minWidth: 64),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.r10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.label,
                  style: AppStyle.labelSm.copyWith(color: fg),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (item.badge != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    '${item.badge}',
                    style: AppStyle.b4Medium.copyWith(
                      color: selected
                          ? AppColors.textOnBrand
                          : AppColors.textFaint,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The large pill chips above the menu grid — bigger than a segment item and
/// filled with the brand colour when picked.
class DsChoiceChip extends StatelessWidget {
  const DsChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.offer,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  /// Ростом пониже и уже по бокам — для экрана, где полоса категорий делит
  /// место с открытой корзиной.
  final bool compact;

  /// What the whole section is on offer for — "−20%", "2 + 1". Null when
  /// nothing covers it. One pill: a tab is read at a glance, and two offers
  /// on it read as none.
  final String? offer;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.textOnBrand : AppColors.textSecondary;
    return Material(
      color: selected
          ? AppColors.backgroundBrand
          : AppColors.backgroundTertiary,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(
              color: selected
                  ? AppColors.backgroundBrand
                  : AppColors.borderDefault,
            ),
          ),
          child: Container(
            height: compact ? 34 : 48,
            padding: EdgeInsets.symmetric(
              horizontal: compact ? AppSpace.s3 : AppSpace.s5,
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: (compact ? AppStyle.labelXs : AppStyle.labelSm)
                      .copyWith(color: fg),
                ),
                if (count != null) ...[
                  const SizedBox(width: AppSpace.s2),
                  Text(
                    '$count',
                    style: AppStyle.b3Medium.copyWith(
                      color: selected
                          ? AppColors.textOnBrand.withValues(alpha: 0.7)
                          : AppColors.textFaint,
                    ),
                  ),
                ],
                if (offer != null) ...[
                  const SizedBox(width: AppSpace.s2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      // Its own colour on a selected tab too: the pill has to
                      // read as an offer, not as part of the tab it sits on.
                      color: AppColors.accentBrand,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                    child: Text(
                      offer!,
                      style: AppStyle.b3Semibold.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The 54×30 pill switch used on every settings row.
class DsSwitch extends StatelessWidget {
  const DsSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final track = !enabled
        ? AppColors.backgroundSub
        : value
        ? AppColors.backgroundSuccess
        : AppColors.backgroundSub;

    return Semantics(
      label: semanticLabel,
      toggled: value,
      child: GestureDetector(
        onTap: enabled ? () => onChanged!(!value) : null,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          // Pad the hit area out to a finger without growing the visual.
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            width: 54,
            height: 30,
            decoration: BoxDecoration(
              color: track,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                  boxShadow: AppShadow.xs,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

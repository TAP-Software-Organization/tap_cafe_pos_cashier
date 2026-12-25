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

/// Переключатель: таблетки в общей стеклянной полосе, выбранная — чёрная.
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

  /// Пониже — для плотной шапки. Не ниже 44 px: это всё ещё под палец.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final height = compact ? AppLayout.touchMin : AppLayout.touchTarget;
    return SideScroll(
      builder: (context, controller) => SingleChildScrollView(
        controller: controller,
        scrollDirection: Axis.horizontal,
        child: Container(
          padding: const EdgeInsets.all(3),
          // Стекло без размытия: полоса часто лежит внутри карточки, и
          // размывать под ней нечего.
          decoration: BoxDecoration(
            color: AppColors.glassFallback,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: AppColors.glassEdge),
            boxShadow: AppShadow.inset,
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
    // Выбранное — чёрное, не красное: красный на экране один, и это
    // главная кнопка.
    final fg = selected ? AppColors.onSelected : (item.color ?? AppColors.ink);

    return Padding(
      padding: const EdgeInsets.only(right: 2),
      child: Material(
        color: selected ? AppColors.selected : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Container(
            height: height,
            constraints: const BoxConstraints(minWidth: 64),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.label,
                  style: AppStyle.labelSm.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (item.badge != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    '${item.badge}',
                    style: AppStyle.b4Regular.copyWith(
                      color: selected
                          ? AppColors.onSelectedMuted
                          : AppColors.ink3,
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

/// Вкладка-таблетка над сеткой меню: стеклянная, выбранная — чёрная с
/// тенью.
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
    final fg = selected ? AppColors.onSelected : AppColors.ink;
    // Тень — отдельным слоем под таблеткой, а не в украшении Ink: там она
    // легла бы поверх заливки.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.full),
        boxShadow: selected ? AppShadow.selected : AppShadow.inset,
      ),
      child: _chip(fg),
    );
  }

  Widget _chip(Color fg) {
    return Material(
      color: selected ? AppColors.selected : AppColors.solid,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Container(
            height: compact ? AppLayout.touchMin : AppLayout.control,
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
                      .copyWith(
                        color: fg,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w700,
                      ),
                ),
                if (count != null) ...[
                  const SizedBox(width: AppSpace.s2),
                  Text(
                    '$count',
                    style: AppStyle.b3Regular.copyWith(
                      color: selected
                          ? AppColors.onSelectedMuted
                          : AppColors.ink3,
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

/// Выключатель 58×34: включён — зелёный. Зона нажатия — 44 px по высоте.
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
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            width: 58,
            height: 34,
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
                width: 26,
                height: 26,
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

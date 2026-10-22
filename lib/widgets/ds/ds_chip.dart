import 'package:flutter/material.dart';

import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';

/// A small pill that says what something is set to, and lets it be unset.
///
/// Material's `FilterChip` and `ChoiceChip` came with the default theme — grey
/// fills, near-black labels, a drop shadow of their own — and a screenful of
/// them read as a wall rather than as a choice. This one is the kit's: a
/// hairline ring when it is off, brand-tinted with a tick when it is on, and
/// the label never darker than the text around it.
class DsTagChip extends StatelessWidget {
  const DsTagChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.onRemove,
    this.caption,
    this.showCheck = true,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// Shows a × at the end. A chip that can be taken off says so; one that
  /// cannot — the last category a dish is in — simply has no ×.
  final VoidCallback? onRemove;

  /// A quieter second half: what a size adds to the price, that a station's
  /// printer is off.
  final String? caption;

  /// The tick on a selected chip. Off for chips that are not a choice but a
  /// list of what is already picked, where every one of them would carry one.
  final bool showCheck;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.textBrand : AppColors.textSecondary;
    final body = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (selected && showCheck) ...[
          Icon(Icons.check, size: 15, color: fg),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            style: AppStyle.labelXs.copyWith(color: fg),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (caption != null) ...[
          const SizedBox(width: 6),
          Container(width: 1, height: 11, color: AppColors.borderDefault),
          const SizedBox(width: 6),
          Text(
            caption!,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ],
        if (onRemove != null) ...[
          const SizedBox(width: 4),
          // Its own hit area: taking a category off a dish and opening the
          // dish are two different answers, and one chip carries both.
          InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(
                Icons.close,
                size: 14,
                color: selected ? fg : AppColors.textFaint,
              ),
            ),
          ),
        ],
      ],
    );

    return Material(
      color: selected
          ? AppColors.backgroundBrandSoft
          : AppColors.backgroundTertiary,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: Border.all(
              color: selected ? AppColors.borderBrand : AppColors.borderDefault,
            ),
          ),
          // Никакого alignment: Container с выравниванием растягивается на всю
          // ширину, какую даёт родитель, и чипы в Wrap выходят одинаково
          // широкими вместо того, чтобы облегать подпись.
          child: Container(
            height: 34,
            constraints: const BoxConstraints(maxWidth: 260),
            padding: EdgeInsets.fromLTRB(
              AppSpace.s3,
              0,
              onRemove != null ? AppSpace.s2 : AppSpace.s3,
              0,
            ),
            child: body,
          ),
        ),
      ),
    );
  }
}

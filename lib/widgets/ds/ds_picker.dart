import 'package:flutter/material.dart';
import 'glass_icons.dart';

import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import 'ds_surface.dart';

/// One choice in a [DsPickerField].
class DsPickerOption<T> {
  const DsPickerOption({
    required this.value,
    required this.label,
    this.caption,
    this.badge,
  });

  final T value;
  final String label;

  /// A second line under the label — the hall a table is in, what a role may
  /// do. Optional, because most choices are one word.
  final String? caption;

  /// A state the choice is in, shown at the end of the row and kept beside the
  /// answer once it is chosen: whether a table is taken, whether a courier is
  /// on the line. A [DsPill], as a rule.
  ///
  /// It says what the choice *is*, not what it does — a row that needs a
  /// control belongs in a list of its own, not in a picker.
  final Widget? badge;
}

/// A field that opens a panel to choose from, instead of a menu that drops out
/// of it.
///
/// A floating list is a poor thing to hit on a tablet, it hides what it holds
/// until it is open, and it belongs to a kit this console does not use. The
/// panel is the same one every editor here opens, so choosing a table reads
/// like every other decision on screen.
class DsPickerField<T> extends StatelessWidget {
  const DsPickerField({
    super.key,
    required this.label,
    required this.hint,
    required this.options,
    required this.onSelected,
    this.selected,
    this.enabled = true,
  });

  final String label;

  /// What the field says when nothing is chosen yet.
  final String hint;

  final List<DsPickerOption<T>> options;
  final T? selected;
  final ValueChanged<T> onSelected;
  final bool enabled;

  DsPickerOption<T>? get _current {
    for (final option in options) {
      if (option.value == selected) return option;
    }
    return null;
  }

  Future<void> _open(BuildContext context) async {
    final picked = await showDsDrawer<T>(
      context: context,
      builder: (sheetContext) => DsDrawerSheet(
        title: label,
        onClose: () => Navigator.of(sheetContext).pop(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final option in options)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s2),
                child: DsRow(
                  onTap: () => Navigator.of(sheetContext).pop(option.value),
                  children: [
                    GlassGlyph.of(
                      option.value == selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 20,
                      color: option.value == selected
                          ? AppColors.ink
                          : AppColors.textFaint,
                    ),
                    const SizedBox(width: AppSpace.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            option.label,
                            style: AppStyle.labelSm.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (option.caption != null)
                            Text(
                              option.caption!,
                              style: AppStyle.paraXs.copyWith(
                                color: AppColors.textTertiary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (option.badge != null) ...[
                      const SizedBox(width: AppSpace.s3),
                      option.badge!,
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    if (picked != null) onSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    final current = _current;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppStyle.labelXs.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.inner),
          child: InkWell(
            onTap: enabled ? () => _open(context) : null,
            borderRadius: BorderRadius.circular(AppRadius.inner),
            child: Ink(
              height: AppLayout.touchTarget,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
              decoration: BoxDecoration(
                color: enabled
                    ? AppColors.backgroundTertiary
                    : AppColors.backgroundSecondary,
                borderRadius: BorderRadius.circular(AppRadius.inner),
                border: Border.all(color: AppColors.borderDefault),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      current?.label ?? hint,
                      style: current == null
                          ? AppStyle.paraSm.copyWith(color: AppColors.textFaint)
                          : AppStyle.labelSm.copyWith(
                              color: AppColors.textPrimary,
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Kept on the closed field so the state that mattered while
                  // choosing does not vanish the moment the panel shuts.
                  if (current?.badge != null) ...[
                    current!.badge!,
                    const SizedBox(width: AppSpace.s2),
                  ],
                  const GlassGlyph.of(
                    Icons.expand_more,
                    size: 20,
                    color: AppColors.textTertiary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

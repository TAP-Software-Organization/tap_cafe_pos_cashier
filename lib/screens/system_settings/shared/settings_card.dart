import 'package:flutter/material.dart';

import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../utils/tokens.dart';
import '../../../widgets/ds/ds.dart';

/// The boxed panel every settings section is laid out in, so a new one does
/// not have to re-derive the padding and the border from the last.
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    required this.title,
    required this.children,
    this.hint,
  });

  final String title;
  final String? hint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Без своей белой коробки: раздел стоит в стеклянной карточке экрана
    // (макет GlassSettings), части раздела делит волосок.
    return Container(
      padding: const EdgeInsets.only(bottom: 20),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hair)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppStyle.sum.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          if (hint != null) ...[
            const SizedBox(height: 2),
            Text(
              hint!,
              style: AppStyle.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink2,
              ),
            ),
          ],
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

/// A labelled number box. Empty reads as "not set", which for a fee is zero
/// and for a limit is no limit at all — the caller decides which.
class SettingsNumberField extends StatelessWidget {
  const SettingsNumberField({
    super.key,
    required this.controller,
    required this.label,
    this.suffix,
    this.width = 200,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? suffix;
  final double width;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder edge(Color color, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.inner),
      borderSide: BorderSide(color: color, width: w),
    );
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: onChanged,
        cursorColor: AppColors.brand,
        style: AppStyle.body.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: AppStyle.label.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.ink2,
          ),
          suffixText: suffix,
          suffixStyle: AppStyle.label.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.ink3,
          ),
          filled: true,
          fillColor: AppColors.solid,
          border: edge(AppColors.hair, 1),
          enabledBorder: edge(AppColors.hair, 1),
          // Поле, в которое пишут, обведено чёрным.
          focusedBorder: edge(AppColors.selected, 2),
        ),
      ),
    );
  }
}

/// A switch with its own explanation underneath, for the settings that read
/// as a sentence rather than as a field.
class SettingsSwitch extends StatelessWidget {
  const SettingsSwitch({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
  });

  final String label;
  final String? hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppStyle.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                if (hint != null)
                  Text(
                    hint!,
                    style: AppStyle.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink2,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          DsSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

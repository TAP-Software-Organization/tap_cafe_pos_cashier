import 'package:flutter/material.dart';

import '../utils/colors.dart';
import '../utils/style.dart';

/// The pill of chips used to switch between sections of a tab.
///
/// One implementation, used by Settings and by Staff — they had grown separate
/// look-alikes, which is how they came to disagree about chip width and
/// alignment.
class SectionSwitcher extends StatelessWidget {
  const SectionSwitcher({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 40,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(40),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < labels.length; i++)
              InkWell(
                onTap: () => onSelected(i),
                borderRadius: BorderRadius.circular(40),
                child: Container(
                  // Sized to its label with a floor, not pinned to a fixed
                  // width: a longer section name used to be clipped.
                  constraints: const BoxConstraints(minWidth: 100),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selectedIndex
                        ? AppColors.backgroundDefault
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.b1Semibold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

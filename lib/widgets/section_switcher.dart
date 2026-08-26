import 'package:flutter/material.dart';

import 'ds/ds.dart';

/// The pill of chips used to switch between sections of a tab.
///
/// One implementation, used by Settings and by Staff — they had grown separate
/// look-alikes, which is how they came to disagree about chip width and
/// alignment. Now it is a thin wrapper over the design system's segment, so
/// section chips and filter chips are the same control.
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

    return DsSegment<int>(
      value: selectedIndex,
      onChanged: onSelected,
      items: [
        for (var i = 0; i < labels.length; i++)
          DsSegmentItem(value: i, label: labels[i]),
      ],
    );
  }
}

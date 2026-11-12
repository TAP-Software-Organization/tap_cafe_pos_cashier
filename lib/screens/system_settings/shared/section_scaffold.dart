import 'package:flutter/material.dart';

import '../../../utils/tokens.dart';
import 'system_settings_section.dart';
import 'system_settings_section_switcher.dart';

/// The chips at the top and one panel under them.
///
/// The older sections of this tab each build this frame themselves, because
/// each of them had it before it came here. A section that is only a panel
/// should not have to copy the padding out of one of them to look the same.
class SystemSettingsSectionScaffold extends StatelessWidget {
  const SystemSettingsSectionScaffold({
    super.key,
    required this.selected,
    required this.onSectionSelected,
    required this.visibleSections,
    required this.child,
  });

  final SystemSettingsSection selected;
  final ValueChanged<SystemSettingsSection> onSectionSelected;
  final List<SystemSettingsSection> visibleSections;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SystemSettingsSectionSwitcher(
                selected: selected,
                onSelected: onSectionSelected,
                visibleSections: visibleSections,
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.s6),
            child: child,
          ),
        ),
      ],
    );
  }
}

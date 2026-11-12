import 'package:flutter/material.dart';

import '../../widgets/menu_password_panel.dart';
import 'shared/section_scaffold.dart';
import 'shared/system_settings_section.dart';

/// The one password the menu tablets ask for, on a tab of its own.
///
/// It used to sit at the bottom of the printers page, below the receipt
/// design, where nobody setting up a tablet would think to look for it.
class MenuPasswordTab extends StatelessWidget {
  const MenuPasswordTab({
    super.key,
    required this.canManage,
    required this.onSectionSelected,
    required this.visibleSections,
  });

  final bool canManage;
  final ValueChanged<SystemSettingsSection> onSectionSelected;
  final List<SystemSettingsSection> visibleSections;

  @override
  Widget build(BuildContext context) {
    return SystemSettingsSectionScaffold(
      selected: SystemSettingsSection.menuPassword,
      onSectionSelected: onSectionSelected,
      visibleSections: visibleSections,
      child: MenuPasswordPanel(canManage: canManage),
    );
  }
}

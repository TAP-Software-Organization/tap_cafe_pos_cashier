import 'package:flutter/material.dart';

import '../../widgets/server_address_panel.dart';
import 'shared/section_scaffold.dart';
import 'shared/system_settings_section.dart';

/// Which box this till is talking to, on a tab of its own.
///
/// «Which box is this till on» is the first question when one of them behaves
/// differently, and the answer was at the bottom of the printers page. Moving
/// the address ends the session, so it is also the last thing a thumb should
/// land on by accident.
class ServerAddressTab extends StatelessWidget {
  const ServerAddressTab({
    super.key,
    required this.canManage,
    required this.onChanged,
    required this.onSectionSelected,
    required this.visibleSections,
  });

  final bool canManage;
  final Future<void> Function() onChanged;
  final ValueChanged<SystemSettingsSection> onSectionSelected;
  final List<SystemSettingsSection> visibleSections;

  @override
  Widget build(BuildContext context) {
    return SystemSettingsSectionScaffold(
      selected: SystemSettingsSection.serverAddress,
      onSectionSelected: onSectionSelected,
      visibleSections: visibleSections,
      child: ServerAddressPanel(canManage: canManage, onChanged: onChanged),
    );
  }
}

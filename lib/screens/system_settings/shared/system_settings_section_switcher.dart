import 'package:flutter/material.dart';

import '../../../l10n/app_l10n.dart';
import '../../../widgets/section_switcher.dart';
import 'system_settings_section.dart';

/// The System settings tab's section chips. Layout and styling live in
/// [SectionSwitcher], shared with Manage and Staff.
class SystemSettingsSectionSwitcher extends StatelessWidget {
  const SystemSettingsSectionSwitcher({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.visibleSections,
  });

  final SystemSettingsSection selected;
  final ValueChanged<SystemSettingsSection> onSelected;
  final List<SystemSettingsSection> visibleSections;

  @override
  Widget build(BuildContext context) {
    return SectionSwitcher(
      labels: [
        for (final section in visibleSections) _labelFor(context, section),
      ],
      selectedIndex: visibleSections.indexOf(selected),
      onSelected: (index) => onSelected(visibleSections[index]),
    );
  }

  String _labelFor(BuildContext context, SystemSettingsSection section) {
    final l10n = l10nOf(context);
    switch (section) {
      case SystemSettingsSection.printers:
        return l10n.printers;
      case SystemSettingsSection.serviceCharge:
        return l10n.serviceChargeTab;
      case SystemSettingsSection.delivery:
        return l10n.deliveryTab;
      case SystemSettingsSection.openingHours:
        return l10n.openingHoursTab;
      case SystemSettingsSection.ordering:
        return l10n.orderingTab;
      case SystemSettingsSection.tableTariffs:
        return l10n.ttTariffsSection;
      case SystemSettingsSection.menuPassword:
        return l10n.menuPassword;
      case SystemSettingsSection.serverAddress:
        return l10n.serverAddress;
    }
  }
}

import 'package:tap_console/l10n/app_l10n.dart';
import 'package:tap_console/widgets/section_switcher.dart';
import 'package:flutter/material.dart';

import 'menu_control_section.dart';

/// The Settings tab's section chips. Layout and styling live in
/// [SectionSwitcher], shared with the Staff tab.
class MenuControlSectionSwitcher extends StatelessWidget {
  const MenuControlSectionSwitcher({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.visibleSections,
  });

  final MenuControlSection selected;
  final ValueChanged<MenuControlSection> onSelected;
  final List<MenuControlSection> visibleSections;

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

  String _labelFor(BuildContext context, MenuControlSection section) {
    switch (section) {
      case MenuControlSection.categories:
        return l10nOf(context).categories;
      case MenuControlSection.extras:
        return l10nOf(context).extras;
      case MenuControlSection.combos:
        return 'Combos';
      case MenuControlSection.halls:
        return l10nOf(context).halls;
      case MenuControlSection.serviceCharge:
        return l10nOf(context).serviceChargeTab;
      case MenuControlSection.delivery:
        return l10nOf(context).deliveryTab;
      case MenuControlSection.ordering:
        return l10nOf(context).orderingTab;
      case MenuControlSection.openingHours:
        return l10nOf(context).openingHoursTab;
    }
  }
}

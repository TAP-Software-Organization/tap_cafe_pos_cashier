import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:flutter/material.dart';

import 'menu_control_section.dart';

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
    if (visibleSections.isEmpty) return const SizedBox.shrink();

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
            for (final section in visibleSections)
              _tab(
                context,
                label: _labelFor(context, section),
                section: section,
              ),
          ],
        ),
      ),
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
    }
  }

  Widget _tab(
    BuildContext context, {
    required String label,
    required MenuControlSection section,
  }) {
    final isSelected = selected == section;
    return InkWell(
      onTap: () => onSelected(section),
      borderRadius: BorderRadius.circular(40),
      child: Container(
        width: 100,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.backgroundDefault : Colors.transparent,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Text(label, style: AppStyle.b1Semibold),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../l10n/app_l10n.dart';
import '../../../utils/tokens.dart';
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

  String _labelFor(BuildContext context, SystemSettingsSection section) =>
      systemSettingsSectionLabel(context, section);
}

/// Название раздела настроек — одно и то же в переключателе и в списке
/// слева.
String systemSettingsSectionLabel(
  BuildContext context,
  SystemSettingsSection section,
) {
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

/// Метка: вкладка стоит внутри раздела «Настройки системы», где разделы
/// выбирают в списке слева (макет `GlassSettings`). Тогда свой переключатель
/// вкладке не нужен.
class SystemSettingsMasterScope extends InheritedWidget {
  const SystemSettingsMasterScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SystemSettingsMasterScope>() !=
      null;

  @override
  bool updateShouldNotify(SystemSettingsMasterScope oldWidget) => false;
}

/// Верх вкладки настроек.
///
/// Сама по себе вкладка несёт переключатель разделов — так она выглядела
/// всегда, и так её собирают тесты. Внутри раздела «Настройки системы»
/// разделы выбирают в списке слева, и на месте переключателя остаётся
/// только воздух над содержимым.
class SystemSettingsTabHead extends StatelessWidget {
  const SystemSettingsTabHead({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.visibleSections,
    this.bottom = 20,
  });

  final SystemSettingsSection selected;
  final ValueChanged<SystemSettingsSection> onSelected;
  final List<SystemSettingsSection> visibleSections;

  /// Поле под переключателем, когда он есть.
  final double bottom;

  @override
  Widget build(BuildContext context) {
    if (SystemSettingsMasterScope.of(context)) {
      // Вкладка, у которой под переключателем было поле, держит воздух
      // над содержимым; у остальных его даёт само содержимое.
      return SizedBox(height: bottom == 0 ? 0 : AppSpace.g6);
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottom),
      // In a Row like every other tab: on its own the switcher stretched
      // to the full width and the chips drifted to the middle.
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SystemSettingsSectionSwitcher(
            selected: selected,
            onSelected: onSelected,
            visibleSections: visibleSections,
          ),
        ],
      ),
    );
  }
}

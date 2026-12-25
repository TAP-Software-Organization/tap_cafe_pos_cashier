import 'package:flutter/material.dart';

import 'settings_card.dart';
import 'system_settings_section.dart';
import 'system_settings_section_switcher.dart';

/// Вкладка из одной панели: карточка раздела и панель в ней.
///
/// Внутри раздела «Настройки системы» разделы выбирают в списке слева; сама
/// по себе вкладка несёт сверху переключатель.
class SystemSettingsSectionScaffold extends StatelessWidget {
  const SystemSettingsSectionScaffold({
    super.key,
    required this.selected,
    required this.onSectionSelected,
    required this.visibleSections,
    required this.child,
    this.actions = const [],
    this.loading = false,
  });

  final SystemSettingsSection selected;
  final ValueChanged<SystemSettingsSection> onSectionSelected;
  final List<SystemSettingsSection> visibleSections;
  final Widget child;

  /// Плитки правой колонки.
  final List<Widget> actions;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SystemSettingsTabHead(
          selected: selected,
          onSelected: onSectionSelected,
          visibleSections: visibleSections,
        ),
        Expanded(
          child: SettingsTabBody(
            loading: loading,
            actions: actions,
            children: [child],
          ),
        ),
      ],
    );
  }
}

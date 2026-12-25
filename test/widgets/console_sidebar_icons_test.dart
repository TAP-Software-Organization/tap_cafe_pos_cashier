import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/dashboard_tab.dart';
import 'package:tap_console/widgets/console_sidebar.dart';

/// The gear sat on "Управление" — the menu, the halls and the cafe's own money —
/// while the screen that actually configures the hardware wore a printer. Two
/// people reading the rail looked for the settings they wanted under the other
/// one's icon.
///
/// С 25 дек 2026 «Управление» — это сотрудники, залы и столы, а настройки
/// меню ушли в «Меню»; шестерёнка по-прежнему только у техники.
void main() {
  test('the gear belongs to the screen that configures the machine', () {
    expect(
      ConsoleTabInfo.iconFor(DashboardTab.printers),
      Icons.settings_outlined,
    );
  });

  test('running the cafe is not a gear', () {
    final managing = ConsoleTabInfo.iconFor(DashboardTab.settings);
    expect(managing, isNot(Icons.settings_outlined));
    expect(managing, Icons.storefront_outlined);
  });

  test('the menu keeps its own icon, apart from managing the cafe', () {
    expect(
      ConsoleTabInfo.iconFor(DashboardTab.menu),
      Icons.restaurant_outlined,
    );
    expect(
      ConsoleTabInfo.iconFor(DashboardTab.menu),
      isNot(ConsoleTabInfo.iconFor(DashboardTab.settings)),
    );
  });

  test('every section has an icon of its own, not the fallback', () {
    for (final tab in DashboardTab.values) {
      expect(
        ConsoleTabInfo.iconFor(tab),
        isNot(Icons.circle_outlined),
        reason: tab.name,
      );
    }
  });

  /// Not about these two: a rail where any section repeats another's icon is
  /// unreadable at a glance, which is the only way it is ever read.
  test('no two sections share an icon', () {
    final icons = <IconData, DashboardTab>{};
    for (final tab in DashboardTab.values) {
      final icon = ConsoleTabInfo.iconFor(tab);
      expect(
        icons.containsKey(icon),
        isFalse,
        reason: '${tab.name} shares its icon with ${icons[icon]?.name}',
      );
      icons[icon] = tab;
    }
  });
}

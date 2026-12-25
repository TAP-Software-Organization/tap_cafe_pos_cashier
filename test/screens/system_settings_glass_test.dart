import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/system_settings/shared/system_settings_section.dart';
import 'package:tap_console/screens/system_settings/system_settings_tab_screen.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_look_panel.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';

import '../support/sections_preview.dart';

/// «Настройки системы» в облике «Стекло» (макет `GlassSettings`): разделы —
/// списком слева, выбранный — чёрный, содержимое — в карточке справа.
///
/// Экран проверяется на человеке без `menu.view` и `settings.manage`: ему
/// видны «Пароль планшетов меню» и «Адрес сервера», и оба раздела живут без
/// бокса. Остальные разделы ходят на бокс своими сервисами, и их
/// содержимое держат их собственные тесты (branch_settings_tabs_test,
/// till_printers_panel_test и др.).

const _viewer = [AppPermissions.ordersView];

Future<void> _pump(
  WidgetTester tester, {
  Size size = sectionWide,
  List<String> permissions = _viewer,
  bool sellsTableTime = false,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await pumpSection(
    tester,
    size: size,
    tab: DashboardTab.printers,
    permissions: permissions,
    body: SystemSettingsTabScreen(sellsTableTime: sellsTableTime),
    settle: false,
  );
  await tester.pump(const Duration(milliseconds: 300));
}

List<String> _master(WidgetTester tester) => [
  for (final row in tester.widgetList<GlassMasterRow>(
    find.byType(GlassMasterRow),
  ))
    row.label,
];

void main() {
  testWidgets('разделы — списком слева, выбранный — чёрный', (tester) async {
    await _pump(tester);

    expect(tester.takeException(), isNull);
    expect(_master(tester), ['Пароль планшетов меню', 'Адрес сервера']);
    final rows = tester
        .widgetList<GlassMasterRow>(find.byType(GlassMasterRow))
        .toList();
    expect(rows[0].selected, isTrue);
    expect(rows[1].selected, isFalse);
    // Прежнего переключателя-полосы внутри раздела нет: он был бы вторым
    // способом выбрать то же самое.
    expect(find.byWidgetPredicate((w) => w is DsSegment), findsNothing);

    // Список слева, содержимое справа от него.
    final list = tester.getRect(find.byType(GlassMasterRow).first);
    final cards = tester.widgetList<GlassCard>(find.byType(GlassCard));
    expect(cards.length, greaterThanOrEqualTo(2));
    final detail = tester.getRect(find.byType(GlassCard).at(1));
    expect(detail.left, greaterThan(list.right));
  });

  testWidgets('выключатель размытия остался доступен: Настройки системы → '
      'Адрес сервера', (tester) async {
    await _pump(tester);

    await tester.tap(find.text('Адрес сервера'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);

    expect(find.byType(GlassLookPanel), findsOneWidget);
    expect(find.text('Вид на этом устройстве'), findsOneWidget);
    final before = GlassPrefs.instance.blur;
    await tester.ensureVisible(find.text('Размытие фона под стеклом'));
    await tester.tap(find.text('Размытие фона под стеклом'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(GlassPrefs.instance.blur, !before);

    final rows = tester
        .widgetList<GlassMasterRow>(find.byType(GlassMasterRow))
        .toList();
    expect(rows[1].selected, isTrue);
  });

  test('состав разделов по правам не менялся', () {
    List<SystemSettingsSection> of({
      bool menu = false,
      bool settings = false,
      bool time = false,
    }) => visibleSystemSettingsSections(
      canViewMenu: menu,
      canManageSettings: settings,
      sellsTableTime: time,
    );

    expect(of(), [
      SystemSettingsSection.menuPassword,
      SystemSettingsSection.serverAddress,
    ]);
    expect(of(menu: true), [
      SystemSettingsSection.printers,
      SystemSettingsSection.menuPassword,
      SystemSettingsSection.serverAddress,
    ]);
    expect(of(settings: true), [
      SystemSettingsSection.printers,
      SystemSettingsSection.serviceCharge,
      SystemSettingsSection.delivery,
      SystemSettingsSection.openingHours,
      SystemSettingsSection.ordering,
      SystemSettingsSection.menuPassword,
      SystemSettingsSection.serverAddress,
    ]);
    expect(of(settings: true, time: true), SystemSettingsSection.values);
  });

  for (final size in sectionSizes) {
    testWidgets('без переполнений: ${sizeTag(size)}', (tester) async {
      await _pump(tester, size: size);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Адрес сервера'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });
  }
}

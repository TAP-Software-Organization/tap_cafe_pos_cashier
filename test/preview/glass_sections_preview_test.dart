@Tags(['preview'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/menu_control/menu_control_tab_screen.dart';
import 'package:tap_console/screens/staff_control/staff_control_tab_screen.dart';
import 'package:tap_console/screens/system_settings/system_settings_tab_screen.dart';

import '../support/preview_fonts.dart';
import '../support/sections_fakes.dart';
import '../support/sections_preview.dart';

/// Разделы управления в облике «Стекло» на подставных данных — чтобы
/// посмотреть глазами и сравнить с макетами `GlassMenu`, `GlassStaff`,
/// `GlassHalls`, `GlassSettings`. Поведение и раскладку в трёх окнах держат
/// menu_section_glass_test, manage_section_glass_test и
/// system_settings_glass_test.
///
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens

void main() {
  setUpAll(loadPreviewFonts);
  setUp(MenuControlTabScreen.forgetSection);

  for (final (size, tag) in const [
    (sectionWide, '1366'),
    (sectionNarrow, '1024'),
  ]) {
    testWidgets('меню: категории, $tag', (tester) async {
      final rig = MenuSectionRig();
      addTearDown(rig.close);
      await pumpSection(
        tester,
        size: size,
        tab: DashboardTab.menu,
        providers: rig.providers,
        body: const MenuControlTabScreen(),
        soft: true,
      );
      expect(tester.takeException(), isNull);
      await snapSection('glass_menu_$tag.png');
    });

    testWidgets('меню: дополнения, $tag', (tester) async {
      final rig = MenuSectionRig();
      addTearDown(rig.close);
      await pumpSection(
        tester,
        size: size,
        tab: DashboardTab.menu,
        providers: rig.providers,
        body: const MenuControlTabScreen(),
        soft: true,
      );
      await tester.tap(find.text('Дополнения'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await snapSection('glass_menu_extras_$tag.png');
    });

    testWidgets('меню: комбо, $tag', (tester) async {
      final rig = MenuSectionRig();
      addTearDown(rig.close);
      await pumpSection(
        tester,
        size: size,
        tab: DashboardTab.menu,
        providers: rig.providers,
        body: const MenuControlTabScreen(),
        soft: true,
      );
      await tester.tap(find.text('Комбо'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await snapSection('glass_menu_combos_$tag.png');
    });

    testWidgets('меню: витрина у кассира, $tag', (tester) async {
      final rig = MenuSectionRig();
      addTearDown(rig.close);
      await pumpSection(
        tester,
        size: size,
        tab: DashboardTab.menu,
        permissions: const [
          AppPermissions.ordersCreate,
          AppPermissions.ordersView,
        ],
        providers: rig.providers,
        body: const MenuControlTabScreen(),
        soft: true,
      );
      expect(tester.takeException(), isNull);
      await snapSection('glass_menu_showcase_$tag.png');
    });

    testWidgets('управление: сотрудники, $tag', (tester) async {
      final rig = ManageSectionRig();
      addTearDown(rig.close);
      await pumpSection(
        tester,
        size: size,
        tab: DashboardTab.settings,
        providers: rig.providers,
        body: const StaffControlTabScreen(),
        soft: true,
      );
      expect(tester.takeException(), isNull);
      await snapSection('glass_staff_$tag.png');
    });

    testWidgets('управление: залы и столы, $tag', (tester) async {
      final rig = ManageSectionRig();
      addTearDown(rig.close);
      await pumpSection(
        tester,
        size: size,
        tab: DashboardTab.settings,
        providers: rig.providers,
        body: const StaffControlTabScreen(),
        soft: true,
      );
      await tester.tap(find.text('Залы и столы'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await snapSection('glass_halls_$tag.png');
    });

    testWidgets('настройки системы: адрес сервера и вид, $tag', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await pumpSection(
        tester,
        size: size,
        tab: DashboardTab.printers,
        permissions: const [AppPermissions.ordersView],
        body: const SystemSettingsTabScreen(),
        soft: true,
        settle: false,
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Адрес сервера'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await snapSection('glass_settings_$tag.png');
    });
  }
}

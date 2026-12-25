import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/menu_control/halls/hall_list_row.dart';
import 'package:tap_console/screens/menu_control/halls/table_row.dart';
import 'package:tap_console/screens/staff_control/staff_control_tab_screen.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';

import '../../support/sections_fakes.dart';
import '../../support/sections_preview.dart';

/// «Залы и столы» под будущий порядок перетаскиванием (ветка
/// c/halls-order-soft-delete): зал и стол — отдельные строки с ключом в
/// списке, который меняется на `ReorderableListView` без перекладки; слева
/// у строки место под ручку, и появляется она только вместе с `index`.

Future<void> _drag(WidgetTester tester, String key, double dy) async {
  final finger = await tester.startGesture(
    tester.getCenter(find.byKey(ValueKey(key))),
  );
  await tester.pump(const Duration(milliseconds: 50));
  for (var i = 0; i < 10; i++) {
    await finger.moveBy(Offset(0, dy / 10));
    await tester.pump(const Duration(milliseconds: 30));
  }
  await finger.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('на экране: строки залов и столов с ключами, ручек нет', (
    tester,
  ) async {
    final rig = ManageSectionRig();
    addTearDown(rig.close);
    await pumpSection(
      tester,
      size: sectionWide,
      tab: DashboardTab.settings,
      providers: rig.providers,
      body: const StaffControlTabScreen(),
    );
    await tester.tap(find.text('Залы и столы'));
    await tester.pumpAndSettle();

    final halls = tester.widgetList<HallListRow>(find.byType(HallListRow));
    expect(halls.map((h) => h.key), const [ValueKey('h1'), ValueKey('h2')]);
    expect(halls.every((h) => h.index == null), isTrue);
    final tables = tester.widgetList<TableRowCard>(find.byType(TableRowCard));
    expect(tables.map((t) => t.key), const [
      ValueKey('t1'),
      ValueKey('t2'),
      ValueKey('t3'),
      ValueKey('t4'),
    ]);
    expect(find.byType(GlassDragHandle), findsNothing);
    expect(find.byType(ReorderableDragStartListener), findsNothing);
  });

  for (final size in sectionSizes) {
    testWidgets('те же строки в ReorderableListView: ручка слева, тянутся, '
        'без переполнений — ${sizeTag(size)}', (tester) async {
      final rig = ManageSectionRig();
      addTearDown(rig.close);
      final state = rig.tables.state;
      final tables = state.tablesForHall('h1');
      final moved = <(String, int, int)>[];

      await pumpSection(
        tester,
        size: size,
        tab: DashboardTab.settings,
        providers: rig.providers,
        body: GlassSectionScaffold(
          child: GlassMasterDetail(
            masterWidth: size.width < 1200 ? 200 : 248,
            master: ReorderableListView.builder(
              padding: EdgeInsets.zero,
              buildDefaultDragHandles: false,
              // ignore: deprecated_member_use
              onReorder: (from, to) => moved.add(('hall', from, to)),
              itemCount: state.halls.length,
              itemBuilder: (context, index) {
                final hall = state.halls[index];
                return HallListRow(
                  key: ValueKey(hall.id),
                  hallId: hall.id,
                  label: hall.name,
                  count: state.tablesForHall(hall.id).length,
                  selected: index == 0,
                  index: index,
                  onTap: () {},
                );
              },
            ),
            detail: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              buildDefaultDragHandles: false,
              // ignore: deprecated_member_use
              onReorder: (from, to) => moved.add(('table', from, to)),
              itemCount: tables.length,
              itemBuilder: (context, index) => TableRowCard(
                key: ValueKey(tables[index].id),
                table: tables[index],
                index: index,
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);

      // Ручка — левее названия зала и левее номера стола.
      expect(
        tester.getCenter(find.byKey(const ValueKey('drag-hall-h1'))).dx,
        lessThan(tester.getTopLeft(find.text('Основной зал')).dx),
      );
      expect(
        tester.getCenter(find.byKey(const ValueKey('drag-table-t1'))).dx,
        lessThan(tester.getTopLeft(find.text('Стол 1')).dx),
      );

      await _drag(tester, 'drag-table-t1', 150);
      await _drag(tester, 'drag-hall-h2', -80);
      expect(tester.takeException(), isNull);
      expect(moved.map((m) => m.$1), ['table', 'hall']);
      expect(moved.first.$2, 0);
      expect(moved.last, ('hall', 1, 0));
    });
  }
}

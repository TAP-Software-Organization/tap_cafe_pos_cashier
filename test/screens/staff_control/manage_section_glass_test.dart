import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/menu_control/halls/halls_tab.dart';
import 'package:tap_console/screens/staff_control/staff_control_tab_screen.dart';
import 'package:tap_console/screens/staff_control/staff_role_filter.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';

import '../../support/sections_fakes.dart';
import '../../support/sections_preview.dart';

/// Раздел «Управление» шторки — прежний раздел «Сотрудники»: вкладки
/// «Сотрудники» и «Залы и столы». Действия — плитками в правой колонке,
/// условия их показа прежние.

const _manager = [AppPermissions.iamManageUsers];
const _managerWithCouriers = [
  AppPermissions.iamManageUsers,
  AppPermissions.deliveryAssign,
];

Future<ManageSectionRig> _pump(
  WidgetTester tester, {
  List<String> permissions = _managerWithCouriers,
  Size size = sectionWide,
  ManageSectionRig? rig,
}) async {
  final r = rig ?? ManageSectionRig();
  addTearDown(r.close);
  await pumpSection(
    tester,
    size: size,
    tab: DashboardTab.settings,
    permissions: permissions,
    providers: r.providers,
    body: const StaffControlTabScreen(),
  );
  return r;
}

/// Выбирает роль в фильтре. Роли — таблетками; что не вошло в ряд, лежит
/// под «Ещё» и открывается списком.
Future<void> _pickRole(WidgetTester tester, String label) async {
  if (find.text(label).evaluate().isEmpty) {
    await tester.tap(
      find.descendant(
        of: find.byType(StaffRoleFilter),
        matching: find.byIcon(Icons.expand_more),
      ),
    );
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

GlassSectionAction _onlyTile(WidgetTester tester) =>
    tester.widget<GlassSectionAction>(find.byType(GlassSectionAction));

List<GlassSectionAction> _tiles(WidgetTester tester) => tester
    .widgetList<GlassSectionAction>(find.byType(GlassSectionAction))
    .toList();

void main() {
  group('сотрудники', () {
    testWidgets('обе вкладки на месте, открывается на людях', (tester) async {
      await _pump(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Сотрудники'), findsOneWidget);
      expect(find.text('Залы и столы'), findsOneWidget);
      expect(find.text('Айна Бердыева'), findsOneWidget);
      expect(find.text('Довран'), findsOneWidget);
      expect(find.byType(HallsTab), findsNothing);
    });

    testWidgets('при входе грузит сотрудников, курьеров — только с правом '
        'на доставку', (tester) async {
      final withCouriers = await _pump(tester);
      expect(
        withCouriers.staff.events.whereType<StaffControlFetchAll>(),
        hasLength(1),
      );
      expect(
        withCouriers.couriers.events.whereType<CouriersFetchAll>(),
        hasLength(1),
      );

      final without = await _pump(tester, permissions: _manager);
      expect(
        without.staff.events.whereType<StaffControlFetchAll>(),
        hasLength(1),
      );
      expect(without.couriers.events, isEmpty);
    });

    testWidgets('«Добавить сотрудника» — красная плитка справа, «Добавить '
        'курьера» — под ней', (tester) async {
      final rig = await _pump(tester);

      final tiles = _tiles(tester);
      expect(tiles.map((t) => t.label), [
        'Добавить сотрудника',
        'Добавить курьера',
      ]);
      expect(tiles.first.tone, GlassTileTone.primary);
      expect(tiles.where((t) => t.tone == GlassTileTone.primary), hasLength(1));
      final card = tester.getRect(find.byType(GlassCard));
      expect(
        tester.getRect(find.byType(GlassSectionAction).first).left,
        greaterThan(card.right),
      );

      rig.staff.events.clear();
      await tester.tap(find.text('Добавить сотрудника'));
      await tester.pump();
      expect(rig.staff.events, [isA<StaffControlShowInviteForm>()]);
      expect(rig.couriers.events.whereType<CouriersShowAddForm>(), isEmpty);

      rig.couriers.events.clear();
      rig.staff.events.clear();
      await tester.tap(find.text('Добавить курьера'));
      await tester.pump();
      expect(rig.couriers.events, [isA<CouriersShowAddForm>()]);
      expect(rig.staff.events, isEmpty);
    });

    testWidgets(
      'фильтр «Курьеры» оставляет в списке курьеров, плитки на месте',
      (tester) async {
        await _pump(tester);

        await _pickRole(tester, 'Курьеры');
        expect(tester.takeException(), isNull);
        // В списке остались только курьеры.
        expect(find.text('Айна Бердыева'), findsNothing);
        expect(find.text('Довран'), findsOneWidget);
        // Плитки от фильтра не зависят: красная одна, про сотрудника.
        expect(_tiles(tester).map((t) => t.label), [
          'Добавить сотрудника',
          'Добавить курьера',
        ]);

        await _pickRole(tester, 'Все');
        expect(find.text('Айна Бердыева'), findsOneWidget);
      },
    );

    testWidgets('без права на доставку чипа «Курьеры» нет', (tester) async {
      await _pump(tester, permissions: _manager);

      expect(find.text('Курьеры'), findsNothing);
      // Курьеров держит тот, кто назначает доставку: без права плитки нет.
      expect(_onlyTile(tester).label, 'Добавить сотрудника');
    });

    testWidgets('курьеров ноль — чипа нет, первого заводят плиткой', (
      tester,
    ) async {
      await _pump(
        tester,
        rig: ManageSectionRig(couriersState: const CouriersState()),
      );

      expect(find.text('Курьеры'), findsNothing);
      expect(_tiles(tester).map((t) => t.label), [
        'Добавить сотрудника',
        'Добавить курьера',
      ]);
    });

    testWidgets('никого нет — так и написано', (tester) async {
      await _pump(
        tester,
        rig: ManageSectionRig(
          staffState: const StaffControlState(),
          couriersState: const CouriersState(),
        ),
      );

      expect(
        find.text('Сотрудников пока нет. Добавьте первого!'),
        findsOneWidget,
      );
    });
  });

  group('залы и столы', () {
    testWidgets('вкладка грузит залы: список слева, столы выбранного справа, '
        'плитки «Добавить стол» и «Добавить зал»', (tester) async {
      final rig = await _pump(tester);
      rig.tables.events.clear();

      await tester.tap(find.text('Залы и столы'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(rig.tables.events.whereType<TablesControlFetchAll>(), isNotEmpty);
      expect(find.byType(HallsTab), findsOneWidget);
      // Залы — списком слева со счётчиком столов, первый выбран.
      final rows = tester
          .widgetList<GlassMasterRow>(find.byType(GlassMasterRow))
          .toList();
      expect(rows.map((r) => r.label), ['Основной зал', 'Терраса']);
      expect(rows.first.selected, isTrue);
      expect(rows.map((r) => r.count), ['4', '1']);
      // Справа — столы выбранного зала.
      expect(find.text('Стол 1'), findsOneWidget);
      expect(find.text('Стол 9'), findsNothing);
      // Переключатель вкладок остался над залами.
      expect(find.text('Сотрудники'), findsOneWidget);

      final tiles = _tiles(tester);
      expect(tiles.map((t) => t.label), ['Добавить стол', 'Добавить зал']);
      expect(tiles.first.tone, GlassTileTone.primary);
      expect(tiles.where((t) => t.tone == GlassTileTone.primary), hasLength(1));

      rig.tables.events.clear();
      await tester.tap(find.text('Добавить зал'));
      await tester.pump();
      expect(rig.tables.events, [isA<TablesControlAddHall>()]);

      // «Добавить стол» открывает строку нового стола в выбранном зале.
      expect(find.byKey(const ValueKey('new_table')), findsNothing);
      await tester.tap(find.text('Добавить стол'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('new_table')), findsOneWidget);
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('new_table')), findsNothing);

      // Другой зал — другие столы.
      await tester.tap(find.widgetWithText(GlassMasterRow, 'Терраса'));
      await tester.pumpAndSettle();
      expect(find.text('Стол 9'), findsOneWidget);
      expect(find.text('Стол 1'), findsNothing);

      // Действия зала и стола на месте, с прежними событиями.
      rig.tables.events.clear();
      await tester.tap(find.text('Переименовать'));
      await tester.pump();
      expect(rig.tables.events, [isA<TablesControlStartEditingHall>()]);
      await tester.tap(find.text('Удалить зал'));
      await tester.pumpAndSettle();
      expect(find.text('Отмена'), findsOneWidget, reason: 'сначала спрашивает');
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Сотрудники'));
      await tester.pumpAndSettle();
      expect(find.byType(HallsTab), findsNothing);
      expect(find.text('Айна Бердыева'), findsOneWidget);
    });
  });

  for (final size in sectionSizes) {
    testWidgets('без переполнений на обеих вкладках: ${sizeTag(size)}', (
      tester,
    ) async {
      await _pump(tester, size: size);
      expect(tester.takeException(), isNull);

      await _pickRole(tester, 'Курьеры');
      expect(tester.takeException(), isNull, reason: 'курьеры');

      await tester.tap(find.text('Залы и столы'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('формы приглашения и курьера входят: ${sizeTag(size)}', (
      tester,
    ) async {
      await _pump(
        tester,
        size: size,
        rig: ManageSectionRig(
          staffState: staffSeed(invite: true),
          couriersState: couriersSeed(adding: true),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/menu_control/menu_control_tab_screen.dart';

import '../../support/sections_fakes.dart';
import '../../support/sections_preview.dart';

/// Режим «Порядок» в меню: работают и перетаскивание, и стрелки ↑↓ у строки
/// — на сенсорной кассе стрелка надёжнее. Оба пути шлют одни и те же
/// события: MenuControlReorderCategories, MenuControlReorderProducts,
/// MenuControlSetCategoryParent.

Future<MenuSectionRig> _pump(
  WidgetTester tester, {
  MenuControlState? seed,
}) async {
  final rig = MenuSectionRig(seed: seed);
  addTearDown(rig.close);
  await pumpSection(
    tester,
    size: sectionWide,
    tab: DashboardTab.menu,
    providers: rig.providers,
    body: const MenuControlTabScreen(),
  );
  await tester.tap(find.text('Порядок'));
  await tester.pumpAndSettle();
  rig.control.events.clear();
  return rig;
}

/// Что шлёт перетаскивание строки списка [list] с места [from] на [to]
/// (в счёте `ReorderableListView`: «после следующей» — место через одно).
// ignore: deprecated_member_use
void _drag(WidgetTester tester, int list, int from, int to) => tester
    .widgetList<ReorderableListView>(find.byType(ReorderableListView))
    .elementAt(list)
    // ignore: deprecated_member_use
    .onReorder!(from, to);

/// Папка «Напитки» с «Чаем» внутри, следом «Супы» верхнего уровня.
MenuControlState _folders() => menuSeed().copyWith(
  categories: [
    menuCategory(1, 'Напитки', const []),
    menuCategory(2, 'Чай', const [('Зелёный', 10), ('Чёрный', 10)], parent: 1),
    menuCategory(3, 'Супы', const [('Шурпа', 40)]),
  ],
);

void main() {
  testWidgets('категории: стрелка вниз шлёт то же, что перетаскивание', (
    tester,
  ) async {
    final rig = await _pump(tester);

    await tester.tap(find.byKey(const ValueKey('tree_down_1')));
    await tester.pump();
    final byArrow = List.of(rig.control.events);
    rig.control.events.clear();
    _drag(tester, 0, 0, 2);
    final byDrag = List.of(rig.control.events);

    expect(byArrow, [
      const MenuControlReorderCategories(oldIndex: 0, newIndex: 1),
    ]);
    expect(byArrow, byDrag);
  });

  testWidgets('категории: стрелка вверх шлёт то же, что перетаскивание', (
    tester,
  ) async {
    final rig = await _pump(tester);

    await tester.tap(find.byKey(const ValueKey('tree_up_3')));
    await tester.pump();
    final byArrow = List.of(rig.control.events);
    rig.control.events.clear();
    _drag(tester, 0, 2, 1);

    expect(byArrow, [
      const MenuControlReorderCategories(oldIndex: 2, newIndex: 1),
    ]);
    expect(byArrow, rig.control.events);
  });

  testWidgets('категории: первой некуда вверх, последней — вниз', (
    tester,
  ) async {
    final rig = await _pump(tester);

    await tester.tap(find.byKey(const ValueKey('tree_up_1')));
    await tester.tap(find.byKey(const ValueKey('tree_down_3')));
    await tester.pump();
    expect(rig.control.events, isEmpty);
  });

  testWidgets('категория в папку: стрелка шлёт MenuControlSetCategoryParent, '
      'как и перетаскивание', (tester) async {
    final rig = await _pump(tester, seed: _folders());

    // «Супы» на шаг вверх — между папкой и её «Чаем», то есть в папку.
    await tester.tap(find.byKey(const ValueKey('tree_up_3')));
    await tester.pump();
    final byArrow = List.of(rig.control.events);
    rig.control.events.clear();
    _drag(tester, 0, 2, 1);

    expect(byArrow, [
      const MenuControlSetCategoryParent(categoryId: 3, parentCategoryId: 1),
    ]);
    expect(byArrow, rig.control.events);
  });

  testWidgets('блюда: стрелки шлют MenuControlReorderProducts, как и '
      'перетаскивание', (tester) async {
    final rig = await _pump(tester);

    // Открыта первая категория, «Шашлыки»: блюда 100…103.
    await tester.tap(find.byKey(const ValueKey('dish_down_100')));
    await tester.pump();
    final down = List.of(rig.control.events);
    rig.control.events.clear();
    _drag(tester, 1, 0, 2);
    expect(down, [
      const MenuControlReorderProducts(categoryId: 1, oldIndex: 0, newIndex: 1),
    ]);
    expect(down, rig.control.events);

    rig.control.events.clear();
    await tester.tap(find.byKey(const ValueKey('dish_up_101')));
    await tester.pump();
    final up = List.of(rig.control.events);
    rig.control.events.clear();
    _drag(tester, 1, 1, 0);
    expect(up, [
      const MenuControlReorderProducts(categoryId: 1, oldIndex: 1, newIndex: 0),
    ]);
    expect(up, rig.control.events);

    // Краям некуда.
    rig.control.events.clear();
    await tester.tap(find.byKey(const ValueKey('dish_up_100')));
    await tester.tap(find.byKey(const ValueKey('dish_down_103')));
    await tester.pump();
    expect(rig.control.events, isEmpty);
  });

  for (final size in sectionSizes) {
    testWidgets('«Порядок» со стрелками без переполнений: ${sizeTag(size)}', (
      tester,
    ) async {
      final rig = MenuSectionRig();
      addTearDown(rig.close);
      await pumpSection(
        tester,
        size: size,
        tab: DashboardTab.menu,
        providers: rig.providers,
        body: const MenuControlTabScreen(),
      );
      await tester.tap(find.text('Порядок'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('tree_up_1')), findsOneWidget);
    });
  }
}

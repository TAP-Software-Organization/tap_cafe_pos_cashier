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

  group('стрелки и папки: порядок среди соседей своего уровня', () {
    // Плоский список: 0 «Напитки» (папка), 1 «Чай», 2 «Кофе» (в папке),
    // 3 «Супы», 4 «Салаты». На экране: Напитки, Чай, Кофе, Супы, Салаты.
    MenuControlState seed() => menuSeed().copyWith(
      categories: [
        menuCategory(1, 'Напитки', const []),
        menuCategory(2, 'Чай', const [('Зелёный', 10)], parent: 1),
        menuCategory(4, 'Кофе', const [('Эспрессо', 12)], parent: 1),
        menuCategory(3, 'Супы', const [('Шурпа', 40)]),
        menuCategory(5, 'Салаты', const [('Ачичук', 20)]),
      ],
    );

    bool enabled(WidgetTester tester, String key) =>
        tester
            .widget<InkResponse>(
              find.descendant(
                of: find.byKey(ValueKey(key)),
                matching: find.byType(InkResponse),
              ),
            )
            .onTap !=
        null;

    testWidgets('раскрытая папка вниз — через весь свой блок, без снэкбара', (
      tester,
    ) async {
      final rig = await _pump(tester, seed: seed());
      await tester.tap(find.byKey(const ValueKey('tree_down_1')));
      await tester.pump();
      // «Напитки» встают после «Супов»; дети в плоском списке не тронуты.
      expect(rig.control.events, [
        const MenuControlReorderCategories(oldIndex: 0, newIndex: 3),
      ]);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('категория под папкой вверх перепрыгивает папку целиком и в '
        'папку не попадает', (tester) async {
      final rig = await _pump(tester, seed: seed());
      await tester.tap(find.byKey(const ValueKey('tree_up_3')));
      await tester.pump();
      expect(rig.control.events, [
        const MenuControlReorderCategories(oldIndex: 3, newIndex: 0),
      ]);
      expect(
        rig.control.events.whereType<MenuControlSetCategoryParent>(),
        isEmpty,
      );
    });

    testWidgets('папка вверх — через соседа своего уровня', (tester) async {
      final rig = await _pump(
        tester,
        seed: menuSeed().copyWith(
          categories: [
            menuCategory(3, 'Супы', const [('Шурпа', 40)]),
            menuCategory(1, 'Напитки', const []),
            menuCategory(2, 'Чай', const [('Зелёный', 10)], parent: 1),
          ],
        ),
      );
      await tester.tap(find.byKey(const ValueKey('tree_up_1')));
      await tester.pump();
      expect(rig.control.events, [
        const MenuControlReorderCategories(oldIndex: 1, newIndex: 0),
      ]);
    });

    testWidgets('ребёнок двигается только внутри своей папки; на краях папки '
        'стрелка выключена', (tester) async {
      final rig = await _pump(tester, seed: seed());
      // «Чай» — первый в папке, «Кофе» — последний.
      expect(enabled(tester, 'tree_up_2'), isFalse);
      expect(enabled(tester, 'tree_down_4'), isFalse);
      await tester.tap(find.byKey(const ValueKey('tree_up_2')));
      await tester.tap(find.byKey(const ValueKey('tree_down_4')));
      await tester.pump();
      expect(rig.control.events, isEmpty);

      await tester.tap(find.byKey(const ValueKey('tree_down_2')));
      await tester.pump();
      expect(rig.control.events, [
        const MenuControlReorderCategories(oldIndex: 1, newIndex: 2),
      ]);
    });

    testWidgets('края верхнего уровня выключены; ни одна стрелка не шлёт '
        'MenuControlSetCategoryParent', (tester) async {
      final rig = await _pump(tester, seed: seed());
      expect(enabled(tester, 'tree_up_1'), isFalse);
      expect(enabled(tester, 'tree_down_5'), isFalse);
      for (final id in [1, 2, 4, 3, 5]) {
        for (final dir in ['up', 'down']) {
          await tester.tap(find.byKey(ValueKey('tree_${dir}_$id')));
          await tester.pump();
        }
      }
      expect(rig.control.events, isNotEmpty);
      expect(
        rig.control.events.every((e) => e is MenuControlReorderCategories),
        isTrue,
      );
    });

    testWidgets('перетаскивание в папку по-прежнему шлёт '
        'MenuControlSetCategoryParent', (tester) async {
      final rig = await _pump(tester, seed: _folders());
      _drag(tester, 0, 2, 1);
      expect(rig.control.events, [
        const MenuControlSetCategoryParent(categoryId: 3, parentCategoryId: 1),
      ]);
    });
  });

  /// Как блок: переставляет блюда категории и отдаёт новое состояние.
  void reflect(MenuSectionRig rig, MenuControlReorderProducts e) {
    final state = rig.control.state;
    // ignore: invalid_use_of_visible_for_testing_member
    rig.control.emit(
      state.copyWith(
        categories: [
          for (final c in state.categories)
            if (c.id != e.categoryId)
              c
            else
              c.copyWith(
                products: () {
                  final list = List.of(c.products);
                  list.insert(e.newIndex, list.removeAt(e.oldIndex));
                  return list;
                }(),
              ),
        ],
      ),
    );
  }

  testWidgets('блюда: стрелки шлют MenuControlReorderProducts, как и '
      'перетаскивание', (tester) async {
    final rig = await _pump(tester);

    // Открыта первая категория, «Шашлыки»: блюда 100…103.
    await tester.tap(find.byKey(const ValueKey('dish_down_100')));
    await tester.pump();
    expect(rig.control.events, [
      const MenuControlReorderProducts(categoryId: 1, oldIndex: 0, newIndex: 1),
    ]);
  });

  testWidgets('блюда: перетаскивание шлёт то же событие', (tester) async {
    final rig = await _pump(tester);
    _drag(tester, 1, 0, 2);
    expect(rig.control.events, [
      const MenuControlReorderProducts(categoryId: 1, oldIndex: 0, newIndex: 1),
    ]);
    rig.control.events.clear();
    reflect(
      rig,
      const MenuControlReorderProducts(categoryId: 1, oldIndex: 0, newIndex: 1),
    );
    await tester.pump();
    _drag(tester, 1, 1, 0);
    expect(rig.control.events, [
      const MenuControlReorderProducts(categoryId: 1, oldIndex: 1, newIndex: 0),
    ]);
  });

  testWidgets('блюда: краям некуда', (tester) async {
    final rig = await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('dish_up_100')));
    await tester.tap(find.byKey(const ValueKey('dish_down_103')));
    await tester.pump();
    expect(rig.control.events, isEmpty);
  });

  testWidgets('блюда: два быстрых касания — второе событие уходит только '
      'после обновления состояния; пока ждём — крутилка, стрелки и '
      'перетаскивание выключены', (tester) async {
    final rig = await _pump(tester);
    const first = MenuControlReorderProducts(
      categoryId: 1,
      oldIndex: 0,
      newIndex: 1,
    );

    await tester.tap(find.byKey(const ValueKey('dish_down_100')));
    await tester.pump();
    expect(rig.control.events, [first]);
    expect(find.byKey(const ValueKey('dish_order_busy')), findsOneWidget);

    // Второе касание и перетаскивание до ответа блока — никуда не уходят.
    await tester.tap(find.byKey(const ValueKey('dish_down_100')));
    await tester.tap(find.byKey(const ValueKey('dish_down_101')));
    _drag(tester, 1, 2, 0);
    await tester.pump();
    expect(rig.control.events, [first]);

    // Блок отразил перестановку: 101, 100, 102, 103.
    reflect(rig, first);
    await tester.pump();
    expect(find.byKey(const ValueKey('dish_order_busy')), findsNothing);

    // Теперь второе касание считается уже по новому списку.
    await tester.tap(find.byKey(const ValueKey('dish_down_100')));
    await tester.pump();
    expect(rig.control.events, [
      first,
      const MenuControlReorderProducts(categoryId: 1, oldIndex: 1, newIndex: 2),
    ]);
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

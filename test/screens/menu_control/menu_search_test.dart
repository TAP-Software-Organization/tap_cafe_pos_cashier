import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/menu_control/categories/dish_row.dart';
import 'package:tap_console/screens/menu_control/categories/menu_search.dart';
import 'package:tap_console/screens/menu_control/menu_control_tab_screen.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';

import '../../support/sections_fakes.dart';
import '../../support/sections_preview.dart';

/// Поиск в «Меню»: плитка «Найти» справа открывает поле; ищет по уже
/// загруженным категориям и блюдам, запросов не шлёт. Найденные блюда стоят
/// в правой карточке одним списком, у строки — её категория и те же
/// действия, что в категории.

Future<MenuSectionRig> _pump(
  WidgetTester tester, {
  Size size = sectionWide,
  MenuControlState? seed,
}) async {
  final rig = MenuSectionRig(seed: seed);
  addTearDown(rig.close);
  await pumpSection(
    tester,
    size: size,
    tab: DashboardTab.menu,
    providers: rig.providers,
    body: const MenuControlTabScreen(),
  );
  rig.control.events.clear();
  return rig;
}

Future<void> _find(WidgetTester tester, String query) async {
  await tester.tap(find.byKey(const ValueKey('menu_find')));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(
      of: find.byKey(const ValueKey('menu_search')),
      matching: find.byType(TextField),
    ),
    query,
  );
  await tester.pumpAndSettle();
}

void main() {
  test('поиск: блюдо сужает категорию, категория стоит целиком, папка видна '
      'над найденным', () {
    final all = [
      menuCategory(1, 'Напитки', const []),
      menuCategory(2, 'Чай', const [
        ('Зелёный', 10),
        ('Чёрный', 10),
      ], parent: 1),
      menuCategory(3, 'Супы', const [('Шурпа', 40), ('Суп дня', 30)]),
    ];

    final dish = secGlassSearchMenu(all, 'зелён');
    expect(dish.shown.map((c) => c.id), [1, 2]);
    expect(dish.shown.last.products.map((p) => p.name), ['Зелёный']);
    expect(dish.open, {1, 2});

    final category = secGlassSearchMenu(all, 'суп');
    expect(category.shown.map((c) => c.id), [3]);
    expect(category.shown.single.products, hasLength(2));

    final folder = secGlassSearchMenu(all, 'напитки');
    expect(folder.shown.map((c) => c.id), [1, 2]);

    expect(secGlassSearchMenu(all, 'пицца').shown, isEmpty);
  });

  testWidgets('«Найти» открывает поле; найденные блюда — списком с названием '
      'категории, без запросов', (tester) async {
    final rig = await _pump(tester);
    expect(find.byKey(const ValueKey('menu_search')), findsNothing);

    await _find(tester, 'шурп');

    // «Шурпа» из «Супов» — хотя открыта была первая категория.
    final row = find.widgetWithText(DishRow, 'Шурпа');
    expect(row, findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.text('Супы')),
      findsOneWidget,
    );
    expect(find.widgetWithText(DishRow, 'Лагман'), findsNothing);
    expect(find.widgetWithText(DishRow, 'Люля-кебаб'), findsNothing);
    // Слева — только категории, где нашлось.
    expect(find.widgetWithText(GlassMasterRow, 'Супы'), findsOneWidget);
    expect(find.widgetWithText(GlassMasterRow, 'Салаты'), findsNothing);
    // Поиск ничего не шлёт.
    expect(rig.control.events, isEmpty);
  });

  testWidgets('у найденной строки те же действия: выключатель и удаление с '
      'подтверждением', (tester) async {
    final rig = await _pump(tester);
    await _find(tester, 'шурпа');
    final row = find.widgetWithText(DishRow, 'Шурпа');

    await tester.tap(find.descendant(of: row, matching: find.byType(DsSwitch)));
    await tester.pump();
    expect(rig.control.events, [
      const MenuControlToggleAvailability(productId: 200, isAvailable: false),
    ]);
    rig.control.events.clear();

    expect(
      find.descendant(of: row, matching: find.text('Изменить')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: row, matching: find.byType(PopupMenuButton<int>)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить').last);
    await tester.pumpAndSettle();
    // Сперва вопрос — событие только после подтверждения.
    expect(rig.control.events, isEmpty);
    await tester.tap(find.text('Удалить').last);
    await tester.pumpAndSettle();
    expect(rig.control.events, [const MenuControlDeleteProduct(200)]);
  });

  testWidgets('ничего не нашлось — так и сказано; второе касание «Найти» '
      'возвращает категорию', (tester) async {
    await _pump(tester);
    await _find(tester, 'пицца');
    expect(find.text('Ничего не найдено'), findsOneWidget);
    expect(find.byType(DishRow), findsNothing);

    await tester.tap(find.byKey(const ValueKey('menu_find')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('menu_search')), findsNothing);
    expect(find.widgetWithText(DishRow, 'Люля-кебаб'), findsOneWidget);
    expect(find.widgetWithText(GlassMasterRow, 'Салаты'), findsOneWidget);
  });

  testWidgets('касание категории под поиском открывает её целиком', (
    tester,
  ) async {
    await _pump(tester);
    await _find(tester, 'шурпа');

    await tester.tap(find.widgetWithText(GlassMasterRow, 'Супы'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('menu_search')), findsNothing);
    expect(find.widgetWithText(DishRow, 'Шурпа'), findsOneWidget);
    expect(find.widgetWithText(DishRow, 'Лагман'), findsOneWidget);
  });

  testWidgets('под поиском порядок не меняют: ни стрелок, ни ручек', (
    tester,
  ) async {
    final rig = await _pump(tester);
    await tester.tap(find.text('Порядок'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tree_up_1')), findsOneWidget);

    await _find(tester, 'шашлык');
    expect(find.byKey(const ValueKey('tree_up_1')), findsNothing);
    expect(find.byKey(const ValueKey('dish_up_100')), findsNothing);
    expect(find.byType(ReorderableListView), findsNothing);
    expect(rig.control.events, isEmpty);
  });

  for (final size in sectionSizes) {
    testWidgets('поиск без переполнений: ${sizeTag(size)}', (tester) async {
      await _pump(tester, size: size);
      await _find(tester, 'а');
      expect(tester.takeException(), isNull);
      expect(find.byType(DishRow), findsWidgets);
    });
  }
}

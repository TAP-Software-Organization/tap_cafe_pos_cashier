import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/menu_control/menu_control_tab_screen.dart';
import 'package:tap_console/screens/menu_tab_screen.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';

import '../../support/sections_fakes.dart';
import '../../support/sections_preview.dart';

/// Раздел «Меню» шторки: настройки меню (прежнее «Управление») и «Витрина»
/// (прежняя вкладка «Меню»). Кто какую вкладку видит — по правам, как было
/// у прежних экранов; действия — плитками в правой колонке.

Future<MenuSectionRig> _pump(
  WidgetTester tester, {
  required List<String> permissions,
  Size size = sectionWide,
  MenuControlState? seed,
  ValueChanged<Product>? onShowProductDetails,
}) async {
  final rig = MenuSectionRig(seed: seed);
  addTearDown(rig.close);
  await pumpSection(
    tester,
    size: size,
    tab: DashboardTab.menu,
    permissions: permissions,
    providers: rig.providers,
    body: MenuControlTabScreen(onShowProductDetails: onShowProductDetails),
  );
  return rig;
}

/// Подписи вкладок раздела, слева направо.
List<String> _tabs(WidgetTester tester) {
  final segment = find.byWidgetPredicate((w) => w is DsSegment);
  if (segment.evaluate().isEmpty) return const [];
  return [
    for (final label in const ['Категории', 'Дополнения', 'Комбо', 'Витрина'])
      if (find
          .descendant(of: segment.first, matching: find.text(label))
          .evaluate()
          .isNotEmpty)
        label,
  ];
}

List<String> _tiles(WidgetTester tester) => [
  for (final tile in tester.widgetList<GlassSectionAction>(
    find.byType(GlassSectionAction),
  ))
    tile.label,
];

void main() {
  setUp(MenuControlTabScreen.forgetSection);

  group('вкладки по правам', () {
    testWidgets('владелец: категории, дополнения, комбо и витрина', (
      tester,
    ) async {
      await _pump(tester, permissions: ownerPermissions);

      expect(tester.takeException(), isNull);
      expect(_tabs(tester), ['Категории', 'Дополнения', 'Комбо', 'Витрина']);
      // Открывается на настройках меню, не на витрине.
      // В дереве слева и в шапке карточки справа.
      expect(find.text('Шашлыки'), findsNWidgets(2));
      expect(find.byType(MenuTabScreen), findsNothing);
    });

    testWidgets('только menu.manage: три вкладки настроек, витрины нет', (
      tester,
    ) async {
      await _pump(tester, permissions: const [AppPermissions.menuManage]);

      expect(_tabs(tester), ['Категории', 'Дополнения', 'Комбо']);
      expect(find.text('Витрина'), findsNothing);
    });

    testWidgets('только menu.set_active: категории и комбо, добавлять нельзя', (
      tester,
    ) async {
      await _pump(tester, permissions: const [AppPermissions.menuSetActive]);

      expect(_tabs(tester), ['Категории', 'Комбо']);
      expect(find.text('Дополнения'), findsNothing);
      // Прежнее условие: «Добавить категорию» — только при menu.manage.
      expect(_tiles(tester), isEmpty);
      expect(find.text('Новое блюдо'), findsNothing);
      expect(find.byTooltip('Удалить'), findsNothing);

      await tester.tap(find.text('Комбо'));
      await tester.pumpAndSettle();
      expect(_tiles(tester), isEmpty);
      expect(find.text('Обед'), findsOneWidget);
    });

    testWidgets('кассир: одна витрина, без переключателя — экран как был', (
      tester,
    ) async {
      await _pump(
        tester,
        permissions: const [
          AppPermissions.ordersCreate,
          AppPermissions.ordersView,
        ],
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(MenuTabScreen), findsOneWidget);
      expect(_tabs(tester), isEmpty);
      expect(find.text('Витрина'), findsNothing);
      expect(find.text('Лимонад'), findsOneWidget);
      expect(find.byType(GlassSectionAction), findsNothing);
    });

    testWidgets('только menu.view: витрина без корзины', (tester) async {
      await _pump(tester, permissions: const [AppPermissions.menuView]);

      expect(find.byType(MenuTabScreen), findsOneWidget);
      expect(find.text('Лимонад'), findsOneWidget);
    });
  });

  group('на чём раздел открывается', () {
    testWidgets('есть menu.manage — на «Категориях»', (tester) async {
      await _pump(
        tester,
        permissions: const [AppPermissions.menuManage, AppPermissions.menuView],
      );

      expect(find.byType(MenuTabScreen), findsNothing);
      // В дереве слева и в шапке карточки справа.
      expect(find.text('Шашлыки'), findsNWidgets(2));
    });

    testWidgets('нет menu.manage — на «Витрине», как раньше открывалась '
        'вкладка «Меню»', (tester) async {
      await _pump(
        tester,
        permissions: const [
          AppPermissions.menuSetActive,
          AppPermissions.ordersCreate,
        ],
      );

      expect(_tabs(tester), ['Категории', 'Комбо', 'Витрина']);
      expect(find.byType(MenuTabScreen), findsOneWidget);
      expect(find.text('Лимонад'), findsOneWidget);

      // Настройки меню рядом, в одно касание.
      await tester.tap(find.text('Категории'));
      await tester.pumpAndSettle();
      // В дереве слева и в шапке карточки справа.
      expect(find.text('Шашлыки'), findsNWidgets(2));
    });

    testWidgets('выбранная вкладка помнится до конца сеанса', (tester) async {
      await _pump(tester, permissions: ownerPermissions);
      await tester.tap(find.text('Комбо'));
      await tester.pumpAndSettle();
      expect(find.text('Обед'), findsOneWidget);

      // Ушли в другой раздел и вернулись: экран собран заново.
      await _pump(tester, permissions: ownerPermissions);
      expect(find.text('Обед'), findsOneWidget);
      expect(find.text('Шашлыки'), findsNothing);

      // У кого этой вкладки нет, тот открывает раздел по своему правилу.
      await _pump(tester, permissions: const [AppPermissions.ordersCreate]);
      expect(find.byType(MenuTabScreen), findsOneWidget);
    });
  });

  group('витрина у владельца', () {
    testWidgets('открывается своей вкладкой и отдаёт блюдо дашборду', (
      tester,
    ) async {
      final shown = <Product>[];
      await _pump(
        tester,
        permissions: ownerPermissions,
        onShowProductDetails: shown.add,
      );

      await tester.tap(find.text('Витрина'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(MenuTabScreen), findsOneWidget);
      expect(find.text('Лимонад'), findsOneWidget);
      // Переключатель остаётся: с витрины есть дорога назад.
      expect(_tabs(tester), ['Категории', 'Дополнения', 'Комбо', 'Витрина']);
      expect(
        tester
            .widget<MenuTabScreen>(find.byType(MenuTabScreen))
            .onShowProductDetails,
        isNotNull,
      );

      await tester.tap(find.text('Категории'));
      await tester.pumpAndSettle();
      expect(find.byType(MenuTabScreen), findsNothing);
      // В дереве слева и в шапке карточки справа.
      expect(find.text('Шашлыки'), findsNWidgets(2));
    });
  });

  group('действия — плитками справа', () {
    testWidgets('категории: плитки макета, красная одна — «Новое блюдо»', (
      tester,
    ) async {
      final rig = await _pump(tester, permissions: ownerPermissions);

      expect(_tiles(tester), [
        'Новое блюдо',
        'Категория',
        'Найти',
        'Порядок',
        'Изменить',
        'Ещё',
      ]);
      final tiles = tester
          .widgetList<GlassSectionAction>(find.byType(GlassSectionAction))
          .toList();
      expect(tiles.first.tone, GlassTileTone.primary);
      expect(tiles.where((t) => t.tone == GlassTileTone.primary), hasLength(1));

      // «Категория» заводит новую категорию — тем же событием, что прежняя
      // кнопка «Добавить категорию».
      rig.control.events.clear();
      await tester.tap(find.text('Категория'));
      await tester.pump();
      expect(rig.control.events, [isA<MenuControlAddCategory>()]);
    });

    testWidgets('категории: дерево слева, выбранная чёрная, справа её блюда', (
      tester,
    ) async {
      await _pump(tester, permissions: ownerPermissions);

      List<GlassMasterRow> rows() => tester
          .widgetList<GlassMasterRow>(find.byType(GlassMasterRow))
          .toList();
      expect(rows().map((r) => r.label), ['Шашлыки', 'Супы', 'Салаты']);
      expect(rows().map((r) => r.count), ['4', '2', '1']);
      expect(rows().first.selected, isTrue);
      expect(find.text('Шашлык из баранины'), findsOneWidget);
      expect(find.text('Шурпа'), findsNothing);
      // Подпись под названием: сколько блюд и сколько в продаже.
      expect(find.textContaining('в продаже 4'), findsOneWidget);

      await tester.tap(find.text('Супы'));
      await tester.pumpAndSettle();
      expect(rows()[1].selected, isTrue);
      expect(find.text('Шурпа'), findsOneWidget);
      expect(find.text('Шашлык из баранины'), findsNothing);

      // Дерево левее карточки блюд.
      expect(
        tester.getRect(find.byType(GlassMasterRow).first).right,
        lessThan(tester.getRect(find.text('Шурпа')).left),
      );
    });

    testWidgets('категории: «Изменить» и «Ещё» действуют на выбранную', (
      tester,
    ) async {
      final rig = await _pump(tester, permissions: ownerPermissions);
      await tester.tap(find.text('Супы'));
      await tester.pumpAndSettle();

      rig.control.events.clear();
      await tester.tap(
        find.descendant(
          of: find.byType(GlassActionColumn),
          matching: find.text('Изменить'),
        ),
      );
      await tester.pump();
      expect(rig.control.events, [
        isA<MenuControlStartEditingCategory>().having(
          (e) => e.categoryId,
          'categoryId',
          2,
        ),
      ]);

      // Удаление — под «Ещё», с прежним подтверждением.
      rig.control.events.clear();
      await tester.tap(find.text('Ещё'));
      await tester.pumpAndSettle();
      expect(find.text('Добавить готовое'), findsOneWidget);
      await tester.tap(find.text('Удалить').last);
      await tester.pumpAndSettle();
      expect(rig.control.events, isEmpty, reason: 'сначала спрашивает');
      expect(find.text('Отмена'), findsOneWidget);
    });

    testWidgets('категории: ручки для перетаскивания — только в режиме '
        '«Порядок»', (tester) async {
      await _pump(tester, permissions: ownerPermissions);
      final handles = find.byWidgetPredicate(
        (w) => w is GlassGlyph && w.glyph == GlassIcons.swap,
      );

      expect(handles, findsNothing);
      await tester.tap(find.text('Порядок'));
      await tester.pumpAndSettle();
      // Три категории в дереве и четыре блюда выбранной.
      expect(handles, findsNWidgets(7));
      expect(find.byType(ReorderableListView), findsNWidgets(2));

      await tester.tap(find.text('Готово'));
      await tester.pumpAndSettle();
      expect(handles, findsNothing);
    });

    testWidgets('категории: блюдо удаляют из «⋯» строки, с подтверждением', (
      tester,
    ) async {
      final rig = await _pump(tester, permissions: ownerPermissions);
      rig.control.events.clear();

      await tester.tap(find.byTooltip('Удалить').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Удалить').last);
      await tester.pumpAndSettle();
      expect(rig.control.events, isEmpty, reason: 'сначала спрашивает');
      expect(find.text('Отмена'), findsOneWidget);
    });

    testWidgets('дополнения: «Добавить» и «Удалить всё» красным текстом', (
      tester,
    ) async {
      await _pump(tester, permissions: ownerPermissions);
      await tester.tap(find.text('Дополнения'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(_tiles(tester), ['Добавить extra', 'Удалить всё']);
      final tiles = tester
          .widgetList<GlassSectionAction>(find.byType(GlassSectionAction))
          .toList();
      expect(tiles[0].tone, GlassTileTone.primary);
      expect(tiles[1].tone, GlassTileTone.danger);
      expect(tiles[1].onPressed, isNotNull);
      expect(find.text('Лук маринованный'), findsOneWidget);
      // Слева список со счётчиком, выбранное — чёрное; справа строки.
      final master = tester.widget<GlassMasterRow>(
        find.byType(GlassMasterRow).first,
      );
      expect(master.label, 'Все дополнения');
      expect(master.count, '2');
      expect(master.selected, isTrue);
      // В строке — «Изменить»; техкарта и удаление — под «⋯».
      expect(find.text('Изменить'), findsNWidgets(2));
      expect(find.text('Техкарта'), findsNothing);
      await tester.tap(find.byTooltip('Ещё').first);
      await tester.pumpAndSettle();
      expect(find.text('Техкарта'), findsOneWidget);
      await tester.tap(find.text('Удалить').last);
      await tester.pumpAndSettle();
      expect(find.text('Отмена'), findsOneWidget, reason: 'сначала спрашивает');
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();

      // «Удалить всё» спрашивает, прежде чем что-то делать.
      await tester.tap(find.text('Удалить всё'));
      await tester.pumpAndSettle();
      expect(find.text('Отмена'), findsOneWidget);
    });

    testWidgets('дополнения: удалять нечего — плитка не нажимается', (
      tester,
    ) async {
      await _pump(
        tester,
        permissions: ownerPermissions,
        seed: const MenuControlState(),
      );
      await tester.tap(find.text('Дополнения'));
      await tester.pumpAndSettle();

      final tiles = tester
          .widgetList<GlassSectionAction>(find.byType(GlassSectionAction))
          .toList();
      expect(tiles[1].label, 'Удалить всё');
      expect(tiles[1].onPressed, isNull);
    });

    testWidgets('комбо: «Новое комбо» открывает форму', (tester) async {
      await _pump(tester, permissions: ownerPermissions);
      await tester.tap(find.text('Комбо'));
      await tester.pumpAndSettle();

      expect(_tiles(tester), ['Новое комбо']);
      expect(find.text('Обед'), findsOneWidget);
      final master = tester.widget<GlassMasterRow>(
        find.byType(GlassMasterRow).first,
      );
      expect(master.label, 'Все комбо');
      expect(master.count, '1');
      expect(master.selected, isTrue);
      // Строка комбо: цена, выключатель и «Изменить».
      expect(find.text('120.00 m'), findsOneWidget);
      expect(find.byType(DsSwitch), findsOneWidget);
      expect(find.text('Изменить'), findsOneWidget);

      await tester.tap(find.text('Новое комбо'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Отмена'), findsOneWidget);
    });
  });

  group('загрузка данных', () {
    testWidgets('владелец: категории, комбо, дополнения, фудкост', (
      tester,
    ) async {
      final rig = await _pump(tester, permissions: ownerPermissions);

      expect(
        rig.control.events.whereType<MenuControlFetchCategories>(),
        isNotEmpty,
      );
      expect(
        rig.control.events.whereType<MenuControlFetchCombos>(),
        isNotEmpty,
      );
      expect(
        rig.control.events.whereType<MenuControlFetchExtras>(),
        isNotEmpty,
      );
      expect(
        rig.control.events.whereType<MenuControlFetchFoodCosts>(),
        hasLength(1),
      );
      // Залы тому, кто принимает заказы, уже загрузил дашборд при входе:
      // второго такого же запроса экран не шлёт.
      expect(rig.tables.events, isEmpty);
    });

    testWidgets('tables.manage без orders.create — залы грузит сам экран, '
        'один раз', (tester) async {
      final rig = await _pump(
        tester,
        permissions: const [
          AppPermissions.menuManage,
          AppPermissions.tablesManage,
        ],
      );

      expect(rig.tables.events, [isA<TablesControlFetchAll>()]);
    });

    testWidgets('кассир со складом на витрине фудкост не спрашивает', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        permissions: const [
          AppPermissions.ordersCreate,
          AppPermissions.stockView,
        ],
      );

      expect(find.byType(MenuTabScreen), findsOneWidget);
      expect(rig.control.events, isEmpty);
    });

    testWidgets('кассир на витрине ничего из настроек не запрашивает', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        permissions: const [AppPermissions.ordersCreate],
      );

      expect(rig.control.events, isEmpty);
      expect(rig.tables.events, isEmpty);
    });

    testWidgets('menu.set_active: без дополнений и без фудкоста', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        permissions: const [AppPermissions.menuSetActive],
      );

      expect(
        rig.control.events.whereType<MenuControlFetchCategories>(),
        isNotEmpty,
      );
      expect(rig.control.events.whereType<MenuControlFetchExtras>(), isEmpty);
      expect(
        rig.control.events.whereType<MenuControlFetchFoodCosts>(),
        isEmpty,
      );
    });
  });

  for (final size in sectionSizes) {
    testWidgets('без переполнений на всех вкладках: ${sizeTag(size)}', (
      tester,
    ) async {
      await _pump(tester, permissions: ownerPermissions, size: size);
      expect(tester.takeException(), isNull);

      for (final tab in const ['Дополнения', 'Комбо', 'Витрина', 'Категории']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: tab);
      }
    });
  }
}

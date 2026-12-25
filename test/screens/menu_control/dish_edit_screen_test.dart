// Editing a dish happens on a screen, not inside the row.
//
// It used to unfold in place: three name fields, the ingredients, the extras,
// the portions, the station and every category the cafe has, all in the space
// of a line of a list. On a menu with thirty categories the chips alone filled
// the screen, and the dish being edited sat somewhere above the fold.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/menu_control/menu_control_bloc.dart';
import 'package:tap_console/blocs/menu_control/menu_control_state.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/category.dart';
import 'package:tap_console/models/modificator.dart';
import 'package:tap_console/models/product.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/menu_control/categories/category_section.dart';
import 'package:tap_console/screens/menu_control/categories/dish_row.dart';
import 'package:tap_console/screens/menu_control/dish_edit_screen.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';

class _MenuManagerAuth extends AuthProvider {
  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000001',
    username: 'admin',
    roleId: 'r1',
    roleName: 'BRANCH_ADMIN',
    branchId: 'b1',
    mustChangePin: false,
    permissions: const [AppPermissions.menuManage],
  );
}

/// A menu with more categories than fit on screen — the case the old editor
/// turned into a wall of chips.
List<Category> _categories() => [
  Category(id: 1, name: 'Hot Drinks', nameRu: 'Горячие напитки', products: []),
  for (var i = 2; i <= 24; i++)
    Category(id: i, name: 'Category $i', nameRu: 'Категория $i', products: []),
];

Category _category() => Category(
  id: 1,
  name: 'Hot Drinks',
  nameRu: 'Горячие напитки',
  products: [
    for (var i = 1; i <= 6; i++)
      Product(
        id: i,
        name: 'Dish $i',
        nameRu: 'Блюдо $i',
        price: (10 + i).toDouble(),
        // С добавкой: её название строка берёт через extension-метод, а он
        // не находится, если тип элемента потерялся — блюдо тогда падает, и
        // в релизе на его месте просто серый прямоугольник.
        modificators: const [
          Modificator(
            id: 1,
            nameTm: 'Goşmaça et',
            nameRu: 'Доп. мясо',
            nameEn: 'Extra meat',
            price: 15,
          ),
        ],
      ),
  ],
);

class _StubMenuControlBloc extends MenuControlBloc {
  _StubMenuControlBloc() {
    emit(MenuControlState(categories: _categories()));
  }
}

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(1600, 2400),
}) async {
  var expanded = true;
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => _MenuManagerAuth()),
      ],
      child: BlocProvider<MenuControlBloc>(
        create: (_) => _StubMenuControlBloc(),
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            // Раскрытием ведает список, а не сам раздел: иначе свёрнутые
            // категории раскрывались сами, стоило прокрутить мимо них.
            // Здесь за список отвечает эта обвязка.
            body: StatefulBuilder(
              builder: (context, setState) {
                return SingleChildScrollView(
                  child: CategorySection(
                    category: _category(),
                    index: 0,
                    isExpanded: expanded,
                    onToggleExpanded: () =>
                        setState(() => expanded = !expanded),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Строки берём напрямую: экран редактирования живёт в своём маршруте, и
/// искать контекст с Localizations среди двух страниц незачем.
final AppLocalizations _ru = lookupAppLocalizations(const Locale('ru'));

/// Кнопка «Изменить» у первого блюда, а не та же кнопка в шапке категории.
Future<void> _openFirstDish(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(DishRow).first,
      matching: find.text(_ru.edit),
    ),
  );
  await tester.pumpAndSettle();
}

/// Чипы в панели «Где показывать» — у добавок свои, и их считать не надо.
Finder _categoryChips() => find.descendant(
  of: find.ancestor(
    of: find.text(_ru.dishWhereShown),
    matching: find.byType(DishEditPanel),
  ),
  matching: find.byType(DsTagChip),
);

void main() {
  testWidgets('«Добавить блюдо» открывает экран, а не форму в списке', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.byType(DishEditScreen), findsNothing);

    // «Новое блюдо» — плитка экрана «Меню»; она зовёт это действие карточки.
    tester
        .state<CategorySectionState>(find.byType(CategorySection))
        .showAddDishDialog();
    await tester.pumpAndSettle();

    expect(find.byType(DishEditScreen), findsOneWidget);
    // Ни одной строки списка под экраном не видно — он отдельный, а не
    // вставка между блюдами.
    expect(find.byType(DishRow), findsNothing);
    expect(find.text(_ru.newDish), findsOneWidget);
  });

  testWidgets('кнопка работает и у свёрнутой категории', (tester) async {
    await _pump(tester);

    await tester.tap(find.text('Горячие напитки'));
    await tester.pumpAndSettle();
    expect(find.byType(DishRow), findsNothing, reason: 'не свернулась');

    // Кнопка живёт в шапке и видна даже у свёрнутой категории; экран
    // открывается без того, чтобы разворачивать её.
    // «Новое блюдо» — плитка экрана «Меню»; она зовёт это действие карточки.
    tester
        .state<CategorySectionState>(find.byType(CategorySection))
        .showAddDishDialog();
    await tester.pumpAndSettle();
    expect(find.byType(DishEditScreen), findsOneWidget);
  });

  testWidgets('«Изменить» открывает экран с данными блюда', (tester) async {
    await _pump(tester);

    await _openFirstDish(tester);

    expect(find.byType(DishEditScreen), findsOneWidget);
    // Заголовок стоит в полосе одной строкой с названием блюда.
    expect(
      find.textContaining(_ru.editDish, findRichText: true),
      findsOneWidget,
    );
    // Название и цена приехали в поля, а не только в заголовок.
    expect(find.widgetWithText(TextField, 'Блюдо 1'), findsOneWidget);
    // Цена — серым числом у своего раздела и в поле, когда раздел открыт.
    final price = tester.widget<GlassMasterRow>(
      find.widgetWithText(GlassMasterRow, _ru.secGlassDishPrice),
    );
    expect(price.count, '11.00');
    await tester.tap(find.text(_ru.secGlassDishPrice));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '11.00'), findsOneWidget);
  });

  testWidgets('категорий на экране — только выбранные, остальные за поиском', (
    tester,
  ) async {
    await _pump(tester);
    await _openFirstDish(tester);

    // Категории — свой раздел в списке слева.
    await tester.tap(find.widgetWithText(GlassMasterRow, _ru.dishWhereShown));
    await tester.pumpAndSettle();

    // Двадцать четыре категории больше не висят стеной: видна только та, в
    // которой блюдо лежит.
    expect(find.text('Категория 7'), findsNothing);
    expect(_categoryChips(), findsOneWidget);

    // «Добавить» есть и у добавок — берём кнопку именно из панели категорий.
    await tester.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text(_ru.dishWhereShown),
          matching: find.byType(DishEditPanel),
        ),
        matching: find.text(_ru.addAction),
      ),
    );
    await tester.pumpAndSettle();

    // Панель с поиском: по слову остаётся одна строка, по ней и выбирают.
    await tester.enterText(find.byType(TextField).last, 'Категория 7');
    await tester.pumpAndSettle();
    // В строках панели — только совпавшая (вторым «Категория 7» в дереве
    // идёт текст, набранный в поиске).
    final row = find.descendant(
      of: find.byType(DsRow),
      matching: find.text('Категория 7'),
    );
    expect(row, findsOneWidget);
    expect(find.text('Категория 8'), findsNothing);

    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();

    // Выбранное стало чипом рядом с исходной категорией.
    expect(_categoryChips(), findsNWidgets(2));
  });

  testWidgets('выход с правками спрашивает, а без правок — нет', (
    tester,
  ) async {
    await _pump(tester);
    await _openFirstDish(tester);

    // Возврат на экране есть дважды: слева вверху и плиткой внизу справа.
    expect(find.byIcon(Icons.arrow_back), findsNWidgets(2));
    await tester.tap(find.byType(GlassBackButton));
    await tester.pumpAndSettle();
    expect(
      find.byType(DishEditScreen),
      findsNothing,
      reason: 'ничего не меняли — спрашивать не о чем',
    );

    await _openFirstDish(tester);
    await tester.enterText(find.byType(TextField).first, 'Чорба');
    await tester.pumpAndSettle();

    await tester.tap(find.byType(GlassBackButton));
    await tester.pumpAndSettle();
    expect(find.text(_ru.discardChangesTitle), findsOneWidget);

    await tester.tap(find.text(_ru.keepEditing));
    await tester.pumpAndSettle();
    expect(find.byType(DishEditScreen), findsOneWidget, reason: 'остались');

    // Плитка возврата внизу справа и «Отмена» спрашивают так же.
    for (final label in [_ru.secGlassBackToMenu, _ru.cancel]) {
      await tester.tap(
        find.descendant(
          of: find.byType(GlassActionColumn),
          matching: find.text(label),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(_ru.discardChangesTitle), findsOneWidget, reason: label);
      await tester.tap(find.text(_ru.keepEditing));
      await tester.pumpAndSettle();
      expect(find.byType(DishEditScreen), findsOneWidget, reason: label);
    }
  });

  testWidgets('действия — плитками справа: сохранить красная и одна', (
    tester,
  ) async {
    await _pump(tester);
    await _openFirstDish(tester);

    final tiles = tester
        .widgetList<GlassSectionAction>(
          find.descendant(
            of: find.byType(GlassActionColumn),
            matching: find.byType(GlassSectionAction),
          ),
        )
        .toList();
    expect(tiles.first.label, _ru.save);
    expect(tiles.first.tone, GlassTileTone.primary);
    expect(tiles.first.onPressed, isNotNull);
    expect(tiles.where((t) => t.tone == GlassTileTone.primary), hasLength(1));
    expect(tiles.map((t) => t.label), contains(_ru.cancel));
    expect(tiles.last.label, _ru.secGlassBackToMenu);
    expect(find.byType(GlassPrimaryButton), findsNothing);
  });

  // Три окна кассы: панели листаются, колонка действий — нет.
  for (final size in const [
    Size(1366, 768),
    Size(1138, 710),
    Size(1024, 768),
  ]) {
    testWidgets('правка блюда без переполнений: '
        '${size.width.toInt()}×${size.height.toInt()}', (tester) async {
      await _pump(tester, size: size);
      await _openFirstDish(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(DishEditScreen), findsOneWidget);

      // Колонка действий входит по высоте целиком, возврат — внизу.
      final column = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(GlassActionColumn),
          matching: find.byType(Scrollable),
        ),
      );
      expect(column.position.maxScrollExtent, 0);
      final back = tester.getRect(
        find.ancestor(
          of: find.text(_ru.secGlassBackToMenu),
          matching: find.byType(GlassSectionAction),
        ),
      );
      expect(back.bottom, lessThanOrEqualTo(size.height));
      expect(back.right, lessThanOrEqualTo(size.width));
      // И верхний возврат на месте.
      expect(find.byType(GlassBackButton), findsOneWidget);
    });
  }
}

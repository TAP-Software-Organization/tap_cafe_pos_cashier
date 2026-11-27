// Полоса разделов на кассе под Windows.
//
// Полоса лежит боком, а мышь крутится вертикально. Горизонтальная прокрутка
// берёт из события колеса только горизонтальный сдвиг — которого у колеса
// нет, — и полоса не отзывалась ни на что: ни колесом, ни мышью, которой на
// десктопе тащить по умолчанию нельзя. Разделы за краем экрана были
// недостижимы вовсе.
//
// Второе: раздел выбирают не только нажатием по полосе. Прокрутка самой
// сетки блюд доходит до следующего раздела и отмечает его здесь — а полоса
// стояла на месте, и подсветка уезжала за край.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/category.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/widgets/category_nav_bar.dart';

List<Category> _manyCategories() => [
  for (var i = 1; i <= 14; i++)
    Category(
      id: i,
      name: 'Section $i',
      nameRu: 'Раздел $i',
      products: const [],
    ),
];

Future<void> _pump(
  WidgetTester tester, {
  int? selected,
  List<Category>? categories,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(800, 400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: CategoryNavBar(
            selectedCategoryId: selected,
            categories: categories ?? _manyCategories(),
            onCategorySelected: (_) {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

ScrollableState _strip(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first);

void main() {
  testWidgets('колесо мыши листает полосу вбок', (tester) async {
    await _pump(tester);
    expect(_strip(tester).position.pixels, 0);

    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    pointer.hover(tester.getCenter(find.byType(CategoryNavBar)));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 160)));
    await tester.pumpAndSettle();

    expect(_strip(tester).position.pixels, greaterThan(0));
  });

  testWidgets('дальше края полоса не уезжает', (tester) async {
    await _pump(tester);

    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    pointer.hover(tester.getCenter(find.byType(CategoryNavBar)));
    for (var i = 0; i < 40; i++) {
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, 300)));
    }
    await tester.pumpAndSettle();

    final position = _strip(tester).position;
    expect(position.pixels, position.maxScrollExtent);
  });

  testWidgets('мышью полосу можно тащить, как пальцем', (tester) async {
    // На планшете полосу листают пальцем, на кассе пальца нет: без этого
    // мышь на десктопе не таскает прокрутку вовсе.
    await _pump(tester);

    await tester.drag(
      find.byType(CategoryNavBar),
      const Offset(-200, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();

    expect(_strip(tester).position.pixels, greaterThan(0));
  });

  testWidgets('выбранный раздел полоса показывает сама', (tester) async {
    // Это и есть прокрутка сетки блюд: она отмечает здесь другой раздел.
    await _pump(tester);
    expect(_strip(tester).position.pixels, 0);

    await _pump(tester, selected: 13);
    await tester.pumpAndSettle();

    expect(_strip(tester).position.pixels, greaterThan(0));
    final chip = tester.getRect(find.text('Раздел 13'));
    final strip = tester.getRect(find.byType(CategoryNavBar));
    expect(chip.left, greaterThanOrEqualTo(strip.left));
    expect(chip.right, lessThanOrEqualTo(strip.right));
  });

  testWidgets('короткой полосе двигаться некуда, и она стоит', (tester) async {
    await _pump(
      tester,
      categories: [
        const Category(id: 1, name: 'One', nameRu: 'Один', products: []),
        const Category(id: 2, name: 'Two', nameRu: 'Два', products: []),
      ],
      selected: 2,
    );

    expect(_strip(tester).position.pixels, 0);
  });
}

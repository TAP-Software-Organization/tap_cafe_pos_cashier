import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/menu_control/categories/category_delete.dart';
import 'package:tap_console/screens/menu_control/categories/category_tree.dart';

/// Что уходит вместе с категорией и что находит поиск по свёрнутому списку
/// (Расул, 24 дек 2026). Число в вопросе — это то, на что человек
/// соглашается, и ошибиться в нём нельзя.
Product _dish(int id, String name) =>
    Product(id: id, name: name, nameRu: name, price: 10);

Category _cat(
  int id,
  String name, {
  int? parent,
  List<Product> products = const [],
}) => Category(
  id: id,
  name: name,
  nameRu: name,
  parentCategoryId: parent,
  products: products,
);

void main() {
  final green = _dish(1, 'Зелёный чай');
  final both = _dish(2, 'Чайный набор');
  final borsch = _dish(3, 'Борщ');
  final all = [
    _cat(1, 'Напитки'),
    _cat(2, 'Чай', parent: 1, products: [green, both]),
    _cat(3, 'Кофе', parent: 1),
    _cat(4, 'Супы', products: [borsch, both]),
  ];

  group('что уйдёт вместе с категорией', () {
    test('папка уносит категории и блюда, которых нет в других местах', () {
      final goes = whatGoesWith(
        all[0],
        all,
        combos: [
          [2],
          [2, 4],
          [4],
        ],
      );
      expect(goes.categories, 2);
      expect(goes.dishes, 1);
      expect(goes.combos, 1);
      expect(goes.kept, 2, reason: 'набор и комбо остаются в «Супах»');
    });

    test('пустая — ничего', () {
      expect(whatGoesWith(all[2], all).isEmpty, isTrue);
    });
  });

  group('вопрос', () {
    final ru = lookupAppLocalizations(const Locale('ru'));

    test('называет, что внутри, и подсказывает «выключить»', () {
      final text = deleteCategoryQuestion(
        ru,
        'Напитки',
        const CategoryGoes(categories: 2, dishes: 5, combos: 1, kept: 3),
      );
      expect(text, contains('2 категории, 5 блюд, комбо: 1'));
      expect(text, contains('Останется в других категориях: 3'));
      expect(text, contains('переключател'));
    });

    test('у пустой числа не называет', () {
      final text = deleteCategoryQuestion(ru, 'test', const CategoryGoes());
      expect(text, startsWith('Удалить «test»?'));
      expect(text, isNot(contains('внутри')));
    });
  });

  group('поиск по свёрнутому списку', () {
    test('блюдо внутри папки: папка и категория раскрыты, лишнего нет', () {
      final r = searchCategories(all, 'зелёный');
      expect(r.shown.map((c) => c.id), [1, 2]);
      expect(r.open, {1, 2});
      expect(r.shown.last.products.map((p) => p.id), [1]);
    });

    test('имя категории: стоит со всеми блюдами, раскроет человек', () {
      final r = searchCategories(all, 'супы');
      expect(r.shown.map((c) => c.id), [4]);
      expect(r.open, isEmpty);
      expect(r.shown.single.products, hasLength(2));
    });

    test('нашлись и категория, и блюдо в ней — остальные блюда на месте', () {
      final r = searchCategories(all, 'чай');
      final tea = r.shown.firstWhere((c) => c.id == 2);
      expect(tea.products, hasLength(2));
      expect(r.open, containsAll([1, 2]));
    });

    test('имя папки показывает её категории', () {
      final r = searchCategories(all, 'напитки');
      expect(r.shown.map((c) => c.id), [1, 2, 3]);
      expect(r.open, {1});
    });

    test('ничего не нашлось — пусто', () {
      expect(searchCategories(all, 'пицца').shown, isEmpty);
    });
  });
}

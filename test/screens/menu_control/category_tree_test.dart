import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/menu_control/categories/category_tree.dart';

/// Папки над категориями в списке на кассе.
///
/// Касса показывала всё плоским списком: разложить меню по папкам она
/// давала, а посмотреть, что получилось, — нет. Единственным следом была
/// подсказка у иконки, и чтобы узнать расклад, приходилось наводить на
/// каждую категорию по очереди.
///
/// Проверяется именно арифметика: порядок показа и перевод индексов при
/// перетаскивании. На экране порядок один, в блоке — другой, и перепутать
/// их значит переставить не то, что тянут.
Category _cat(int id, String name, {int? parent}) => Category(
  id: id,
  name: name,
  nameRu: name,
  nameTm: name,
  parentCategoryId: parent,
  products: const [],
);

/// Имена в том порядке, в каком они оказались на экране.
List<String> _names(List<Category> cs) => cs.map((c) => c.name).toList();

void main() {
  group('порядок показа', () {
    test('дети идут сразу под своей папкой', () {
      // В плоском списке они лежат вперемешку — так их отдаёт сервер,
      // порядок там по sort_order, а не по родству.
      final all = [
        _cat(1, 'Напитки'),
        _cat(2, 'Чай', parent: 1),
        _cat(3, 'Еда'),
        _cat(4, 'Кофе', parent: 1),
      ];

      expect(_names(categoriesInDisplayOrder(all)), [
        'Напитки',
        'Чай',
        'Кофе',
        'Еда',
      ]);
    });

    test('меню без папок остаётся таким, каким было', () {
      final all = [_cat(1, 'Салаты'), _cat(2, 'Супы'), _cat(3, 'Горячее')];

      expect(_names(categoriesInDisplayOrder(all)), [
        'Салаты',
        'Супы',
        'Горячее',
      ]);
    });

    test('ребёнок без родителя не пропадает, а уходит в конец', () {
      // Иначе категория есть в базе, а на кассе её нет — и понять, куда она
      // делась, неоткуда.
      final all = [_cat(1, 'Еда'), _cat(9, 'Сирота', parent: 404)];

      expect(_names(categoriesInDisplayOrder(all)), ['Еда', 'Сирота']);
    });

    test('свёрнутая папка прячет то, что держит', () {
      // Пока сворачивание закрывало только собственные блюда папки, стрелка
      // переворачивалась впустую: блюд у папки нет, а её разделы лежат в
      // списке соседними строками и оставались на экране.
      final all = [
        _cat(1, 'Напитки'),
        _cat(2, 'Чай', parent: 1),
        _cat(3, 'Еда'),
        _cat(4, 'Кофе', parent: 1),
      ];

      expect(_names(categoriesInDisplayOrder(all, collapsed: {1})), [
        'Напитки',
        'Еда',
      ]);
    });

    test('сворачивается папка, а не ребёнок', () {
      // У ребёнка своих категорий нет, прятать ему нечего — список остаётся
      // как был, а не теряет строку.
      final all = [
        _cat(1, 'Напитки'),
        _cat(2, 'Чай', parent: 1),
        _cat(3, 'Еда'),
      ];

      expect(_names(categoriesInDisplayOrder(all, collapsed: {2})), [
        'Напитки',
        'Чай',
        'Еда',
      ]);
    });

    test('сирота не прячется под исчезнувшую папку', () {
      // Папки, под которой он лежал, в списке нет, и свернуть её некому:
      // спрятать сироту значит потерять его совсем.
      final all = [_cat(1, 'Еда'), _cat(9, 'Сирота', parent: 404)];

      expect(_names(categoriesInDisplayOrder(all, collapsed: {404})), [
        'Еда',
        'Сирота',
      ]);
    });

    test('папка знает, сколько держит', () {
      final all = [
        _cat(1, 'Напитки'),
        _cat(2, 'Чай', parent: 1),
        _cat(3, 'Кофе', parent: 1),
        _cat(4, 'Еда'),
      ];

      expect(categoriesHeldBy(all, all.first), 2);
      expect(categoriesHeldBy(all, all.last), 0);
    });
  });

  group('перетаскивание', () {
    //  показ: Напитки · Чай · Кофе · Еда
    //  плоско: Напитки(0) · Чай(1) · Еда(2) · Кофе(3)
    final all = [
      _cat(1, 'Напитки'),
      _cat(2, 'Чай', parent: 1),
      _cat(3, 'Еда'),
      _cat(4, 'Кофе', parent: 1),
    ];

    test('внутри папки переставляет, и по плоским местам', () {
      // «Кофе» (показ 2) тянут на место «Чая» (показ 1). В плоском списке
      // это места 3 и 1 — между ними лежит чужая «Еда», и её порядок
      // трогать нельзя.
      final move = categoryReorderTargets(all, 2, 1);

      expect(move, isNotNull);
      expect(move!.from, 3);
      expect(move.to, 1);
    });

    /// Расул, 21 дек 2026: «из одной папки на другую папку не переносится».
    /// Новый сосед решает: встал на место корневой — стал корневым.
    test('ребёнка вытаскивают из папки броском к корневым', () {
      // «Чай» (показ 1) тянут за конец списка, ниже корневой «Еды».
      final move = categoryReorderTargets(all, 1, 4);

      expect(move, isNotNull);
      expect(move!.movedOut, isTrue);
      expect(move.parent, isNull);
      expect(all[move.from].name, 'Чай');
    });

    test('внутри своей папки ребёнок доезжает до её конца', () {
      // Сброс на место корневой «Еды» означает «встать перед ней», то есть
      // последним в папке, — это свои, и перестановка разрешена.
      final move = categoryReorderTargets(all, 1, 3);

      expect(move, isNotNull);
      expect(move!.from, 1);
      expect(move.to, 3);
    });

    test('корневую затаскивают в папку броском на её содержимое', () {
      // «Еда» (показ 3) на «Чай» (показ 1), который лежит в «Напитках».
      final move = categoryReorderTargets(all, 3, 1);

      expect(move, isNotNull);
      expect(move!.movedOut, isTrue);
      expect(move.parent, 1); // «Напитки»
      expect(all[move.from].name, 'Еда');
    });

    /// Уровня два, и третий на экране не показался бы. Молчаливый отказ
    /// человек читает как «сломалось», поэтому экран скажет словами.
    test('папку с содержимым в другую папку не берут', () {
      final two = [
        _cat(1, 'Напитки'),
        _cat(2, 'Чай', parent: 1),
        _cat(3, 'Еда'),
        _cat(4, 'Супы', parent: 3),
      ];
      // «Еда» — папка с «Супами»; тянем её (показ 2) на «Чай» (показ 1).
      final move = categoryReorderTargets(two, 2, 1);

      expect(move, isNotNull);
      expect(move!.deep, isTrue);
    });

    test('внутри своей папки переезда нет, только порядок', () {
      final move = categoryReorderTargets(all, 2, 1);

      expect(move!.movedOut, isFalse);
      expect(move.deep, isFalse);
    });

    test('корневые между собой переставляются', () {
      final roots = [_cat(1, 'Салаты'), _cat(2, 'Супы'), _cat(3, 'Горячее')];

      final move = categoryReorderTargets(roots, 2, 0);

      expect(move, isNotNull);
      expect(move!.from, 2);
      expect(move.to, 0);
    });

    test('со свёрнутой папкой места считаются по тому, что видно', () {
      // На экране осталось «Напитки · Еда»: «Еду» (показ 1) тянут на место
      // «Напитков» (показ 0). Считать те же индексы по полному списку
      // значит взять «Чай» и переставить не то, что тянут.
      final move = categoryReorderTargets(all, 1, 0, collapsed: {1});

      expect(move, isNotNull);
      expect(move!.from, 2); // «Еда» в плоском списке
      expect(move.to, 0); // «Напитки»
    });

    test('бросок на то же место ничего не меняет', () {
      expect(categoryReorderTargets(all, 1, 2), isNull);
    });

    test('индекс за краем списка не роняет экран', () {
      expect(categoryReorderTargets(all, 0, 99), isNull);
      expect(categoryReorderTargets(all, -1, 0), isNull);
    });
  });
}

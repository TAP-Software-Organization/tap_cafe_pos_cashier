import '../../../models/models.dart';
import '../../../utils/search_match.dart';
import 'category_tree.dart';

/// Поиск по меню на экране «Стекло»: по уже загруженным категориям и блюдам,
/// по названию, без запросов.
///
/// Подпись и смысл ответа — те же, что у `searchCategories` из ветки
/// `c/menu-delete` (её поиск встанет сюда подстановкой одного вызова в
/// `categories_tab.dart`, после чего этот файл удаляется):
///
/// * `shown` — категории в порядке экрана, в которых что-то нашлось. Нашлось
///   блюдо — в категории оставлены только найденные; нашлась сама категория —
///   она стоит со всеми своими блюдами. Папка видна над всем, что в ней
///   нашлось; нашлась папка — видны её категории.
/// * `open` — что из показанного раскрыть: категории с найденными блюдами и
///   папки над найденным.
({List<Category> shown, Set<int> open}) secGlassSearchMenu(
  List<Category> all,
  String query,
) {
  bool hit(List<String?> names) => searchHit(query, names);
  final named = {
    for (final c in all)
      if (hit([c.name, c.nameTm, c.nameRu, c.nameEn])) c.id,
  };
  final keep = <int>{};
  final open = <int>{};
  final narrowed = <int, Category>{};
  for (final c in all) {
    final dishes = [
      for (final p in c.products)
        if (hit([p.name, p.nameTm, p.nameRu, p.nameEn])) p,
    ];
    final own = named.contains(c.id);
    if (!own && dishes.isEmpty && !named.contains(c.parentCategoryId)) {
      continue;
    }
    keep.add(c.id);
    if (dishes.isNotEmpty) {
      open.add(c.id);
      if (!own) narrowed[c.id] = c.copyWith(products: dishes);
    }
    final parent = c.parentCategoryId;
    if (parent != null) {
      keep.add(parent);
      open.add(parent);
    }
  }
  return (
    shown: [
      for (final c in categoriesInDisplayOrder(all))
        if (keep.contains(c.id)) narrowed[c.id] ?? c,
    ],
    open: open,
  );
}

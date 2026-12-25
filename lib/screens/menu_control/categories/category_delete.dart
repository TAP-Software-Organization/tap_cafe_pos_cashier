import '../../../l10n/app_localizations.dart';
import '../../../models/models.dart';

/// Что уйдёт вместе с категорией или папкой — сосчитанное до вопроса, чтобы
/// вопрос назвал число (Расул, 24 дек 2026: удалить значит удалить).
///
/// Правило то же, что на боксе и в облаке (`category-delete.ts`): папка
/// уходит со своими категориями; блюдо и комбо, которые были только в
/// уходящем, удаляются; те, что стоят ещё где-то, остаются там. Скрытая
/// категория — тоже «где-то»: скрыть не значит удалить.
class CategoryGoes {
  const CategoryGoes({
    this.categories = 0,
    this.dishes = 0,
    this.combos = 0,
    this.kept = 0,
  });

  /// Категорий внутри папки, сама она не в счёт.
  final int categories;
  final int dishes;
  final int combos;

  /// Блюда и комбо, которые останутся в других категориях.
  final int kept;

  bool get isEmpty => categories + dishes + combos + kept == 0;
}

/// [combos] — категории каждого комбо, уже в числовых id кассы.
CategoryGoes whatGoesWith(
  Category category,
  List<Category> all, {
  Iterable<List<int>> combos = const [],
}) {
  final inside = all
      .where((c) => c.parentCategoryId == category.id)
      .map((c) => c.id)
      .toSet();
  final gone = {category.id, ...inside};
  final live = all.map((c) => c.id).toSet();

  final going = <int>{};
  final staying = <int>{};
  for (final c in all) {
    (gone.contains(c.id) ? going : staying).addAll(c.products.map((p) => p.id));
  }

  var combosGone = 0;
  var combosKept = 0;
  for (final where in combos) {
    if (!where.any(gone.contains)) continue;
    where.any((id) => live.contains(id) && !gone.contains(id))
        ? combosKept++
        : combosGone++;
  }

  return CategoryGoes(
    categories: inside.length,
    dishes: going.difference(staying).length,
    combos: combosGone,
    kept: going.intersection(staying).length + combosKept,
  );
}

/// Вопрос перед удалением: что исчезнет, что останется и чем это отличается
/// от «скрыть».
String deleteCategoryQuestion(
  AppLocalizations l10n,
  String name,
  CategoryGoes goes,
) {
  final list = [
    if (goes.categories > 0) l10n.deleteGoesCategories(goes.categories),
    if (goes.dishes > 0) l10n.deleteGoesDishes(goes.dishes),
    if (goes.combos > 0) l10n.deleteGoesCombos(goes.combos),
  ].join(', ');
  return [
    list.isEmpty
        ? l10n.deleteCategoryConfirm(name)
        : l10n.deleteCategoryWithConfirm(name, list),
    if (goes.kept > 0) l10n.deleteKeptElsewhere(goes.kept),
    l10n.deleteIsNotHide,
  ].join('\n\n');
}

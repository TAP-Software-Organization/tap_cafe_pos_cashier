import '../../../models/models.dart';
import '../../../utils/search_match.dart';

/// Папки над категориями, как их видит список на кассе.
///
/// Отдельного признака «папка» нет и второго вида строки тоже: папка — это
/// категория, на которую указывают другие. Поэтому и порядок показа, и
/// правила перетаскивания считаются из самого списка.
///
/// Здесь только это: ни виджетов, ни состояния. Арифметика индексов —
/// единственное место, где такая правка может тихо переставить не то, что
/// тянут, и проверять её надо отдельно от экрана.

/// Порядок на экране: папка, сразу под ней — то, что в ней лежит.
///
/// Касса показывала всё одним плоским списком: разложить меню по папкам она
/// давала, а посмотреть, что получилось, — нет. Единственным следом была
/// подсказка у иконки, и чтобы узнать расклад, надо было навести на каждую
/// категорию по очереди.
///
/// Потерявшиеся дети — те, чей родитель исчез, — уходят в конец корня, а не
/// пропадают: иначе категория есть в базе, а на кассе её нет.
///
/// [collapsed] — папки, свёрнутые руками: их содержимое на экран не идёт.
/// Сворачивание считается здесь, а не в самой строке, потому что дети лежат
/// в списке отдельными строками, соседями своей папки, а не внутри неё.
/// Пока папка только закрывала собственные блюда, у неё их не было, и
/// стрелка переворачивалась впустую — список оставался как был.
///
/// Сирота не прячется ни под кого: его папки в списке нет, и спрятать его
/// значит потерять совсем.
List<Category> categoriesInDisplayOrder(
  List<Category> all, {
  Set<int> collapsed = const {},
}) {
  final childrenOf = <int, List<Category>>{};
  for (final c in all) {
    final parent = c.parentCategoryId;
    if (parent != null) childrenOf.putIfAbsent(parent, () => []).add(c);
  }

  final shown = <Category>[];
  for (final c in all) {
    if (c.parentCategoryId != null) continue;
    shown.add(c);
    if (collapsed.contains(c.id)) continue;
    shown.addAll(childrenOf[c.id] ?? const []);
  }
  for (final c in all) {
    final parent = c.parentCategoryId;
    if (parent != null && !all.any((x) => x.id == parent)) shown.add(c);
  }
  return shown;
}

/// Сколько категорий лежит внутри — ноль у всего, что не папка.
int categoriesHeldBy(List<Category> all, Category category) =>
    all.where((c) => c.parentCategoryId == category.id).length;

/// Куда переставить в плоском списке и в какой папке оказаться, или null,
/// если бросок ничего не меняет.
///
/// Папку меняют перетаскиванием: категорию тянут на строку той папки, где
/// ей место, и она туда переезжает (Расул, 21 дек 2026: «из одной папки на
/// другую папку не переносится»). Раньше бросок через границу молча
/// отменялся, и единственным путём было «Положить в папку» — оно осталось
/// для случаев, когда папка свёрнута или пуста и бросать не на что.
///
/// Правило одно и читается с экрана: **новый сосед решает**. Встал на место
/// строки, лежащей в папке, — оказался в той же папке; встал на место
/// корневой категории — стал корневым рядом с ней. Поэтому чтобы положить
/// категорию внутрь папки, её тянут на строку её содержимого, а не на саму
/// папку: бросок на папку значит «встать рядом с ней», как и выглядит.
///
/// Папку с содержимым внутрь другой папки не берут: уровня всего два, и
/// третий на экране не показался бы. Такой бросок возвращает [deep], чтобы
/// экран сказал об этом словами, а не отменил молча.
///
/// Блок переставляет по плоскому списку, а на экране порядок другой. Поэтому
/// берётся то, что тянут, и то, что лежит на месте назначения, и ищутся их
/// места в плоском списке: внутри группы относительный порядок от такой
/// перестановки меняется ровно так, как показано на экране, а чужие строки
/// между ними сохраняют свой.
/// [collapsed] здесь то же, что и в [categoriesInDisplayOrder], и передавать
/// его обязательно: индексы приходят с экрана, а на экране свёрнутых детей
/// нет. Посчитать их по полному списку значит взять соседнюю строку и
/// переставить не то, что тянут.
({int from, int to, int? parent, bool movedOut, bool deep})?
categoryReorderTargets(
  List<Category> all,
  int oldIndex,
  int newIndex, {
  Set<int> collapsed = const {},
}) {
  final shown = categoriesInDisplayOrder(all, collapsed: collapsed);
  // Как велит ReorderableListView: место вставки считается по списку, из
  // которого перетаскиваемое ещё не вынули.
  if (oldIndex < newIndex) newIndex -= 1;
  if (oldIndex == newIndex) return null;
  if (oldIndex < 0 || oldIndex >= shown.length) return null;
  if (newIndex < 0 || newIndex >= shown.length) return null;

  final dragged = shown[oldIndex];
  final target = shown[newIndex];
  final parent = target.parentCategoryId;
  final movedOut = parent != dragged.parentCategoryId;

  // Папка с содержимым внутрь другой папки не поместится: уровня два.
  if (movedOut && parent != null && categoriesHeldBy(all, dragged) > 0) {
    return (from: -1, to: -1, parent: parent, movedOut: true, deep: true);
  }

  final from = all.indexWhere((c) => c.id == dragged.id);
  final to = all.indexWhere((c) => c.id == target.id);
  if (from < 0 || to < 0 || (from == to && !movedOut)) return null;
  return (from: from, to: to, parent: parent, movedOut: movedOut, deep: false);
}

/// Что показать под поиском и что из этого раскрыть.
///
/// Списки открываются свёрнутыми (Расул, 24 дек 2026), и поиск обязан
/// находить то, что внутри. Нашлось блюдо — его категория раскрыта и
/// показывает только найденное; нашлась сама категория — она стоит со всеми
/// своими блюдами, раскроет её человек. Папка видна над всем, что в ней
/// нашлось; нашлась папка — видны её категории.
({List<Category> shown, Set<int> open}) searchCategories(
  List<Category> all,
  String query,
) {
  final named = {
    for (final c in all)
      if (searchHit(query, [c.name, c.nameTm, c.nameRu, c.nameEn])) c.id,
  };
  final keep = <int>{};
  final open = <int>{};
  final found = <int, Category>{};
  for (final c in all) {
    final products = c.products
        .where((p) => searchHit(query, [p.name, p.nameTm, p.nameRu, p.nameEn]))
        .toList();
    final own = named.contains(c.id);
    if (!own && products.isEmpty && !named.contains(c.parentCategoryId)) {
      continue;
    }
    keep.add(c.id);
    if (products.isNotEmpty) {
      open.add(c.id);
      // Нашлась и сама категория — остальные её блюда не прячем.
      if (!own) found[c.id] = c.copyWith(products: products);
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
        if (keep.contains(c.id)) found[c.id] ?? c,
    ],
    open: open,
  );
}

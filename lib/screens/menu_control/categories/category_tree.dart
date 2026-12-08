import '../../../models/models.dart';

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

/// Куда переставить в плоском списке, или null, если бросок не разрешён.
///
/// Таскать можно внутри своей папки и между категориями корня. Вынести
/// ребёнка в чужую папку или в корень перетаскиванием нельзя: для этого есть
/// «Положить в папку», которое спрашивает и показывает, куда кладёт. Бросок
/// через границу просто ничего не делает — список остаётся как был.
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
({int from, int to})? categoryReorderTargets(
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
  if (dragged.parentCategoryId != target.parentCategoryId) return null;

  final from = all.indexWhere((c) => c.id == dragged.id);
  final to = all.indexWhere((c) => c.id == target.id);
  if (from < 0 || to < 0 || from == to) return null;
  return (from: from, to: to);
}

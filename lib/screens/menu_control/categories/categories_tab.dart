import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/models.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/language_provider.dart';
import '../../../utils/glass_layout.dart';
import '../../../utils/tokens.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../widgets/ds/ds.dart';
import '../../../widgets/glass_section_scaffold.dart';
import '../shared/menu_control_section.dart';
import '../shared/menu_control_section_switcher.dart';
import 'add_existing_dishes_drawer.dart';
import 'category_section.dart';
import 'category_tree.dart';
import 'dish_row.dart';
import 'menu_search.dart';

/// Подпись пункта «в папку» у категории — где она стоит сейчас: название
/// папки, если лежит в ней; «Папка · N», если сама папка; иначе приглашение
/// «Положить в папку».
///
/// Считается из списка категорий, а не из состояния строки: строка
/// выбранной категории может быть ещё не собрана, и подпись не должна от
/// этого зависеть.
String categoryFolderLabel(
  AppLocalizations l10n,
  String lang,
  List<Category> all,
  Category category,
) {
  final holds = all.where((c) => c.parentCategoryId == category.id).length;
  if (holds > 0) return l10n.folderHolds(holds);
  final parentId = category.parentCategoryId;
  if (parentId == null) return l10n.folderPutInto;
  final parent = all.where((c) => c.id == parentId).firstOrNull;
  return parent?.getNameForLang(lang) ?? l10n.folderPutInto;
}

class CategoriesTab extends StatefulWidget {
  final ValueChanged<MenuControlSection> onSectionSelected;
  final List<MenuControlSection> visibleSections;

  const CategoriesTab({
    required this.onSectionSelected,
    required this.visibleSections,
  });

  @override
  State<CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<CategoriesTab> {
  Category? _addExistingCategory;

  /// Категория, открытая в карточке справа. Null — первая в списке.
  int? _selectedId;

  /// Режим «Порядок»: в дереве и у блюд появляются ручки, за которые
  /// строки тянут. В обычном виде ручек нет.
  bool _reorderMode = false;

  /// Поиск по меню: поле открывает плитка «Найти». Имена [_search] и
  /// [_searching] — как в ветке `c/menu-delete`, чтобы её поиск встал сюда
  /// подстановкой.
  final _search = TextEditingController();
  bool _searchOpen = false;

  bool get _searching => _searchOpen && _search.text.trim().isNotEmpty;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _closeSearch() {
    _searchOpen = false;
    _search.clear();
  }

  /// Папки, которые свернули руками.
  ///
  /// Свёрнутые, а не раскрытые: по умолчанию папка раскрыта, и пустое
  /// множество — это ровно то, что видит человек, открывший экран впервые.
  final _collapsed = <int>{};

  /// Карточка каждой категории держит своё состояние (поля названий при
  /// правке), а плитки справа зовут её действия — по ключу.
  final _sections = <int, GlobalKey<CategorySectionState>>{};

  GlobalKey<CategorySectionState> _sectionKey(int id) =>
      _sections.putIfAbsent(id, GlobalKey<CategorySectionState>.new);

  void _toggle(int categoryId) => setState(() {
    if (!_collapsed.remove(categoryId)) _collapsed.add(categoryId);
  });

  void _reorder(List<Category> all, int oldIndex, int newIndex) {
    // Под поиском видна часть списка: место в ней — не место в меню.
    if (_searching) return;
    final move = categoryReorderTargets(
      all,
      oldIndex,
      newIndex,
      collapsed: _collapsed,
    );
    if (move == null) return;
    final bloc = context.read<MenuControlBloc>();

    // Папку с содержимым внутрь другой папки не берут: уровня два, и третий
    // на экране не показался бы. Говорим словами — молчаливый отказ человек
    // читает как «сломалось».
    if (move.deep) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOf(context).menuFolderTooDeep)),
      );
      return;
    }

    // Сперва переезд в новую папку, потом место в ней: иначе порядок
    // считался бы по старому соседству.
    if (move.movedOut) {
      bloc.add(
        MenuControlSetCategoryParent(
          categoryId: all[move.from].id,
          parentCategoryId: move.parent,
        ),
      );
      return;
    }

    bloc.add(
      MenuControlReorderCategories(oldIndex: move.from, newIndex: move.to),
    );
  }

  /// Что открыто справа: категория, которую сейчас правят (новая встаёт
  /// сюда сама), иначе выбранная, иначе первая, в которой бывают блюда.
  Category? _selected(MenuControlState state, List<Category> shown) {
    Category? byId(int? id) => id == null
        ? null
        : state.categories.where((c) => c.id == id).firstOrNull;
    return byId(state.editingCategoryId) ??
        byId(_selectedId) ??
        shown
            .where((c) => categoriesHeldBy(state.categories, c) == 0)
            .firstOrNull ??
        shown.firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final canManageMenu = user?.canManageMenu ?? false;
    final l10n = l10nOf(context);
    final g = GlassLayout.of(context);

    return BlocConsumer<MenuControlBloc, MenuControlState>(
      listenWhen: (previous, current) =>
          (previous.successMessage != current.successMessage &&
              current.successMessage != null) ||
          (previous.isUpdating && !current.isUpdating && current.error == null),
      listener: (context, state) {
        context.read<MenuBloc>().add(MenuLoadCategories());
      },
      builder: (context, state) {
        // Правка категории важнее поиска: её поля должны быть на виду.
        final found = _searching && state.editingCategoryId == null
            ? secGlassSearchMenu(state.categories, _search.text.trim())
            : null;
        final shown = categoriesInDisplayOrder(
          state.categories,
          collapsed: _collapsed,
        );
        final selected = _selected(state, shown);
        final section = selected == null ? null : _sectionKey(selected.id);
        // Под поиском переставлять нечего: на экране только найденное.
        final reorder = _reorderMode && canManageMenu && found == null;

        final Widget body;
        if (state.isLoading && state.categories.isEmpty) {
          body = const Center(child: CircularProgressIndicator());
        } else if (state.categories.isEmpty) {
          body = Center(
            child: Text(
              l10n.noCategoriesYet,
              style: AppStyle.body.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink3,
              ),
            ),
          );
        } else {
          // Макет GlassMenu: слева дерево папок и категорий, справа —
          // карточка выбранной категории с её блюдами.
          body = Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                // 312 px по макету; на экране уже 1200 — 232, чтобы строке
                // блюда хватило места.
                width: g.narrow ? 232 : 312,
                child: GlassCard(
                  padding: const EdgeInsets.all(AppSpace.g4),
                  child: _tree(
                    state,
                    found?.shown ?? shown,
                    found == null ? selected : null,
                    reorder,
                  ),
                ),
              ),
              SizedBox(width: g.screenPad),
              Expanded(
                child: GlassCard(
                  padding: EdgeInsets.zero,
                  clip: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_searchOpen)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                          child: DsSearchField(
                            key: const ValueKey('menu_search'),
                            controller: _search,
                            hintText: l10n.secGlassMenuSearchHint,
                            onChanged: (_) => setState(() {}),
                            width: double.infinity,
                          ),
                        ),
                      Expanded(
                        // Карточка категории под результатами остаётся
                        // собранной: плитки справа («Новое блюдо»,
                        // «Изменить») зовут её действия по ключу.
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (selected != null)
                              Offstage(
                                offstage: found != null,
                                child: CategorySection(
                                  key: section,
                                  category: selected,
                                  index: shown.indexOf(selected),
                                  isChild: selected.parentCategoryId != null,
                                  holdsCategories: categoriesHeldBy(
                                    state.categories,
                                    selected,
                                  ),
                                  isExpanded: true,
                                  onToggleExpanded: () {},
                                  editingCategoryId: state.editingCategoryId,
                                  reorderMode: reorder,
                                  scrollRows: true,
                                  onAddExisting: canManageMenu
                                      ? () => setState(
                                          () => _addExistingCategory = selected,
                                        )
                                      : null,
                                ),
                              ),
                            if (found != null) _results(found.shown),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }

        return Stack(
          children: [
            GlassSectionScaffold(
              tabs: MenuControlSectionSwitcher(
                selected: MenuControlSection.categories,
                onSelected: widget.onSectionSelected,
                visibleSections: widget.visibleSections,
              ),
              actions: [
                if (canManageMenu) ...[
                  // Единственное красное на экране.
                  GlassSectionAction(
                    label: l10n.secGlassMenuNewDish,
                    icon: Icons.add,
                    tone: GlassTileTone.primary,
                    onPressed: selected == null
                        ? null
                        : () => section!.currentState?.showAddDishDialog(),
                  ),
                  GlassSectionAction(
                    label: l10n.secGlassMenuCategory,
                    icon: Icons.folder_outlined,
                    tooltip: l10n.addCategory,
                    onPressed: () {
                      context.read<MenuControlBloc>().add(
                        const MenuControlAddCategory(),
                      );
                    },
                  ),
                  GlassSectionAction(
                    key: const ValueKey('menu_find'),
                    label: l10n.secGlassMenuFind,
                    icon: Icons.search,
                    tone: _searchOpen
                        ? GlassTileTone.selected
                        : GlassTileTone.glass,
                    onPressed: () => setState(() {
                      if (_searchOpen) {
                        _closeSearch();
                      } else {
                        _searchOpen = true;
                      }
                    }),
                  ),
                  GlassSectionAction(
                    label: _reorderMode
                        ? l10n.secGlassMenuOrderDone
                        : l10n.secGlassMenuOrder,
                    icon: Icons.swap_vert,
                    tone: _reorderMode
                        ? GlassTileTone.selected
                        : GlassTileTone.glass,
                    onPressed: () =>
                        setState(() => _reorderMode = !_reorderMode),
                  ),
                  GlassSectionAction(
                    label: l10n.edit,
                    icon: Icons.edit_outlined,
                    onPressed: selected == null
                        ? null
                        : () => section!.currentState?.startEditing(),
                  ),
                  // Остальные действия категории, которым на макете нет
                  // своей плитки: добавить существующее блюдо, переложить
                  // в папку, удалить.
                  MenuAnchor(
                    menuChildren: [
                      MenuItemButton(
                        onPressed: selected == null
                            ? null
                            : () => setState(
                                () => _addExistingCategory = selected,
                              ),
                        child: Text(l10n.addExistingDish),
                      ),
                      if (selected != null && selected.id != kNewCategoryId)
                        MenuItemButton(
                          onPressed: () => _sectionKey(
                            selected.id,
                          ).currentState?.pickFolder(),
                          child: Text(
                            categoryFolderLabel(
                              l10n,
                              LanguageProvider.instance.lang,
                              state.categories,
                              selected,
                            ),
                          ),
                        ),
                      MenuItemButton(
                        onPressed: selected == null
                            ? null
                            : () => section!.currentState?.confirmDelete(),
                        child: Text(
                          l10n.delete,
                          style: const TextStyle(color: AppColors.tintInk),
                        ),
                      ),
                    ],
                    builder: (context, menu, _) => GlassSectionAction(
                      label: l10n.glassMore,
                      icon: Icons.more_horiz,
                      onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                    ),
                  ),
                ],
              ],
              child: body,
            ),
            if (_addExistingCategory != null)
              Positioned.fill(
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            setState(() => _addExistingCategory = null),
                        child: Container(color: AppColors.black.withAlpha(50)),
                      ),
                    ),
                    AddExistingDishesDrawer(
                      category: _addExistingCategory!,
                      onClose: () =>
                          setState(() => _addExistingCategory = null),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  /// Результаты поиска в правой карточке: найденные блюда одним списком, у
  /// каждой строки — её категория. Строка та же, что в категории, с теми же
  /// действиями; порядок под поиском не меняют.
  Widget _results(List<Category> found) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final rows = <Widget>[
      for (final c in found)
        for (final p in c.products)
          DishRow(
            key: ValueKey('found_${c.id}_${p.id}'),
            product: p,
            categoryId: c.id,
            index: -1,
            categoryLabel: c.getNameForLang(lang),
          ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSectionHeader(
          title: l10n.secGlassMenuFound(rows.length),
          subtitle: _search.text.trim(),
        ),
        Expanded(
          child: rows.isEmpty
              ? Center(
                  child: Text(
                    l10n.secGlassNothingFound,
                    style: AppStyle.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink3,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: rows,
                ),
        ),
      ],
    );
  }

  /// Дерево слева: папки со стрелкой и числом категорий внутри, категории с
  /// числом блюд; выбранная — чёрная. В режиме «Порядок» строки тянут за
  /// ручку — тем же правилом, каким раньше тянули карточки категорий.
  Widget _tree(
    MenuControlState state,
    List<Category> shown,
    Category? selected,
    bool reorder,
  ) {
    final l10n = l10nOf(context);
    Widget row(int i) {
      final c = shown[i];
      final holds = categoriesHeldBy(state.categories, c);
      final folder = holds > 0;
      return Padding(
        key: ValueKey('tree_${c.id}'),
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(
          children: [
            Expanded(
              child: GlassMasterRow(
                label: c.getNameForLang(LanguageProvider.instance.lang),
                selected: c.id == selected?.id,
                indent: c.parentCategoryId != null ? 20 : 0,
                count: '${folder ? holds : c.products.length}',
                leading: folder
                    ? InkResponse(
                        radius: 22,
                        onTap: () => _toggle(c.id),
                        child: Tooltip(
                          message: _collapsed.contains(c.id)
                              ? l10n.expandMenu
                              : l10n.collapseMenu,
                          child: GlassGlyph(
                            _collapsed.contains(c.id)
                                ? GlassIcons.chevR
                                : GlassIcons.chevD,
                            size: 18,
                          ),
                        ),
                      )
                    : null,
                // Под поиском касание — «перейти в категорию»: поиск
                // закрывается, категория открывается целиком.
                onTap: () => setState(() {
                  _selectedId = c.id;
                  if (_searching) _closeSearch();
                }),
              ),
            ),
            // «Порядок»: стрелки и ручка. Стрелка двигает среди соседей
            // того же уровня и папку не меняет (`categoryArrowTargets`);
            // в папку и из папки — ручкой или пунктом «в папку».
            if (reorder)
              for (final up in const [true, false])
                _OrderArrow(
                  key: ValueKey('tree_${up ? 'up' : 'down'}_${c.id}'),
                  up: up,
                  tooltip: up ? l10n.secGlassMoveUp : l10n.secGlassMoveDown,
                  onPressed: switch (categoryArrowTargets(
                    state.categories,
                    c.id,
                    up: up,
                  )) {
                    null => null,
                    final move => () => context.read<MenuControlBloc>().add(
                      MenuControlReorderCategories(
                        oldIndex: move.from,
                        newIndex: move.to,
                      ),
                    ),
                  },
                ),
            if (reorder)
              ReorderableDragStartListener(
                index: i,
                child: const SizedBox(
                  width: AppLayout.touchMin,
                  height: AppLayout.touchMin,
                  child: Center(
                    child: GlassGlyph(
                      // Ручка порядка: у макета своего значка «тянуть» нет.
                      GlassIcons.swap,
                      size: 20,
                      color: AppColors.ink3,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (reorder) {
      return ReorderableListView(
        padding: EdgeInsets.zero,
        buildDefaultDragHandles: false,
        onReorder: (oldIndex, newIndex) =>
            _reorder(state.categories, oldIndex, newIndex),
        children: [for (var i = 0; i < shown.length; i++) row(i)],
      );
    }
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: shown.length,
      itemBuilder: (_, i) => row(i),
    );
  }
}

/// Стрелка порядка в строке дерева: 36 px по ширине, зона нажатия — во всю
/// высоту строки.
class _OrderArrow extends StatelessWidget {
  const _OrderArrow({
    super.key,
    required this.up,
    required this.tooltip,
    required this.onPressed,
  });

  final bool up;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: InkResponse(
      onTap: onPressed,
      radius: 24,
      child: SizedBox(
        width: 36,
        height: AppLayout.touchMin,
        child: Center(
          child: GlassGlyph(
            up ? GlassIcons.up : GlassIcons.down,
            size: 20,
            color: onPressed == null ? AppColors.hair : AppColors.ink2,
          ),
        ),
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/models.dart';
import '../../../providers/auth_provider.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../widgets/buttons.dart';
import '../shared/menu_control_section.dart';
import '../shared/menu_control_section_switcher.dart';
import 'add_existing_dishes_drawer.dart';
import 'category_section.dart';
import 'category_tree.dart';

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

  /// Категории, которые свернули руками.
  ///
  /// Хранится здесь, а не в самом разделе: список строит разделы по мере
  /// показа и уничтожает ушедшие с экрана, вместе с их состоянием. Пока
  /// память жила там, свёрнутые категории раскрывались сами, стоило
  /// прокрутить вниз и вернуться.
  ///
  /// Свёрнутые, а не раскрытые: по умолчанию категория раскрыта, и пустое
  /// множество — это ровно то, что видит человек, открывший экран впервые.
  final _collapsed = <int>{};

  void _toggle(int categoryId) => setState(() {
    if (!_collapsed.remove(categoryId)) _collapsed.add(categoryId);
  });

  void _reorder(List<Category> all, int oldIndex, int newIndex) {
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

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final canManageMenu = user?.canManageMenu ?? false;

    return BlocConsumer<MenuControlBloc, MenuControlState>(
      listenWhen: (previous, current) =>
          (previous.successMessage != current.successMessage &&
              current.successMessage != null) ||
          (previous.isUpdating && !current.isUpdating && current.error == null),
      listener: (context, state) {
        context.read<MenuBloc>().add(MenuLoadCategories());
      },
      builder: (context, state) {
        return Stack(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            MenuControlSectionSwitcher(
                              selected: MenuControlSection.categories,
                              onSelected: widget.onSectionSelected,
                              visibleSections: widget.visibleSections,
                            ),
                            if (canManageMenu)
                              AppButton.primary(
                                onPressed: () {
                                  context.read<MenuControlBloc>().add(
                                    const MenuControlAddCategory(),
                                  );
                                },
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                boxShadow: [],
                                text: l10nOf(context).addCategory,
                                style: AppStyle.b1Semibold,
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: state.isLoading && state.categories.isEmpty
                            ? const Center(child: CircularProgressIndicator())
                            : state.categories.isEmpty
                            ? Center(
                                child: Text(
                                  l10nOf(context).noCategoriesYet,
                                  style: AppStyle.h3Regular.copyWith(
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              )
                            : canManageMenu
                            ? Builder(
                                builder: (context) {
                                  final shown = categoriesInDisplayOrder(
                                    state.categories,
                                    collapsed: _collapsed,
                                  );
                                  return ReorderableListView(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                    ),
                                    buildDefaultDragHandles: false,
                                    onReorder: (oldIndex, newIndex) => _reorder(
                                      state.categories,
                                      oldIndex,
                                      newIndex,
                                    ),
                                    children: [
                                      for (int i = 0; i < shown.length; i++)
                                        CategorySection(
                                          key: ValueKey(shown[i].id),
                                          category: shown[i],
                                          index: i,
                                          isChild:
                                              shown[i].parentCategoryId != null,
                                          holdsCategories: categoriesHeldBy(
                                            state.categories,
                                            shown[i],
                                          ),
                                          isExpanded: !_collapsed.contains(
                                            shown[i].id,
                                          ),
                                          onToggleExpanded: () =>
                                              _toggle(shown[i].id),
                                          editingCategoryId:
                                              state.editingCategoryId,
                                          onAddExisting: () {
                                            setState(() {
                                              _addExistingCategory = shown[i];
                                            });
                                          },
                                        ),
                                    ],
                                  );
                                },
                              )
                            : Builder(
                                builder: (context) {
                                  final shown = categoriesInDisplayOrder(
                                    state.categories,
                                    collapsed: _collapsed,
                                  );
                                  return ListView.builder(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                    ),
                                    itemCount: shown.length,
                                    itemBuilder: (context, i) =>
                                        CategorySection(
                                          key: ValueKey(shown[i].id),
                                          category: shown[i],
                                          index: i,
                                          isChild:
                                              shown[i].parentCategoryId != null,
                                          holdsCategories: categoriesHeldBy(
                                            state.categories,
                                            shown[i],
                                          ),
                                          isExpanded: !_collapsed.contains(
                                            shown[i].id,
                                          ),
                                          onToggleExpanded: () =>
                                              _toggle(shown[i].id),
                                          editingCategoryId:
                                              state.editingCategoryId,
                                        ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ],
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
}

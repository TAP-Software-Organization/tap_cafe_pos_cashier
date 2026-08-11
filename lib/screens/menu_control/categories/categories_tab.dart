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
                              BistroButton.primary(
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
                            ? ReorderableListView(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                buildDefaultDragHandles: false,
                                onReorder: (oldIndex, newIndex) {
                                  if (oldIndex < newIndex) newIndex -= 1;
                                  context.read<MenuControlBloc>().add(
                                    MenuControlReorderCategories(
                                      oldIndex: oldIndex,
                                      newIndex: newIndex,
                                    ),
                                  );
                                },
                                children: [
                                  for (
                                    int i = 0;
                                    i < state.categories.length;
                                    i++
                                  )
                                    CategorySection(
                                      key: ValueKey(state.categories[i].id),
                                      category: state.categories[i],
                                      index: i,
                                      editingCategoryId:
                                          state.editingCategoryId,
                                      onAddExisting: () {
                                        setState(() {
                                          _addExistingCategory =
                                              state.categories[i];
                                        });
                                      },
                                    ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                itemCount: state.categories.length,
                                itemBuilder: (context, i) => CategorySection(
                                  key: ValueKey(state.categories[i].id),
                                  category: state.categories[i],
                                  index: i,
                                  editingCategoryId: state.editingCategoryId,
                                ),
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

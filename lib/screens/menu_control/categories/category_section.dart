import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/models.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/language_provider.dart';
import '../../../utils/colors.dart';
import '../../../utils/menu_id_registry.dart';
import '../../../utils/style.dart';
import '../../../widgets/buttons.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/ds/ds.dart';
import '../dish_edit_screen.dart';
import 'category_delete.dart';
import 'dish_row.dart';
import 'folder_picker_drawer.dart';
import '../../../utils/tokens.dart';

class CategorySection extends StatefulWidget {
  final Category category;
  final int index;
  final int? editingCategoryId;
  final VoidCallback? onAddExisting;

  /// Лежит ли категория внутри папки. Такие рисуются с отступом, чтобы
  /// вложенность была видна глазом, а не только в подсказке у иконки.
  final bool isChild;

  /// Сколько категорий лежит внутри этой. Больше нуля — значит это папка:
  /// отдельного признака нет, папка узнаётся по тем, кто на неё указывает.
  final int holdsCategories;

  /// Раскрыта ли категория — и кто про это помнит.
  ///
  /// Помнил сам раздел, полем своего состояния. Список строит разделы по
  /// мере показа и уничтожает ушедшие вверх: свернёшь несколько категорий,
  /// прокрутишь вниз и вернёшься — а они снова раскрыты, потому что
  /// состояние уехало вместе с виджетом, и новый создался со значением по
  /// умолчанию. Теперь помнит список, который живёт всю дорогу.
  final bool isExpanded;
  final VoidCallback onToggleExpanded;

  /// Под поиском переставлять нечего: на экране только найденное.
  final bool canReorder;

  const CategorySection({
    super.key,
    required this.category,
    required this.index,
    required this.isExpanded,
    required this.onToggleExpanded,
    this.canReorder = true,
    this.isChild = false,
    this.holdsCategories = 0,
    this.editingCategoryId,
    this.onAddExisting,
  });

  @override
  State<CategorySection> createState() => CategorySectionState();
}

class CategorySectionState extends State<CategorySection> {
  bool get _isExpanded => widget.isExpanded;
  TextEditingController? _nameTmController;
  TextEditingController? _nameRuController;
  TextEditingController? _nameEnController;

  bool get _isEditing =>
      widget.editingCategoryId != null &&
      widget.category.id == widget.editingCategoryId;

  void _initControllers() {
    _nameTmController = TextEditingController(
      text: widget.category.nameTm ?? '',
    );
    _nameRuController = TextEditingController(
      text: widget.category.nameRu ?? '',
    );
    _nameEnController = TextEditingController(
      text: widget.category.nameEn ?? '',
    );
    if (widget.category.nameTm == null &&
        widget.category.nameRu == null &&
        widget.category.nameEn == null &&
        widget.category.name.isNotEmpty) {
      _nameEnController!.text = widget.category.name;
    }
  }

  void _disposeControllers() {
    _nameTmController?.dispose();
    _nameRuController?.dispose();
    _nameEnController?.dispose();
    _nameTmController = null;
    _nameRuController = null;
    _nameEnController = null;
  }

  @override
  void initState() {
    super.initState();
    if (_isEditing) _initControllers();
  }

  @override
  void didUpdateWidget(covariant CategorySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasEditing =
        oldWidget.editingCategoryId != null &&
        oldWidget.category.id == oldWidget.editingCategoryId;
    if (_isEditing && _nameTmController == null) {
      _initControllers();
    } else if (!_isEditing && _nameTmController != null) {
      _disposeControllers();
    } else if (_isEditing && _nameTmController != null && !wasEditing) {
      _disposeControllers();
      _initControllers();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  Widget _buildNameField(TextEditingController? controller, String label) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 10),
        child: SizedBox(
          height: 42,
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: '${l10nOf(context).categoryName} ($label)',
              hintStyle: AppStyle.b2Medium.copyWith(
                color: AppColors.textDisabled,
              ),
              fillColor: AppColors.white,
              filled: true,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.borderSubtle),
              ),
            ),
            style: AppStyle.b2Medium,
          ),
        ),
      ),
    );
  }

  /// The button's own label says where this category stands, so the shelf
  /// can be read without opening anything: the folder's name when it is in
  /// one, «Папка · N» when it is one, and the invitation otherwise.
  String _folderLabel(BuildContext context) {
    final l10n = l10nOf(context);
    final all = context.read<MenuControlBloc>().state.categories;
    final holds = all
        .where((c) => c.parentCategoryId == widget.category.id)
        .length;
    if (holds > 0) return l10n.folderHolds(holds);
    final parentId = widget.category.parentCategoryId;
    if (parentId == null) return l10n.folderPutInto;
    final parent = all.where((c) => c.id == parentId);
    return parent.isEmpty
        ? l10n.folderPutInto
        : parent.first.getNameForLang(LanguageProvider.instance.lang);
  }

  Future<void> _pickFolder() async {
    final bloc = context.read<MenuControlBloc>();
    await showDsDrawer<void>(
      context: context,
      builder: (sheetContext) => FolderPickerDrawer(
        category: widget.category,
        all: bloc.state.categories,
        onPick: (parentId) {
          Navigator.of(sheetContext).pop();
          bloc.add(
            MenuControlSetCategoryParent(
              categoryId: widget.category.id,
              parentCategoryId: parentId,
            ),
          );
        },
      ),
    );
  }

  /// Удалить — не скрыть: вопрос называет, что уйдёт вместе с категорией.
  /// Считается по всему меню, а не по разделу: под поиском в разделе только
  /// найденные блюда.
  void _confirmDelete() {
    final bloc = context.read<MenuControlBloc>();
    final l10n = l10nOfRead(context);
    final ids = MenuIdRegistry.instance.categoryIds;
    final goes = whatGoesWith(
      widget.category,
      bloc.state.categories,
      combos: bloc.state.combos.map(
        (c) => [for (final uuid in c.categoryIds) ids.idFor(uuid)],
      ),
    );
    showConfirmDialog(
      context: context,
      title: goes.categories > 0 ? l10n.deleteFolder : l10n.deleteCategory,
      message: deleteCategoryQuestion(
        l10n,
        widget.category.getNameForLang(LanguageProvider.instance.lang),
        goes,
      ),
      cancelLabel: l10n.cancel,
      confirmLabel: goes.isEmpty ? l10n.delete : l10n.deleteWithContents,
      confirmIsDestructive: true,
      onConfirm: () => bloc.add(
        MenuControlDeleteCategory(
          widget.category.id,
          withContents: !goes.isEmpty,
        ),
      ),
    );
  }

  Widget _buildEditableHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                _buildNameField(_nameTmController, 'TM'),
                Container(width: 1, height: 24, color: AppColors.borderDefault),
                SizedBox(width: 10),
                _buildNameField(_nameRuController, 'RU'),
                Container(width: 1, height: 24, color: AppColors.borderDefault),
                SizedBox(width: 10),
                _buildNameField(_nameEnController, 'EN'),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AppButton.primary(
            height: 40,
            onPressed: () {
              final nameTm = _nameTmController?.text.trim() ?? '';
              final nameRu = _nameRuController?.text.trim() ?? '';
              final nameEn = _nameEnController?.text.trim() ?? '';
              if (nameTm.isEmpty && nameRu.isEmpty && nameEn.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10nOfRead(context).enterCategoryName),
                  ),
                );
                return;
              }
              context.read<MenuControlBloc>().add(
                MenuControlUpdateCategoryName(
                  categoryId: widget.category.id,
                  nameTm: nameTm,
                  nameRu: nameRu,
                  nameEn: nameEn,
                ),
              );
            },
            padding: EdgeInsets.symmetric(horizontal: 38, vertical: 8),
            text: l10nOf(context).save,
            style: AppStyle.b1Semibold,
            boxShadow: [],
          ),
          const SizedBox(width: 16),
          AppButton.secondary(
            onPressed: () {
              context.read<MenuControlBloc>().add(
                MenuControlCancelEditCategory(widget.category.id),
              );
            },
            height: 40,
            color: AppColors.backgroundDefault,
            text: l10nOf(context).cancel,
            style: AppStyle.b1Semibold,
            boxShadow: [],
            padding: const EdgeInsets.symmetric(horizontal: 23, vertical: 8),
          ),
        ],
      ),
    );
  }

  Widget _buildNormalHeader(BuildContext context, int itemCount) {
    final user = context.watch<AuthProvider>().user;
    final canManageMenu = user?.canManageMenu ?? false;
    final canSetActive = user?.canSetActive ?? false;

    return GestureDetector(
      onTap: widget.onToggleExpanded,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (canManageMenu && widget.canReorder)
              ReorderableDragStartListener(
                index: widget.index,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  child: Icon(Icons.drag_handle, color: AppColors.textTertiary),
                ),
              )
            else
              const SizedBox(width: 8),
            if (canManageMenu) const SizedBox(width: 14),
            // Название со счётчиком занимает всё, что остаётся, — и тем
            // прижимает действия к правому краю.
            //
            // Раньше название было Flexible, а перед действиями стоял
            // Spacer. Два гибких ребёнка в одной строке делят свободное
            // место пополам, и половину названия, которую оно не заняло,
            // Spacer обратно не получал: действия вставали не у края, а
            // каждый ряд по-своему — чем длиннее название, тем правее.
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      widget.category.getNameForLang(
                        LanguageProvider.instance.lang,
                      ),
                      style: AppStyle.b1Semibold,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    height: 18,
                    width: 1,
                    color: AppColors.borderDefault,
                  ),
                  const SizedBox(width: 12),
                  // У папки счёт идёт категориям, а не блюдам: блюд она
                  // не держит, и «0 шт.» рядом с папкой на три раздела —
                  // не сведение, а шум.
                  Text(
                    widget.holdsCategories > 0
                        ? l10nOf(context).folderHolds(widget.holdsCategories)
                        : l10nOf(context).items(itemCount),
                    style: AppStyle.b2Medium,
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 12),
                  Container(
                    height: 18,
                    width: 1,
                    color: AppColors.borderDefault,
                  ),
                ],
              ),
            ),
            // Четыре действия иконками, одно подписью.
            //
            // Подписями были все пять. По-английски они помещались в строку,
            // по-русски шапка вылезала за край и срезала «Удалить» — кнопку,
            // до которой иначе не добраться. Переносить их на вторую строку
            // значило растить шапку втрое там, где категорий два десятка.
            //
            // Подпись остаётся у того, ради чего в этот экран заходят, —
            // «Добавить продукт». Остальное узнаётся по значку, а что
            // именно делает каждый, говорит подсказка при наведении.
            if (canManageMenu) ...[
              AppButton.primary(
                onPressed: _showAddDishDialog,
                text: l10nOf(context).addDish,
                style: AppStyle.b3Semibold,
                boxShadow: [],
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
              ),
              const SizedBox(width: 4),
              if (widget.onAddExisting != null)
                DsIconButton(
                  icon: Icons.playlist_add,
                  tooltip: l10nOf(context).addExistingDish,
                  onPressed: widget.onAddExisting!,
                ),
              if (widget.category.id != kNewCategoryId)
                DsIconButton(
                  icon: Icons.drive_file_move_outline,
                  tooltip: _folderLabel(context),
                  onPressed: _pickFolder,
                ),
              DsIconButton(
                icon: Icons.edit_outlined,
                tooltip: l10nOf(context).edit,
                onPressed: () {
                  context.read<MenuControlBloc>().add(
                    MenuControlStartEditingCategory(widget.category.id),
                  );
                },
              ),
              DsIconButton(
                icon: Icons.delete_outline,
                tooltip: l10nOf(context).delete,
                color: AppColors.textError,
                onPressed: () {
                  if (widget.category.id == kNewCategoryId) {
                    context.read<MenuControlBloc>().add(
                      MenuControlDeleteCategory(widget.category.id),
                    );
                    return;
                  }
                  _confirmDelete();
                },
              ),
              const SizedBox(width: 4),
            ],
            if (canSetActive)
              DsSwitch(
                value: widget.category.isAvailable,
                onChanged: widget.category.id == kNewCategoryId
                    ? null
                    : (value) {
                        context.read<MenuControlBloc>().add(
                          MenuControlToggleCategoryAvailability(
                            categoryId: widget.category.id,
                            isAvailable: value,
                          ),
                        );
                      },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final itemCount = widget.category.products.length;
    final canManageMenu =
        context.watch<AuthProvider>().user?.canManageMenu ?? false;

    return Container(
      // Вложенная — со сдвигом вправо: это единственное, по чему на списке
      // видно, что категория лежит в папке.
      margin: EdgeInsets.only(bottom: 16, left: widget.isChild ? 32 : 0),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(AppRadius.r14),
        border: Border.all(color: AppColors.borderDefault, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.r14),
        child: Column(
          children: [
            _isEditing
                ? _buildEditableHeader()
                : _buildNormalHeader(context, itemCount),
            if (_isExpanded && !_isEditing)
              Column(
                children: [
                  if (canManageMenu)
                    ReorderableListView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      buildDefaultDragHandles: false,
                      onReorder: (oldIndex, newIndex) {
                        if (!widget.canReorder) return;
                        if (oldIndex < newIndex) {
                          newIndex -= 1;
                        }
                        context.read<MenuControlBloc>().add(
                          MenuControlReorderProducts(
                            categoryId: widget.category.id,
                            oldIndex: oldIndex,
                            newIndex: newIndex,
                          ),
                        );
                      },
                      children: [
                        ...widget.category.products.asMap().entries.map((
                          entry,
                        ) {
                          final index = entry.key;
                          final product = entry.value;
                          return DishRow(
                            key: ValueKey('product_${product.id}'),
                            product: product,
                            categoryId: widget.category.id,
                            index: widget.canReorder ? index : -1,
                          );
                        }),
                      ],
                    )
                  else
                    Column(
                      children: [
                        for (final entry
                            in widget.category.products.asMap().entries)
                          DishRow(
                            key: ValueKey('product_${entry.value.id}'),
                            product: entry.value,
                            categoryId: widget.category.id,
                            index: entry.key,
                          ),
                      ],
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// Открывает отдельный экран, а не форму внутри списка: раньше поля
  /// разворачивались прямо в строке категории, и в меню на тридцать категорий
  /// одна стена чипов занимала весь экран. Экран ещё и работает у свёрнутой
  /// категории — разворачивать её для этого больше не нужно.
  void _showAddDishDialog() {
    openDishEditor(context, categoryId: widget.category.id);
  }
}

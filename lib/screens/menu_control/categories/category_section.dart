import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/models.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/language_provider.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../widgets/buttons.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/ds/ds.dart';
import 'dish_row.dart';
import '../../../utils/tokens.dart';

class CategorySection extends StatefulWidget {
  final Category category;
  final int index;
  final int? editingCategoryId;
  final VoidCallback? onAddExisting;

  const CategorySection({
    super.key,
    required this.category,
    required this.index,
    this.editingCategoryId,
    this.onAddExisting,
  });

  @override
  State<CategorySection> createState() => CategorySectionState();
}

class CategorySectionState extends State<CategorySection> {
  bool _isExpanded = true;
  TextEditingController? _nameTmController;
  TextEditingController? _nameRuController;
  TextEditingController? _nameEnController;
  bool _isAddingDish = false;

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
          BistroButton.primary(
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
          BistroButton.secondary(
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
      onTap: () {
        setState(() {
          _isExpanded = !_isExpanded;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (canManageMenu)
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
            Text(
              widget.category.getNameForLang(LanguageProvider.instance.lang),
              style: AppStyle.b1Semibold,
            ),
            const SizedBox(width: 12),
            Container(height: 18, width: 1, color: AppColors.borderDefault),
            const SizedBox(width: 12),
            Text(l10nOf(context).items(itemCount), style: AppStyle.b2Medium),
            SizedBox(width: 4),
            Icon(
              _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 12),
            Container(height: 18, width: 1, color: AppColors.borderDefault),
            Spacer(),
            if (canManageMenu) ...[
              BistroButton.primary(
                onPressed: _showAddDishDialog,
                text: l10nOf(context).addDish,
                style: AppStyle.b3Semibold,
                boxShadow: [],
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
              ),
              const SizedBox(width: 8),
              if (widget.onAddExisting != null) ...[
                BistroButton.secondary(
                  onPressed: widget.onAddExisting!,
                  text: 'Add existing',
                  style: AppStyle.b3Semibold,
                  color: AppColors.backgroundDefault,
                  boxShadow: [],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              BistroButton.secondary(
                onPressed: () {
                  context.read<MenuControlBloc>().add(
                    MenuControlStartEditingCategory(widget.category.id),
                  );
                },
                text: l10nOf(context).edit,
                style: AppStyle.b3Semibold,
                color: AppColors.backgroundDefault,
                boxShadow: [],
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
              ),
              const SizedBox(width: 8),
              BistroButton(
                onPressed: () {
                  if (widget.category.id == kNewCategoryId) {
                    context.read<MenuControlBloc>().add(
                      MenuControlDeleteCategory(widget.category.id),
                    );
                    return;
                  }
                  showConfirmDialog(
                    context: context,
                    title: l10nOfRead(context).deleteCategory,
                    message: l10nOfRead(context).deleteCategoryConfirm(
                      widget.category.getNameForLang(
                        LanguageProvider.instance.lang,
                      ),
                    ),
                    cancelLabel: l10nOfRead(context).cancel,
                    confirmLabel: l10nOfRead(context).delete,
                    confirmIsDestructive: true,
                    onConfirm: () {
                      context.read<MenuControlBloc>().add(
                        MenuControlDeleteCategory(widget.category.id),
                      );
                    },
                  );
                },
                text: l10nOf(context).delete,
                style: AppStyle.b3Semibold.copyWith(color: AppColors.textError),
                color: AppColors.backgroundErrorSoft,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              ),
              const SizedBox(width: 8),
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
      margin: const EdgeInsets.only(bottom: 16),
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
                  // Прямо под шапкой, в которой нажали кнопку. Раньше форма
                  // рисовалась после всего списка: в категории на три блюда
                  // это незаметно, а в настоящем меню админ жал «Добавить
                  // блюдо» и оставался смотреть на тот же экран — поля ждали
                  // его экраном ниже.
                  if (_isAddingDish && canManageMenu)
                    DishRow(
                      key: const ValueKey('new_product'),
                      isCreating: true,
                      categoryId: widget.category.id,
                      index: -1,
                      onCancelCreate: () {
                        setState(() {
                          _isAddingDish = false;
                        });
                      },
                    ),
                  if (canManageMenu)
                    ReorderableListView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      buildDefaultDragHandles: false,
                      onReorder: (oldIndex, newIndex) {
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
                            index: index,
                            onCancelCreate: () {
                              setState(() {
                                _isAddingDish = false;
                              });
                            },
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

  void _showAddDishDialog() {
    setState(() {
      _isAddingDish = true;
      // Кнопка живёт в шапке и видна даже у свёрнутой категории, а форма —
      // внутри раскрытой. Без этого нажатие на свёрнутой категории не делало
      // ровно ничего.
      _isExpanded = true;
    });
  }
}

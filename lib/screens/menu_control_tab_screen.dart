import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:image_picker/image_picker.dart';
import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../providers/language_provider.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../widgets/buttons.dart';
import '../widgets/confirm_dialog.dart';

class MenuControlTabScreen extends StatefulWidget {
  const MenuControlTabScreen({super.key});

  @override
  State<MenuControlTabScreen> createState() => _MenuControlTabScreenState();
}

class _MenuControlTabScreenState extends State<MenuControlTabScreen> {
  bool _showingCategories = true;

  @override
  Widget build(BuildContext context) {
    return _showingCategories
        ? _CategoriesTab(
            onSwitchToModificators: () {
              setState(() {
                _showingCategories = false;
              });
            },
          )
        : _ModificatorsTab(
            onSwitchToCategories: () {
              setState(() {
                _showingCategories = true;
              });
            },
          );
  }
}

class _CategoriesTab extends StatelessWidget {
  final VoidCallback onSwitchToModificators;

  const _CategoriesTab({required this.onSwitchToModificators});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MenuControlBloc, MenuControlState>(
      listener: (context, state) {
        if (state.successMessage != null) {
          context.read<MenuBloc>().add(MenuLoadCategories());
        }
      },
      builder: (context, state) {
        return Row(
          children: [
            // Main content area
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with switcher and Add Category button
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Categories/Modificators Switcher
                        Container(
                          height: 40,

                          padding: EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(40),
                          ),
                          child: Row(
                            children: [
                              // Categories button (active)
                              Container(
                                width: 124,

                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.backgroundDefault,
                                  borderRadius: BorderRadius.circular(40),
                                ),
                                child: Text(
                                  l10nOf(context).categories,
                                  style: AppStyle.b1Semibold,
                                ),
                              ),
                              // Modificators button (inactive)
                              InkWell(
                                onTap: onSwitchToModificators,
                                borderRadius: BorderRadius.circular(40),
                                child: Container(
                                  width: 124,
                                  alignment: Alignment.center,
                                  child: Text(
                                    l10nOf(context).extras,
                                    style: AppStyle.b1Semibold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        BistroButton.primary(
                          onPressed: () {
                            context.read<MenuControlBloc>().add(
                              const MenuControlAddCategory(),
                            );
                          },
                          padding: EdgeInsets.symmetric(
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
                  // Categories list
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
                        : ReorderableListView(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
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
                              for (int i = 0; i < state.categories.length; i++)
                                _CategorySection(
                                  key: ValueKey(state.categories[i].id),
                                  category: state.categories[i],
                                  index: i,
                                  editingCategoryId: state.editingCategoryId,
                                ),
                            ],
                          ),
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

class _CategorySection extends StatefulWidget {
  final Category category;
  final int index;
  final int? editingCategoryId;

  const _CategorySection({
    super.key,
    required this.category,
    required this.index,
    this.editingCategoryId,
  });

  @override
  State<_CategorySection> createState() => _CategorySectionState();
}

class _CategorySectionState extends State<_CategorySection> {
  bool _isExpanded = true;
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
  void didUpdateWidget(covariant _CategorySection oldWidget) {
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
            autofocus: controller == _nameTmController,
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
                  SnackBar(content: Text(l10nOf(context).enterCategoryName)),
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
    return GestureDetector(
      onTap: () {
        setState(() {
          _isExpanded = !_isExpanded;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ReorderableDragStartListener(
              index: widget.index,
              child: Container(
                padding: const EdgeInsets.all(8),
                child: Icon(Icons.drag_handle, color: AppColors.textTertiary),
              ),
            ),
            const SizedBox(width: 14),
            Text(
              widget.category.getNameForLang(LanguageProvider.instance.lang),
              style: AppStyle.h3Semibold,
            ),
            const SizedBox(width: 20),
            Container(height: 24, width: 1, color: AppColors.borderDefault),
            const SizedBox(width: 20),
            Text(l10nOf(context).items(itemCount), style: AppStyle.b1Medium),
            SizedBox(width: 4),
            Icon(
              _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 20),
            Container(height: 24, width: 1, color: AppColors.borderDefault),
            Spacer(),
            BistroButton.primary(
              onPressed: _showAddDishDialog,
              text: l10nOf(context).addDish,
              style: AppStyle.b2Semibold,
              boxShadow: [],
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            const SizedBox(width: 10),

            BistroButton.secondary(
              onPressed: () {
                context.read<MenuControlBloc>().add(
                  MenuControlStartEditingCategory(widget.category.id),
                );
              },
              text: l10nOf(context).edit,
              style: AppStyle.b2Semibold,
              color: AppColors.backgroundDefault,
              boxShadow: [],
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
            ),
            const SizedBox(width: 10),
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
              style: AppStyle.b2Semibold.copyWith(color: AppColors.textError),
              color: AppColors.backgroundErrorSoft,
              padding: EdgeInsets.symmetric(horizontal: 21, vertical: 8),
            ),
            const SizedBox(width: 10),
            Switch(
              value: widget.category.isAvailable,
              inactiveTrackColor: AppColors.backgroundDefault,
              inactiveThumbColor: AppColors.backgroundDefault,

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
              activeTrackColor: AppColors.success500,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final itemCount = widget.category.products.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.borderDefault, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Column(
          children: [
            _isEditing
                ? _buildEditableHeader()
                : _buildNormalHeader(context, itemCount),
            // Dishes list
            if (_isExpanded && !_isEditing)
              Column(
                children: [
                  ReorderableListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    onReorder: (oldIndex, newIndex) {
                      if (oldIndex < newIndex) {
                        newIndex -= 1;
                      }

                      // Dispatch event to reorder products
                      context.read<MenuControlBloc>().add(
                        MenuControlReorderProducts(
                          categoryId: widget.category.id,
                          oldIndex: oldIndex,
                          newIndex: newIndex,
                        ),
                      );
                    },
                    children: [
                      ...widget.category.products.asMap().entries.map((entry) {
                        final index = entry.key;
                        final product = entry.value;
                        return _DishRow(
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
                  ),
                  // Add new dish row (when creating) - outside ReorderableListView
                  if (_isAddingDish)
                    _DishRow(
                      key: const ValueKey('new_product'),
                      isCreating: true,
                      categoryId: widget.category.id,
                      index: -1, // Not reorderable
                      onCancelCreate: () {
                        setState(() {
                          _isAddingDish = false;
                        });
                      },
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  bool _isAddingDish = false;

  void _showAddDishDialog() {
    setState(() {
      _isAddingDish = true;
    });
  }
}

/// Drawer overlay for selecting extras (modificators) for a product.
class _AddExtraDrawer extends StatefulWidget {
  final String productName;
  final String productPrice;
  final String? productImageUrl;
  final List<Modificator> initialSelected;
  final List<Modificator> allModificators;
  final void Function(List<Modificator> selected) onSave;
  final VoidCallback onCancel;

  const _AddExtraDrawer({
    required this.productName,
    required this.productPrice,
    this.productImageUrl,
    required this.initialSelected,
    required this.allModificators,
    required this.onSave,
    required this.onCancel,
  });

  @override
  State<_AddExtraDrawer> createState() => _AddExtraDrawerState();
}

class _AddExtraDrawerState extends State<_AddExtraDrawer> {
  late Set<int> _selectedIds;
  late List<Modificator> _allModificators;
  late TextEditingController _newNameTmController;
  late TextEditingController _newNameRuController;
  late TextEditingController _newNameEnController;
  late TextEditingController _newPriceController;
  bool _isCreatingExtra = false;
  bool _showNewExtraForm = false;

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.initialSelected.map((e) => e.id).toSet();
    _allModificators = List<Modificator>.from(widget.allModificators);
    _newNameTmController = TextEditingController();
    _newNameRuController = TextEditingController();
    _newNameEnController = TextEditingController();
    _newPriceController = TextEditingController();
  }

  @override
  void dispose() {
    _newNameTmController.dispose();
    _newNameRuController.dispose();
    _newNameEnController.dispose();
    _newPriceController.dispose();
    super.dispose();
  }

  Future<void> _submitNewExtra() async {
    final nameTm = _newNameTmController.text.trim();
    final nameRu = _newNameRuController.text.trim();
    final nameEn = _newNameEnController.text.trim();
    final price = double.tryParse(_newPriceController.text) ?? 0.0;
    if (nameTm.isEmpty && nameRu.isEmpty && nameEn.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10nOf(context).pleaseEnterName)));
      return;
    }
    setState(() => _isCreatingExtra = true);
    try {
      final created = await ApiService().createModificator({
        'nameTm': nameTm.isEmpty ? null : nameTm,
        'nameRu': nameRu.isEmpty ? null : nameRu,
        'nameEn': nameEn.isEmpty ? null : nameEn,
        'price': price,
      });
      if (!mounted) return;
      setState(() {
        _allModificators.add(created);
        _selectedIds.add(created.id);
        _newNameTmController.clear();
        _newNameRuController.clear();
        _newNameEnController.clear();
        _newPriceController.clear();
        _isCreatingExtra = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10nOf(context).extraAdded)));
    } catch (e) {
      if (mounted) {
        setState(() => _isCreatingExtra = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10nOf(context).errorLabel(e.toString()))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.instance.lang;
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 420,
        height: MediaQuery.of(context).size.height,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(24),
            bottomRight: Radius.circular(24),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(4, 0),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header: title + X
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 40,
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      alignment: Alignment.centerLeft,

                      decoration: BoxDecoration(
                        color: AppColors.backgroundDefault,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Text(
                        l10nOf(context).addingExtra,
                        style: AppStyle.b1Semibold,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  GestureDetector(
                    onTap: widget.onCancel,
                    child: Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        color: AppColors.backgroundDefault,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      alignment: Alignment.center,
                      child: SvgPicture.asset(
                        'assets/icons/X.svg',
                        width: 20,
                        height: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Product info: image, name, price
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Row(
                        children: [
                          Container(
                            width: 51,
                            height: 51,
                            padding: EdgeInsets.symmetric(
                              vertical: 6,
                              horizontal: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.backgroundDefault,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: widget.productImageUrl != null
                                ? CachedNetworkImage(
                                    imageUrl: widget.productImageUrl!,
                                    fit: BoxFit.contain,
                                    placeholder: (_, __) => const SizedBox(),
                                    errorWidget: (_, __, ___) =>
                                        const SizedBox(),
                                  )
                                : const SizedBox(),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.productName,
                                  style: AppStyle.b2Semibold,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${widget.productPrice} man',
                                  style: AppStyle.b1Semibold.copyWith(
                                    color: AppColors.textBrand,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 1,
                      width: double.infinity,
                      color: AppColors.backgroundDefault,
                    ),
                    // Add new extra button; when pressed show form
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      child: _showNewExtraForm
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: _newNameTmController,
                                  decoration: InputDecoration(
                                    hintText: l10nOf(context).turkmenName,
                                    hintStyle: AppStyle.b2Medium.copyWith(
                                      color: AppColors.textDisabled,
                                    ),
                                    fillColor: AppColors.backgroundSecondary,
                                    filled: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                  ),
                                  style: AppStyle.b2Medium,
                                ),
                                const SizedBox(height: 8),

                                TextField(
                                  controller: _newNameRuController,
                                  decoration: InputDecoration(
                                    hintText: l10nOf(context).russianName,
                                    hintStyle: AppStyle.b2Medium.copyWith(
                                      color: AppColors.textDisabled,
                                    ),
                                    fillColor: AppColors.backgroundSecondary,
                                    filled: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                  ),
                                  style: AppStyle.b2Medium,
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _newNameEnController,
                                  decoration: InputDecoration(
                                    hintText: l10nOf(context).englishName,
                                    hintStyle: AppStyle.b2Medium.copyWith(
                                      color: AppColors.textDisabled,
                                    ),
                                    fillColor: AppColors.backgroundSecondary,
                                    filled: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                  ),
                                  style: AppStyle.b2Medium,
                                ),
                                const SizedBox(height: 16),
                                TextField(
                                  controller: _newPriceController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.deny(
                                      RegExp(r'[^0-9.]'),
                                    ),
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'^\d*\.?\d{0,2}$'),
                                    ),
                                  ],
                                  decoration: InputDecoration(
                                    hintText: '0.00',
                                    hintStyle: AppStyle.b2Medium.copyWith(
                                      color: AppColors.textDisabled,
                                    ),
                                    fillColor: AppColors.backgroundSecondary,
                                    filled: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
                                        color: AppColors.borderSubtle,
                                      ),
                                    ),
                                    suffixIcon: Padding(
                                      padding: const EdgeInsets.only(
                                        right: 12,
                                        top: 10,
                                      ),
                                      child: Text(
                                        '.man',
                                        style: AppStyle.b2Medium,
                                      ),
                                    ),
                                  ),
                                  style: AppStyle.b2Medium,
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: BistroButton(
                                        onPressed: _isCreatingExtra
                                            ? () {}
                                            : () {
                                                _newNameTmController.clear();
                                                _newNameRuController.clear();
                                                _newNameEnController.clear();
                                                _newPriceController.clear();
                                                setState(() {
                                                  _showNewExtraForm = false;
                                                });
                                              },
                                        text: l10nOf(context).cancel,
                                        color: AppColors.backgroundDefault,
                                        style: AppStyle.b2Medium,
                                        boxShadow: [],
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: BistroButton.primary(
                                        onPressed: _isCreatingExtra
                                            ? () {}
                                            : _submitNewExtra,
                                        text: l10nOf(context).addExtra,
                                        style: AppStyle.b2Medium,
                                        boxShadow: [],
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            )
                          : GestureDetector(
                              onTap: () =>
                                  setState(() => _showNewExtraForm = true),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SvgPicture.asset(
                                    'assets/icons/PlusCircle.svg',
                                    width: 20,
                                    height: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    l10nOf(context).addNewExtra,
                                    style: AppStyle.b2Medium,
                                  ),
                                ],
                              ),
                            ),
                    ),
                    Container(
                      height: 1,
                      width: double.infinity,
                      color: AppColors.backgroundDefault,
                    ),
                    // List of extras with checkboxes
                    ...List.generate(_allModificators.length, (index) {
                      final mod = _allModificators[index];
                      final isSelected = _selectedIds.contains(mod.id);
                      return InkWell(
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              _selectedIds.remove(mod.id);
                            } else {
                              _selectedIds.add(mod.id);
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 16,
                            horizontal: 20,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: AppColors.borderDefault,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  mod.getNameForLang(lang),
                                  style: AppStyle.b2Medium,
                                ),
                              ),
                              Text(
                                '+${mod.price.toStringAsFixed(2)} man',
                                style: AppStyle.b2Medium.copyWith(
                                  color: AppColors.textTertiary,
                                ),
                              ),
                              const SizedBox(width: 14),
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: Transform.scale(
                                  scale: 1.2,
                                  child: Checkbox(
                                    value: isSelected,
                                    onChanged: (v) {
                                      setState(() {
                                        if (v == true) {
                                          _selectedIds.add(mod.id);
                                        } else {
                                          _selectedIds.remove(mod.id);
                                        }
                                      });
                                    },

                                    activeColor: AppColors.textSuccess,
                                    side: BorderSide(
                                      color: AppColors.borderDefault,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      side: BorderSide(
                                        color: AppColors.borderDefault,
                                      ),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            // Footer: Cancel, Save Changes
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: BistroButton(
                      height: 40,
                      onPressed: widget.onCancel,
                      text: l10nOf(context).cancel,
                      color: AppColors.backgroundDefault,
                      style: AppStyle.b1Semibold,
                      boxShadow: [],
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BistroButton.primary(
                      height: 40,

                      onPressed: () {
                        final selected = _allModificators
                            .where((m) => _selectedIds.contains(m.id))
                            .toList();
                        widget.onSave(selected);
                        widget.onCancel();
                      },
                      text: l10nOf(context).saveChanges,
                      style: AppStyle.b1Semibold,
                      boxShadow: [],
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DishRow extends StatefulWidget {
  final Product? product;
  final int categoryId;
  final bool isCreating;
  final VoidCallback? onCancelCreate;
  final int index;

  const _DishRow({
    super.key,
    this.product,
    required this.categoryId,
    this.isCreating = false,
    this.onCancelCreate,
    required this.index,
  });

  @override
  State<_DishRow> createState() => _DishRowState();
}

class _DishRowState extends State<_DishRow> {
  bool _isEditing = false;
  late TextEditingController _nameTmController;
  late TextEditingController _nameRuController;
  late TextEditingController _nameEnController;
  late TextEditingController _priceController;
  List<Modificator> _editingModificators = [];
  String? _pendingImageUrl;
  int? _pendingImageId;
  bool _isUploadingImage = false;

  String? get _displayImageUrl => _pendingImageUrl ?? widget.product?.imageUrl;

  void _initNameControllers() {
    final p = widget.product;
    _nameTmController = TextEditingController(text: p?.nameTm ?? '');
    _nameRuController = TextEditingController(text: p?.nameRu ?? '');
    _nameEnController = TextEditingController(text: p?.nameEn ?? '');
    if (p != null &&
        p.nameTm == null &&
        p.nameRu == null &&
        p.nameEn == null &&
        p.name.isNotEmpty) {
      _nameEnController.text = p.name;
    }
  }

  void _syncModificatorsFromProduct() {
    _editingModificators = List<Modificator>.from(
      widget.product?.modificators ?? [],
    );
  }

  @override
  void initState() {
    super.initState();
    _isEditing = widget.isCreating;
    _initNameControllers();
    _syncModificatorsFromProduct();
    _priceController = TextEditingController(
      text: widget.product?.price.toStringAsFixed(2) ?? '',
    );
  }

  @override
  void didUpdateWidget(covariant _DishRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.product?.id != oldWidget.product?.id) {
      _syncModificatorsFromProduct();
    }
  }

  @override
  void dispose() {
    _nameTmController.dispose();
    _nameRuController.dispose();
    _nameEnController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isEditing) {
      return _buildAddEditCard(context);
    }
    return _buildCompactRow(context);
  }

  /// Card layout for adding/editing: image left, form right (name fields, Add extra, chips, price, buttons).
  Widget _buildAddEditCard(BuildContext context) {
    final lang = LanguageProvider.instance.lang;
    final hasName =
        _nameTmController.text.trim().isNotEmpty ||
        _nameRuController.text.trim().isNotEmpty ||
        _nameEnController.text.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(color: AppColors.borderDefault, width: 1),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Image area (100x100)
          GestureDetector(
            onTap: _isUploadingImage ? null : _pickAndUploadImage,
            child: Container(
              width: 74,
              height: 74,
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.backgroundDefault,
                borderRadius: BorderRadius.circular(16),
              ),
              child: _isUploadingImage
                  ? const Center(child: CircularProgressIndicator())
                  : _displayImageUrl != null
                  ? Stack(
                      clipBehavior: Clip.none,
                      children: [
                        CachedNetworkImage(
                          imageUrl: '${ApiService.baseUrl}${_displayImageUrl!}',
                          width: 74,
                          height: 74,
                          fit: BoxFit.contain,
                          placeholder: (_, __) => _buildImagePlaceholder(),
                          errorWidget: (_, __, ___) => _buildImagePlaceholder(),
                        ),
                        Positioned(
                          bottom: -18,
                          right: -18,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: Center(
                              child: SvgPicture.asset(
                                'assets/icons/CameraRotate.svg',
                                width: 20,
                                height: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : _buildImagePlaceholder(),
            ),
          ),
          const SizedBox(width: 24),
          Container(height: 144, width: 1, color: AppColors.borderDefault),
          const SizedBox(width: 20),
          // Form: names, Add extra, chips, price, buttons
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameTmController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: l10nOf(context).turkmenName,
                          hintStyle: AppStyle.b2Medium.copyWith(
                            color: AppColors.textDisabled,
                          ),
                          fillColor: AppColors.backgroundSecondary,
                          filled: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: AppColors.borderSubtle,
                            ),
                          ),
                        ),
                        style: AppStyle.b2Medium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _nameRuController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: l10nOf(context).russianName,
                          hintStyle: AppStyle.b2Medium.copyWith(
                            color: AppColors.textDisabled,
                          ),
                          fillColor: AppColors.backgroundSecondary,
                          filled: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: AppColors.borderSubtle,
                            ),
                          ),
                        ),
                        style: AppStyle.b2Medium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _nameEnController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: l10nOf(context).englishName,
                          hintStyle: AppStyle.b2Medium.copyWith(
                            color: AppColors.textDisabled,
                          ),
                          fillColor: AppColors.backgroundSecondary,
                          filled: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: AppColors.borderSubtle,
                            ),
                          ),
                        ),
                        style: AppStyle.b2Medium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BistroButton(
                      height: 28,
                      onPressed: _onAddExtraPressed,
                      color: AppColors.backgroundDefault,
                      style: AppStyle.b3Semibold,
                      boxShadow: [],
                      padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset(
                            'assets/icons/PlusCircle.svg',
                            width: 16,
                            height: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10nOf(context).addExtra,
                            style: AppStyle.b3Semibold,
                          ),
                        ],
                      ),
                    ),
                    if (_editingModificators.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _editingModificators
                            .map(
                              (mod) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: _buildModificatorChip(
                                  context,
                                  mod,
                                  lang,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      width: 160,
                      child: TextField(
                        controller: _priceController,
                        onChanged: (_) => setState(() {}),
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'[^0-9.]')),
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d{0,2}$'),
                          ),
                        ],
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: '0.00',
                          hintStyle: AppStyle.b2Medium.copyWith(
                            color: AppColors.textDisabled,
                          ),
                          fillColor: AppColors.backgroundSecondary,
                          filled: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: AppColors.borderSubtle,
                            ),
                          ),
                          suffixIcon: Padding(
                            padding: const EdgeInsets.only(right: 16, top: 12),
                            child: Text('.man', style: AppStyle.b2Medium),
                          ),
                        ),
                        style: AppStyle.b2Medium,
                      ),
                    ),
                    Spacer(),
                    if (widget.isCreating)
                      Opacity(
                        opacity: hasName ? 1 : 0.5,
                        child: IgnorePointer(
                          ignoring: !hasName,
                          child: BistroButton.primary(
                            onPressed: _handleSave,
                            text: l10nOf(context).addDish,
                            style: AppStyle.b2Semibold,
                            boxShadow: [],
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                          ),
                        ),
                      )
                    else
                      BistroButton.primary(
                        onPressed: _handleSave,
                        text: l10nOf(context).save,
                        style: AppStyle.b2Semibold,
                        boxShadow: [],
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                      ),
                    const SizedBox(width: 12),
                    BistroButton(
                      onPressed: _handleCancel,
                      text: l10nOf(context).cancel,
                      color: AppColors.backgroundDefault,
                      style: AppStyle.b2Semibold,
                      boxShadow: [],
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModificatorChip(
    BuildContext context,
    Modificator mod,
    String lang,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.backgroundDefault,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(mod.getNameForLang(lang), style: AppStyle.b3Semibold),
          SizedBox(width: 6),
          Container(width: 1, height: 12, color: AppColors.borderStrong),
          SizedBox(width: 6),
          Text(
            '${mod.price.toStringAsFixed(2)}m',
            style: AppStyle.b3Medium.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () {
              setState(() {
                _editingModificators.remove(mod);
              });
            },
            child: SvgPicture.asset(
              'assets/icons/MinusCircle.svg',
              width: 16,
              height: 16,
            ),
          ),
        ],
      ),
    );
  }

  void _onAddExtraPressed() async {
    try {
      final mods = await ApiService().getModificators();
      if (!mounted) return;
      final productName = _nameEnController.text.trim().isNotEmpty
          ? _nameEnController.text.trim()
          : (_nameRuController.text.trim().isNotEmpty
                ? _nameRuController.text.trim()
                : (_nameTmController.text.trim().isNotEmpty
                      ? _nameTmController.text.trim()
                      : l10nOf(context).product));
      final productPrice = _priceController.text.trim();
      final imageUrl =
          _displayImageUrl != null && !_displayImageUrl!.startsWith('http')
          ? '${ApiService.baseUrl}$_displayImageUrl'
          : _displayImageUrl;

      showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: '',

        barrierColor: Colors.black54,
        transitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (ctx, _, __) => const SizedBox.shrink(),
        transitionBuilder: (ctx, animation, secondaryAnimation, child) {
          return Stack(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(ctx).pop(),
                child: const SizedBox.expand(),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: SlideTransition(
                  position:
                      Tween<Offset>(
                        begin: const Offset(-1, 0),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOut,
                        ),
                      ),
                  child: SizedBox(
                    width: 374,
                    height: MediaQuery.of(context).size.height,
                    child: _AddExtraDrawer(
                      productName: productName,
                      productPrice: productPrice,
                      productImageUrl: imageUrl,
                      initialSelected: List<Modificator>.from(
                        _editingModificators,
                      ),
                      allModificators: mods,
                      onSave: (selected) {
                        if (!mounted) return;
                        setState(() {
                          _editingModificators = selected;
                        });
                      },
                      onCancel: () => Navigator.of(ctx).pop(),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10nOf(context).errorLabel(e.toString()))),
        );
      }
    }
  }

  /// Compact row when not editing: drag, image, name, divider, price, edit/delete/switch.
  Widget _buildCompactRow(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(color: AppColors.borderDefault, width: 1),
        ),
      ),
      child: Row(
        children: [
          widget.index >= 0
              ? ReorderableDragStartListener(
                  index: widget.index,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.drag_handle,
                      color: AppColors.textTertiary,
                    ),
                  ),
                )
              : Container(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    Icons.drag_handle,
                    color: AppColors.textTertiary.withOpacity(0.3),
                  ),
                ),
          const SizedBox(width: 8),
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: AppColors.backgroundDefault,
              borderRadius: BorderRadius.circular(16),
            ),
            child: widget.product?.imageUrl != null
                ? Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                        imageUrl:
                            '${ApiService.baseUrl}${widget.product!.imageUrl!}',
                        width: 74,
                        height: 74,
                        fit: BoxFit.contain,
                        placeholder: (_, __) => _buildImagePlaceholder(),
                        errorWidget: (_, __, ___) => _buildImagePlaceholder(),
                      ),
                    ),
                  )
                : _buildImagePlaceholder(),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        widget.product?.getNameForLang(
                              LanguageProvider.instance.lang,
                            ) ??
                            '',
                        style: AppStyle.h5Semibold,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      height: 24,
                      width: 1,
                      color: AppColors.borderDefault,
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${widget.product?.price.toStringAsFixed(2) ?? ''} TMT',
                      style: AppStyle.h5Semibold,
                    ),
                    const SizedBox(width: 16),
                    Container(
                      height: 24,
                      width: 1,
                      color: AppColors.borderDefault,
                    ),
                    const SizedBox(width: 16),
                  ],
                ),
                SizedBox(height: 12),
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  children:
                      widget.product?.modificators
                          .map(
                            (e) => Container(
                              padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                              decoration: BoxDecoration(
                                color: AppColors.backgroundDefault,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    e.getNameForLang(
                                      LanguageProvider.instance.lang,
                                    ),
                                    style: AppStyle.b3Semibold,
                                  ),
                                  SizedBox(width: 6),
                                  Container(
                                    width: 1,
                                    height: 12,
                                    color: AppColors.borderStrong,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    '${e.price.toStringAsFixed(2)}m',
                                    style: AppStyle.b3Medium.copyWith(
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList() ??
                      [],
                ),
              ],
            ),
          ),

          Row(
            children: [
              BistroButton.secondary(
                onPressed: () {
                  setState(() {
                    _isEditing = true;
                    _syncModificatorsFromProduct();
                  });
                },
                text: l10nOf(context).edit,
                style: AppStyle.b2Semibold,
                color: AppColors.backgroundDefault,
                boxShadow: [],
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 8,
                ),
              ),
              const SizedBox(width: 10),
              BistroButton(
                onPressed: _handleDelete,
                text: l10nOf(context).delete,
                style: AppStyle.b2Semibold.copyWith(color: AppColors.textError),
                color: AppColors.backgroundErrorSoft,
                padding: const EdgeInsets.symmetric(
                  horizontal: 21,
                  vertical: 8,
                ),
              ),
              const SizedBox(width: 10),
              Switch(
                value: widget.product?.isAvailable ?? true,
                trackOutlineColor: MaterialStateProperty.all(
                  Colors.transparent,
                ),
                thumbIcon: MaterialStateProperty.all(
                  Icon(Icons.circle, color: AppColors.white),
                ),
                inactiveTrackColor: AppColors.backgroundDefault,
                inactiveThumbColor: AppColors.white,
                onChanged: widget.product == null
                    ? null
                    : (value) {
                        context.read<MenuControlBloc>().add(
                          MenuControlToggleAvailability(
                            productId: widget.product!.id,
                            isAvailable: value,
                          ),
                        );
                      },
                activeTrackColor: AppColors.success500,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Center(
      child: SvgPicture.asset(
        'assets/icons/CameraPlus.svg',
        height: 32,
        width: 32,
      ),
    );
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    print('picking image');
    final xFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (xFile == null || !mounted) return;

    setState(() => _isUploadingImage = true);

    try {
      final file = File(xFile.path);
      final result = await ApiService().uploadProductImage(file);
      if (!mounted) return;
      setState(() {
        _pendingImageUrl = result.url;
        _pendingImageId = result.id;
        _isUploadingImage = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10nOf(context).imageUploaded)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingImage = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOf(context).uploadFailed(e.toString()))),
      );
    }
  }

  void _handleSave() {
    final nameTm = _nameTmController.text.trim();
    final nameRu = _nameRuController.text.trim();
    final nameEn = _nameEnController.text.trim();
    final price = double.tryParse(_priceController.text) ?? 0.0;

    if (nameTm.isEmpty && nameRu.isEmpty && nameEn.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10nOf(context).pleaseEnterName)));
      return;
    }

    final primaryName = nameEn.isNotEmpty
        ? nameEn
        : (nameRu.isNotEmpty ? nameRu : nameTm);

    final imageUrl = _pendingImageUrl ?? widget.product?.imageUrl;

    if (widget.isCreating) {
      final newProduct = Product(
        id: 0,
        name: primaryName,
        price: price,
        imageUrl: imageUrl,
        nameTm: nameTm.isEmpty ? null : nameTm,
        nameRu: nameRu.isEmpty ? null : nameRu,
        nameEn: nameEn.isEmpty ? null : nameEn,
        modificators: _editingModificators,
      );

      context.read<MenuControlBloc>().add(
        MenuControlCreateProduct(
          product: newProduct,
          categoryId: widget.categoryId,
          imageId: _pendingImageId,
        ),
      );
    } else if (widget.product != null) {
      final updatedProduct = widget.product!.copyWith(
        name: primaryName,
        price: price,
        imageUrl: imageUrl,
        nameTm: nameTm.isEmpty ? null : nameTm,
        nameRu: nameRu.isEmpty ? null : nameRu,
        nameEn: nameEn.isEmpty ? null : nameEn,
        modificators: _editingModificators,
      );
      context.read<MenuControlBloc>().add(
        MenuControlUpdateProduct(
          productId: widget.product!.id,
          product: updatedProduct,
          imageId: _pendingImageId,
        ),
      );
    }

    setState(() {
      _isEditing = false;
      _pendingImageUrl = null;
      _pendingImageId = null;
    });

    if (widget.isCreating) {
      widget.onCancelCreate?.call();
    }
  }

  void _handleCancel() {
    if (widget.isCreating) {
      widget.onCancelCreate?.call();
      return;
    }

    setState(() {
      _isEditing = false;
      _pendingImageUrl = null;
      _pendingImageId = null;
      _nameTmController.text = widget.product?.nameTm ?? '';
      _nameRuController.text = widget.product?.nameRu ?? '';
      _nameEnController.text = widget.product?.nameEn ?? '';
      if (widget.product != null &&
          widget.product!.nameTm == null &&
          widget.product!.nameRu == null &&
          widget.product!.nameEn == null) {
        _nameEnController.text = widget.product!.name;
      }
      _priceController.text = widget.product?.price.toStringAsFixed(2) ?? '0';
    });
  }

  void _handleDelete() {
    if (widget.product == null) return;

    showConfirmDialog(
      context: context,
      title: l10nOfRead(context).deleteProduct,
      message: l10nOfRead(context).deleteProductConfirm(
        widget.product!.getNameForLang(LanguageProvider.instance.lang),
      ),
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: l10nOfRead(context).delete,
      confirmIsDestructive: true,
      onConfirm: () {
        context.read<MenuControlBloc>().add(
          MenuControlDeleteProduct(widget.product!.id),
        );
      },
    );
  }
}

// ==================== Modificators Tab ====================

class _ModificatorsTab extends StatefulWidget {
  final VoidCallback onSwitchToCategories;

  const _ModificatorsTab({required this.onSwitchToCategories});

  @override
  State<_ModificatorsTab> createState() => _ModificatorsTabState();
}

class _ModificatorsTabState extends State<_ModificatorsTab> {
  List<Modificator> _modificators = [];
  bool _isLoading = true;
  bool _isCreatingNew = false;
  bool _extrasEnabled = true; // Header toggle (e.g. "extras section" on/off)

  @override
  void initState() {
    super.initState();
    _loadModificators();
  }

  Future<void> _loadModificators() async {
    setState(() => _isLoading = true);
    try {
      final mods = await ApiService().getModificators();
      if (mounted) {
        setState(() {
          _modificators = mods;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10nOf(context).errorLoadingModificators(e.toString()),
            ),
          ),
        );
      }
    }
  }

  void _addNew() {
    setState(() {
      _isCreatingNew = true;
    });
  }

  void _cancelCreate() {
    setState(() {
      _isCreatingNew = false;
    });
  }

  void _onSaved() {
    _loadModificators();
    setState(() {
      _isCreatingNew = false;
    });
  }

  void _onDelete(int id) async {
    try {
      await ApiService().deleteModificator(id);
      _loadModificators();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10nOf(context).errorDeletingModificator(e.toString()),
            ),
          ),
        );
      }
    }
  }

  Future<void> _onDeleteAll() async {
    if (_modificators.isEmpty) return;
    final confirmed = await showConfirmDialog(
      context: context,
      title: l10nOfRead(context).deleteModificator,
      message: l10nOfRead(context).deleteAllExtrasConfirm(_modificators.length),
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: l10nOfRead(context).delete,
      confirmIsDestructive: true,
    );
    if (confirmed != true || !mounted) return;
    for (final mod in _modificators) {
      try {
        await ApiService().deleteModificator(mod.id);
      } catch (_) {}
    }
    if (mounted) _loadModificators();
  }

  @override
  Widget build(BuildContext context) {
    final itemCount = _modificators.length + (_isCreatingNew ? 1 : 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Categories/Extras switcher
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Row(
            children: [
              Container(
                height: 40,
                padding: EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(40),
                ),
                child: Row(
                  children: [
                    InkWell(
                      onTap: widget.onSwitchToCategories,
                      borderRadius: BorderRadius.circular(40),
                      child: Container(
                        width: 124,
                        alignment: Alignment.center,
                        child: Text(
                          l10nOf(context).categories,
                          style: AppStyle.b1Semibold,
                        ),
                      ),
                    ),
                    Container(
                      width: 124,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.backgroundDefault,
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: Text(
                        l10nOf(context).extras,
                        style: AppStyle.b1Semibold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Extras section header: icon, title, count, Add extra, Delete All, toggle
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    color: AppColors.white,
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 17,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(24),
                            topRight: Radius.circular(24),
                          ),
                          color: AppColors.backgroundSecondary,
                        ),
                        child: Row(
                          children: [
                            Text(
                              l10nOf(context).extras,
                              style: AppStyle.h3Semibold,
                            ),
                            const SizedBox(width: 20),
                            Container(
                              width: 1,
                              height: 24,
                              color: AppColors.borderDefault,
                            ),
                            const SizedBox(width: 20),
                            Text('$itemCount items', style: AppStyle.b1Medium),
                            const SizedBox(width: 20),
                            Container(
                              width: 1,
                              height: 24,
                              color: AppColors.borderDefault,
                            ),
                            const Spacer(),
                            BistroButton.primary(
                              onPressed: _addNew,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              boxShadow: [],
                              text: l10nOf(context).addExtra,
                              style: AppStyle.b2Semibold,
                            ),
                            const SizedBox(width: 12),
                            BistroButton(
                              onPressed: _modificators.isEmpty
                                  ? () {}
                                  : _onDeleteAll,
                              color: _modificators.isEmpty
                                  ? AppColors.backgroundDefault
                                  : AppColors.backgroundErrorSoft,
                              text: l10nOf(context).deleteAll,
                              padding: EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 16,
                              ),
                              style: AppStyle.b2Semibold.copyWith(
                                color: _modificators.isEmpty
                                    ? AppColors.textTertiary
                                    : AppColors.textError,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (_modificators.isEmpty && !_isCreatingNew)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              l10nOf(context).noModificatorsYet,
                              style: AppStyle.h5Regular.copyWith(
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ),
                        )
                      else
                        ...List.generate(
                          _modificators.length + (_isCreatingNew ? 1 : 0),
                          (index) => index == 0 && _isCreatingNew
                              ? _ModificatorRow(
                                  key: const ValueKey('new'),
                                  isCreating: true,
                                  onSaved: _onSaved,
                                  onCancel: _cancelCreate,
                                )
                              : _ModificatorRow(
                                  key: ValueKey(
                                    _modificators[index -
                                            (_isCreatingNew ? 1 : 0)]
                                        .id,
                                  ),
                                  modificator:
                                      _modificators[index -
                                          (_isCreatingNew ? 1 : 0)],
                                  onSaved: _onSaved,
                                  onDelete: () => _onDelete(
                                    _modificators[index -
                                            (_isCreatingNew ? 1 : 0)]
                                        .id,
                                  ),
                                ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Modificators list
      ],
    );
  }
}

class _ModificatorRow extends StatefulWidget {
  final Modificator? modificator;
  final bool isCreating;
  final VoidCallback? onSaved;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;

  const _ModificatorRow({
    super.key,
    this.modificator,
    this.isCreating = false,
    this.onSaved,
    this.onCancel,
    this.onDelete,
  });

  @override
  State<_ModificatorRow> createState() => _ModificatorRowState();
}

class _ModificatorRowState extends State<_ModificatorRow> {
  bool _isEditing = false;
  late TextEditingController _nameTmController;
  late TextEditingController _nameRuController;
  late TextEditingController _nameEnController;
  late TextEditingController _priceController;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.isCreating;
    _nameTmController = TextEditingController(
      text: widget.modificator?.nameTm ?? '',
    );
    _nameRuController = TextEditingController(
      text: widget.modificator?.nameRu ?? '',
    );
    _nameEnController = TextEditingController(
      text: widget.modificator?.nameEn ?? '',
    );
    _priceController = TextEditingController(
      text: widget.modificator?.price.toStringAsFixed(2) ?? '',
    );
  }

  @override
  void dispose() {
    _nameTmController.dispose();
    _nameRuController.dispose();
    _nameEnController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final nameTm = _nameTmController.text.trim();
    final nameRu = _nameRuController.text.trim();
    final nameEn = _nameEnController.text.trim();
    final price = double.tryParse(_priceController.text) ?? 0.0;

    if (nameTm.isEmpty && nameRu.isEmpty && nameEn.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10nOf(context).pleaseEnterName)));
      return;
    }

    try {
      if (widget.isCreating) {
        await ApiService().createModificator({
          'nameTm': nameTm,
          'nameRu': nameRu,
          'nameEn': nameEn,
          'price': price,
        });
      } else if (widget.modificator != null) {
        await ApiService().updateModificator(widget.modificator!.id, {
          'nameTm': nameTm,
          'nameRu': nameRu,
          'nameEn': nameEn,
          'price': price,
        });
      }
      widget.onSaved?.call();
      if (mounted && !widget.isCreating) {
        setState(() => _isEditing = false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10nOf(context).errorSaving(e.toString()))),
        );
      }
    }
  }

  void _handleCancel() {
    if (widget.isCreating) {
      widget.onCancel?.call();
    } else {
      setState(() {
        _isEditing = false;
        _nameTmController.text = widget.modificator?.nameTm ?? '';
        _nameRuController.text = widget.modificator?.nameRu ?? '';
        _nameEnController.text = widget.modificator?.nameEn ?? '';
        _priceController.text =
            widget.modificator?.price.toStringAsFixed(2) ?? '';
      });
    }
  }

  void _handleDelete() {
    if (widget.modificator == null) return;

    showConfirmDialog(
      context: context,
      title: l10nOfRead(context).deleteModificator,
      message: l10nOfRead(context).deleteModificatorConfirm(
        widget.modificator!.getNameForLang(LanguageProvider.instance.lang),
      ),
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: l10nOfRead(context).delete,
      confirmIsDestructive: true,
      onConfirm: () => widget.onDelete?.call(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.instance.lang;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.borderDefault, width: 1),
        ),
      ),
      child: _isEditing
          ? _buildExpandedForm(context)
          : _buildCollapsedRow(context, lang),
    );
  }

  Widget _buildCollapsedRow(BuildContext context, String lang) {
    return Row(
      children: [
        Container(width: 1, height: 24, color: AppColors.borderDefault),
        SizedBox(width: 16),
        Text(
          widget.modificator != null
              ? widget.modificator!.getNameForLang(lang)
              : '',
          style: AppStyle.h5Medium,
        ),
        SizedBox(width: 16),
        Container(width: 1, height: 24, color: AppColors.borderDefault),
        SizedBox(width: 16),
        Text(
          '${widget.modificator!.price.toStringAsFixed(2)} TMT',
          style: AppStyle.h5Medium,
        ),
        SizedBox(width: 16),
        Container(width: 1, height: 24, color: AppColors.borderDefault),
        Spacer(),
        BistroButton(
          onPressed: () => setState(() => _isEditing = true),
          text: l10nOf(context).edit,
          style: AppStyle.b1Semibold,
          color: AppColors.backgroundDefault,
          boxShadow: [],
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        ),
        const SizedBox(width: 12),
        BistroButton(
          onPressed: _handleDelete,
          text: l10nOf(context).delete,

          style: AppStyle.b1Semibold.copyWith(color: AppColors.textError),
          color: AppColors.backgroundErrorSoft,
          boxShadow: [],
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        ),
      ],
    );
  }

  Widget _buildExpandedForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameTmController,
                    autofocus: widget.isCreating,
                    decoration: InputDecoration(
                      hintText: l10nOf(context).turkmenName,
                      hintStyle: AppStyle.b2Medium.copyWith(
                        color: AppColors.textDisabled,
                      ),
                      fillColor: AppColors.backgroundSecondary,
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: AppColors.borderSubtle),
                      ),
                    ),
                    style: AppStyle.b2Medium,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _nameRuController,
                    decoration: InputDecoration(
                      hintText: l10nOf(context).russianName,
                      hintStyle: AppStyle.b2Medium.copyWith(
                        color: AppColors.textDisabled,
                      ),
                      fillColor: AppColors.backgroundSecondary,
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: AppColors.borderSubtle),
                      ),
                    ),
                    style: AppStyle.b2Medium,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _nameEnController,
                    decoration: InputDecoration(
                      hintText: l10nOf(context).englishName,
                      hintStyle: AppStyle.b2Medium.copyWith(
                        color: AppColors.textDisabled,
                      ),
                      fillColor: AppColors.backgroundSecondary,
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: AppColors.borderSubtle),
                      ),
                    ),
                    style: AppStyle.b2Medium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SizedBox(
                  width: 160,
                  child: TextField(
                    controller: _priceController,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'[^0-9.]')),
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}$'),
                      ),
                    ],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: '0.00',
                      hintStyle: AppStyle.b2Medium.copyWith(
                        color: AppColors.textDisabled,
                      ),
                      fillColor: AppColors.backgroundSecondary,
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: AppColors.borderSubtle),
                      ),
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(right: 12, top: 10),
                        child: Text(
                          '.man',
                          style: AppStyle.b2Medium.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                    ),
                    style: AppStyle.b2Medium,
                  ),
                ),

                Spacer(),
                BistroButton.primary(
                  onPressed: _handleSave,
                  text: widget.isCreating
                      ? l10nOf(context).addExtra
                      : l10nOf(context).save,
                  style: AppStyle.b1Semibold,
                  boxShadow: [],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                ),
                const SizedBox(width: 10),
                BistroButton(
                  onPressed: _handleCancel,
                  text: l10nOf(context).cancel,
                  style: AppStyle.b1Semibold,
                  color: AppColors.backgroundDefault,
                  boxShadow: [],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

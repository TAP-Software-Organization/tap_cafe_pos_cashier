import 'package:flutter/foundation.dart' show listEquals;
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
import '../dish_edit_screen.dart';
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

  const CategorySection({
    super.key,
    required this.category,
    required this.index,
    required this.isExpanded,
    required this.onToggleExpanded,
    this.isChild = false,
    this.holdsCategories = 0,
    this.editingCategoryId,
    this.onAddExisting,
    this.reorderMode = false,
    this.scrollRows = false,
  });

  /// Режим «Порядок»: у блюд появляются ручки, за которые их тянут.
  final bool reorderMode;

  /// Строки листаются сами, а шапка стоит на месте — так категория стоит в
  /// карточке экрана. Иначе категория занимает столько, сколько в ней строк.
  final bool scrollRows;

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
    // Перестановка отразилась (или бокс вернул свой порядок после ошибки):
    // список блюд уже не тот, с которого её слали. Другая категория — тем
    // более.
    final sent = _orderSentFrom;
    if (sent != null &&
        (oldWidget.category.id != widget.category.id ||
            !listEquals(sent, _productIds))) {
      _orderSentFrom = null;
    }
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
          // Чёрная, не красная: красным на экране остаётся одна плитка справа.
          AppButton.primary(
            color: AppColors.selected,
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
          GlassPill(
            label: l10nOf(context).cancel,
            tone: GlassPillTone.strong,
            height: AppLayout.touchMin,
            horizontalPadding: AppSpace.g6,
            blur: false,
            onPressed: () {
              context.read<MenuControlBloc>().add(
                MenuControlCancelEditCategory(widget.category.id),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Шапка карточки категории, как на макете `GlassMenu`: название и под
  /// ним серым — сколько блюд и сколько из них в продаже. Справа —
  /// выключатель самой категории.
  ///
  /// Действий в шапке больше нет: «Новое блюдо», «Изменить», папка и
  /// удаление стоят плитками в правой колонке экрана и зовут
  /// [showAddDishDialog], [startEditing], [pickFolder], [confirmDelete].
  Widget _buildNormalHeader(BuildContext context, int itemCount) {
    final user = context.watch<AuthProvider>().user;
    final canSetActive = user?.canSetActive ?? false;
    final l10n = l10nOf(context);
    final onSale = widget.category.products.where((p) => p.isAvailable).length;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onToggleExpanded,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 14, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.category.getNameForLang(
                      LanguageProvider.instance.lang,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.sum.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  // У папки счёт идёт категориям, а не блюдам: блюд она не
                  // держит, и «0 шт.» рядом с папкой на три раздела — не
                  // сведение, а шум.
                  Text(
                    widget.holdsCategories > 0
                        ? l10n.folderHolds(widget.holdsCategories)
                        : '${l10n.items(itemCount)} · '
                              '${l10n.secGlassMenuOnSale(onSale)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink2,
                    ),
                  ),
                ],
              ),
            ),
            // Перестановка блюд ещё не отразилась — стрелки и ручки ждут.
            if (_orderPending) ...[
              const SizedBox(
                key: ValueKey('dish_order_busy'),
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              const SizedBox(width: 12),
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

  /// «Изменить» категорию: шапка превращается в поля названий.
  void startEditing() {
    context.read<MenuControlBloc>().add(
      MenuControlStartEditingCategory(widget.category.id),
    );
  }

  /// В какую папку положить категорию — подпись действия.
  String folderLabel(BuildContext context) => _folderLabel(context);

  /// Переложить категорию в папку.
  Future<void> pickFolder() => _pickFolder();

  /// Удалить категорию. Только что заведённую и ещё не сохранённую —
  /// сразу, существующую — после подтверждения.
  void confirmDelete() {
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
        widget.category.getNameForLang(LanguageProvider.instance.lang),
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
  }

  List<Widget> _rows() => [
    for (final entry in widget.category.products.asMap().entries)
      DishRow(
        key: ValueKey('product_${entry.value.id}'),
        product: entry.value,
        categoryId: widget.category.id,
        index: entry.key,
        reorderMode: widget.reorderMode,
        count: widget.category.products.length,
        onMove: _moveProduct,
        busy: _orderPending,
      ),
  ];

  /// Порядок блюд, с которого ушла последняя перестановка. Пока состояние
  /// блока показывает его же, перестановка ещё не отразилась — следующую не
  /// шлём: блок пишет порядок циклом запросов, и события, посчитанные по
  /// старому списку, перемешали бы блюда.
  List<int>? _orderSentFrom;

  bool get _orderPending => _orderSentFrom != null;

  List<int> get _productIds => [for (final p in widget.category.products) p.id];

  /// Одна дверь для стрелок и перетаскивания; индексы — как у события.
  void _moveProduct(int oldIndex, int newIndex) {
    final length = widget.category.products.length;
    if (_orderPending || oldIndex == newIndex) return;
    if (oldIndex < 0 || oldIndex >= length) return;
    if (newIndex < 0 || newIndex >= length) return;
    setState(() => _orderSentFrom = _productIds);
    context.read<MenuControlBloc>().add(
      MenuControlReorderProducts(
        categoryId: widget.category.id,
        oldIndex: oldIndex,
        newIndex: newIndex,
      ),
    );
  }

  void _reorderProducts(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    _moveProduct(oldIndex, newIndex);
  }

  @override
  Widget build(BuildContext context) {
    final itemCount = widget.category.products.length;
    final canManageMenu =
        context.watch<AuthProvider>().user?.canManageMenu ?? false;
    // Тянуть блюда можно в режиме «Порядок» и только с правом на меню.
    final draggable = canManageMenu && widget.reorderMode;
    final scroll = widget.scrollRows;
    const pad = EdgeInsets.fromLTRB(12, 0, 12, 12);

    Widget? rows;
    if (_isExpanded && !_isEditing) {
      rows = draggable
          ? ReorderableListView(
              shrinkWrap: !scroll,
              physics: scroll ? null : const NeverScrollableScrollPhysics(),
              padding: pad,
              buildDefaultDragHandles: false,
              onReorder: _reorderProducts,
              children: _rows(),
            )
          : scroll
          ? ListView(padding: pad, children: _rows())
          : Padding(
              padding: pad,
              child: Column(children: _rows()),
            );
    }

    // Без своей карточки: стекло даёт экран, в котором категория стоит.
    return Column(
      mainAxisSize: scroll ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _isEditing
            ? _buildEditableHeader()
            : _buildNormalHeader(context, itemCount),
        if (rows != null) scroll ? Expanded(child: rows) : rows,
      ],
    );
  }

  /// Открывает отдельный экран, а не форму внутри списка: раньше поля
  /// разворачивались прямо в строке категории, и в меню на тридцать категорий
  /// одна стена чипов занимала весь экран.
  void showAddDishDialog() => _showAddDishDialog();

  void _showAddDishDialog() {
    openDishEditor(context, categoryId: widget.category.id);
  }
}

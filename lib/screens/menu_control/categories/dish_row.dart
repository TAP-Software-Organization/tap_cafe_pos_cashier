import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../blocs/blocs.dart';
import '../../../config/api_config.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/models.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/language_provider.dart';
import '../../../services/menu_control_api_service.dart';
import '../../../utils/colors.dart';
import '../../../utils/menu_id_registry.dart';
import '../../../utils/style.dart';
import '../../../widgets/buttons.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/ds/ds.dart';
import 'add_extra_drawer.dart';
import '../../../utils/money.dart';
import '../../../models/menu_dish.dart';
import '../../../widgets/dish_photo_placeholder.dart';

class DishRow extends StatefulWidget {
  final Product? product;
  final int categoryId;
  final bool isCreating;
  final VoidCallback? onCancelCreate;
  final int index;

  const DishRow({
    super.key,
    this.product,
    required this.categoryId,
    this.isCreating = false,
    this.onCancelCreate,
    required this.index,
  });

  @override
  State<DishRow> createState() => DishRowState();
}

class DishRowState extends State<DishRow> {
  bool _isEditing = false;
  late TextEditingController _nameTmController;
  late TextEditingController _nameRuController;
  late TextEditingController _nameEnController;
  late TextEditingController _priceController;
  late TextEditingController _prepMinutesController;

  /// One line of free text per language — what is in the dish.
  late TextEditingController _ingredientsTmController;
  late TextEditingController _ingredientsRuController;
  late TextEditingController _ingredientsEnController;
  List<Modificator> _editingModificators = [];

  /// The sizes being edited, one draft row each. Kept as drafts rather than
  /// as [DishVariant]s because a half-typed name and a half-typed price are
  /// a normal state of a row, and neither is a portion yet.
  final List<_VariantDraft> _variantDrafts = [];
  late Set<int> _selectedCategoryIds;
  String? _pendingImageUrl;
  String? _pendingImageId;

  /// Which station this dish prints at. Required: a dish with no station is
  /// one the kitchen never sees — the ticket has nowhere to print and the
  /// order still advances, with nothing on paper.
  String? _selectedStationId;
  bool _stationSynced = false;
  String? _stationError;
  bool _isUploadingImage = false;
  bool _isSaving = false;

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

  Set<int> _categoryIdsForProduct() {
    if (widget.product == null) return {widget.categoryId};
    final dishUuid = MenuIdRegistry.instance.productIds.uuidFor(
      widget.product!.id,
    );
    if (dishUuid == null) return {widget.categoryId};

    final dishes = context.read<MenuControlBloc>().state.dishes;
    for (final dish in dishes) {
      if (dish.id != dishUuid) continue;
      final ids = dish.categoryIds
          .map((uuid) => MenuIdRegistry.instance.categoryIds.idFor(uuid))
          .toSet();
      if (ids.isNotEmpty) return ids;
    }
    return {widget.categoryId};
  }

  void _syncCategoriesFromProduct() {
    _selectedCategoryIds = _categoryIdsForProduct();
  }

  MenuDish? _dishFromBloc() {
    final uuid = MenuIdRegistry.instance.productUuidFor(
      widget.product?.id ?? -1,
    );
    if (uuid == null) return null;
    for (final dish in context.read<MenuControlBloc>().state.dishes) {
      if (dish.id == uuid) return dish;
    }
    return null;
  }

  void _syncStationFromProduct() {
    _selectedStationId = _dishFromBloc()?.kitchenStationId;
  }

  @override
  void initState() {
    super.initState();
    _isEditing = widget.isCreating;
    _initNameControllers();
    _syncModificatorsFromProduct();
    _selectedCategoryIds = {widget.categoryId};
    _ingredientsTmController = TextEditingController(
      text: _dish?.ingredientsTm ?? '',
    );
    _ingredientsRuController = TextEditingController(
      text: _dish?.ingredientsRu ?? '',
    );
    _ingredientsEnController = TextEditingController(
      text: _dish?.ingredientsEn ?? '',
    );
    _priceController = TextEditingController(
      text: widget.product?.price.toStringAsFixed(2) ?? '',
    );
    // Пусто означает «не замеряли», а не ноль: у блюда без оценки поле
    // остаётся пустым, и на витрине время не показывается вовсе.
    _prepMinutesController = TextEditingController(
      text: _dish?.prepMinutes?.toString() ?? '',
    );
    _syncVariantsFromProduct();
  }

  void _syncVariantsFromProduct() {
    for (final draft in _variantDrafts) {
      draft.dispose();
    }
    _variantDrafts
      ..clear()
      ..addAll(
        (widget.product?.variants ?? const []).map(
          (v) => _VariantDraft(
            nameEn: v.nameEn,
            nameRu: v.nameRu,
            nameTm: v.nameTm,
            priceDelta: v.priceDelta,
          ),
        ),
      );
  }

  /// The portions as they would be saved. A row with nothing typed in any
  /// language is not a portion — it is a row somebody started and left, and
  /// sending it would put a nameless size on the menu.
  ///
  /// The base name falls back the way a dish's own does: a cafe that writes
  /// only Russian still has something every screen can read.
  List<DishVariant> _buildVariants() {
    final out = <DishVariant>[];
    for (final draft in _variantDrafts) {
      final en = draft.nameEn.text.trim();
      final ru = draft.nameRu.text.trim();
      final tm = draft.nameTm.text.trim();
      final base = en.isNotEmpty ? en : (ru.isNotEmpty ? ru : tm);
      if (base.isEmpty) continue;
      out.add(
        DishVariant(
          id: '',
          nameEn: base,
          nameRu: ru.isEmpty ? null : ru,
          nameTm: tm.isEmpty ? null : tm,
          priceDelta:
              double.tryParse(draft.priceDelta.text.trim().replaceAll(',', '.')) ?? 0,
          sortOrder: out.length,
        ),
      );
    }
    return out;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_stationSynced) {
      _stationSynced = true;
      _syncStationFromProduct();
    }
  }

  @override
  void didUpdateWidget(covariant DishRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.product?.id != oldWidget.product?.id) {
      _syncModificatorsFromProduct();
      _syncStationFromProduct();
      _syncVariantsFromProduct();
    }
  }

  @override
  void dispose() {
    _nameTmController.dispose();
    _nameRuController.dispose();
    _nameEnController.dispose();
    _ingredientsTmController.dispose();
    _ingredientsRuController.dispose();
    _ingredientsEnController.dispose();
    _priceController.dispose();
    _prepMinutesController.dispose();
    for (final draft in _variantDrafts) {
      draft.dispose();
    }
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
                          imageUrl: '${ApiConfig.baseUrl}${_displayImageUrl!}',
                          width: 74,
                          height: 74,
                          fit: BoxFit.contain,
                          placeholder: (_, __) => _buildPhotoMissing(),
                          errorWidget: (_, __, ___) => _buildPhotoMissing(),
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
                const SizedBox(height: 12),
                // Ingredients, in the language the console is set to. The
                // other two languages keep whatever they had — a cook filling
                // in the Russian list should not blank the Turkmen one.
                TextField(
                  controller: _ingredientsControllerForLang(),
                  minLines: 1,
                  maxLines: 3,
                  maxLength: 500,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: l10nOf(context).ingredientsHint,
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
                      borderSide: BorderSide(color: AppColors.borderSubtle),
                    ),
                  ),
                  style: AppStyle.b2Medium,
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppButton(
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
                const SizedBox(height: 16),
                _buildPortions(context),
                if (!widget.isCreating) ...[
                  Text(l10nOf(context).categories, style: AppStyle.b2Medium),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final categories = context
                          .watch<MenuControlBloc>()
                          .state
                          .categories;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: categories.map((category) {
                          if (category.id == kNewCategoryId) {
                            return const SizedBox.shrink();
                          }
                          final selected = _selectedCategoryIds.contains(
                            category.id,
                          );
                          return FilterChip(
                            label: Text(
                              category.getNameForLang(
                                LanguageProvider.instance.lang,
                              ),
                            ),
                            selected: selected,
                            onSelected: (value) {
                              setState(() {
                                if (value) {
                                  _selectedCategoryIds.add(category.id);
                                } else if (_selectedCategoryIds.length > 1) {
                                  _selectedCategoryIds.remove(category.id);
                                }
                              });
                            },
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                _buildStationPicker(context),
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
                            child: Text(
                              Money.currency,
                              style: AppStyle.b2Medium,
                            ),
                          ),
                        ),
                        style: AppStyle.b2Medium,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Сколько минут готовится. Пустое поле — «не замеряли»,
                    // и это не то же самое, что ноль: на витрине у такого
                    // блюда времени нет вообще, а не «~0 мин».
                    SizedBox(
                      width: 160,
                      child: TextField(
                        controller: _prepMinutesController,
                        onChanged: (_) => setState(() {}),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: l10nOf(context).prepTimeHint,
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
                          suffixIcon:
                              _prepMinutesController.text.trim().isEmpty
                              ? null
                              : Padding(
                                  padding: const EdgeInsets.only(
                                    right: 16,
                                    top: 12,
                                  ),
                                  child: Text(
                                    l10nOf(context).minutesShort,
                                    style: AppStyle.b2Medium,
                                  ),
                                ),
                        ),
                        style: AppStyle.b2Medium,
                      ),
                    ),
                    Spacer(),
                    if (!widget.isCreating &&
                        _selectedCategoryIds.length > 1 &&
                        _selectedCategoryIds.contains(widget.categoryId))
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: AppButton(
                          onPressed: _isSaving
                              ? () {}
                              : _handleRemoveFromCategory,
                          text: 'Remove from category',
                          style: AppStyle.b2Semibold.copyWith(
                            color: AppColors.textError,
                          ),
                          color: AppColors.backgroundErrorSoft,
                          boxShadow: const [],
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                      ),
                    if (widget.isCreating)
                      Opacity(
                        opacity: hasName ? 1 : 0.5,
                        child: IgnorePointer(
                          ignoring: !hasName,
                          child: AppButton.primary(
                            onPressed: _isSaving ? () {} : () => _handleSave(),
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
                      AppButton.primary(
                        onPressed: _isSaving ? () {} : () => _handleSave(),
                        text: l10nOf(context).save,
                        style: AppStyle.b2Semibold,
                        boxShadow: [],
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                      ),
                    const SizedBox(width: 12),
                    AppButton(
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

  /// The sizes this dish is sold in, one row each: a name and what the size
  /// adds to the dish's price.
  ///
  /// A delta, not a price of its own — so putting the dish up by two puts
  /// every size up by two, which is what a cafe means when it raises a price.
  /// Leave the list empty and the dish is sold one way, exactly as before.
  Widget _buildPortions(BuildContext context) {
    final l10n = l10nOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.portionLabel, style: AppStyle.b2Medium),
        const SizedBox(height: 8),
        for (var i = 0; i < _variantDrafts.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                // One field per language, like the dish's own name above.
                // A cafe that fills only one still has a portion: the base
                // falls back to whatever was typed.
                Expanded(
                  child: TextField(
                    controller: _variantDrafts[i].nameEn,
                    maxLength: 120,
                    decoration: _portionFieldDecoration('EN · ${l10n.portionNameHint}'),
                    style: AppStyle.b2Medium,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _variantDrafts[i].nameRu,
                    maxLength: 120,
                    decoration: _portionFieldDecoration('RU'),
                    style: AppStyle.b2Medium,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _variantDrafts[i].nameTm,
                    maxLength: 120,
                    decoration: _portionFieldDecoration('TM'),
                    style: AppStyle.b2Medium,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 160,
                  child: TextField(
                    controller: _variantDrafts[i].priceDelta,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: _portionFieldDecoration(
                      l10n.portionDeltaHint,
                    ).copyWith(
                      suffixIcon: Padding(
                        padding: const EdgeInsets.only(right: 16, top: 12),
                        child: Text(Money.currency, style: AppStyle.b2Medium),
                      ),
                    ),
                    style: AppStyle.b2Medium,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() {
                    _variantDrafts.removeAt(i).dispose();
                  }),
                  icon: const Icon(Icons.close, size: 18),
                  color: AppColors.textTertiary,
                  tooltip: l10n.delete,
                ),
              ],
            ),
          ),
        AppButton(
          height: 28,
          onPressed: () => setState(() => _variantDrafts.add(_VariantDraft())),
          color: AppColors.backgroundDefault,
          style: AppStyle.b3Semibold,
          boxShadow: const [],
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
              Text(l10n.addPortion, style: AppStyle.b3Semibold),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  InputDecoration _portionFieldDecoration(String hint) => InputDecoration(
    counterText: '',
    hintText: hint,
    hintStyle: AppStyle.b2Medium.copyWith(color: AppColors.textDisabled),
    fillColor: AppColors.backgroundSecondary,
    filled: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: AppColors.borderSubtle),
    ),
  );

  /// Where this dish is made, and so where its ticket prints. One choice, and
  /// it has to be made: a dish with no station is one the kitchen never sees.
  Widget _buildStationPicker(BuildContext context) {
    final l10n = l10nOf(context);
    final stations = context.watch<MenuControlBloc>().state.stations;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.kitchenStation, style: AppStyle.b2Medium),
        const SizedBox(height: 4),
        Text(
          stations.isEmpty
              ? l10n.noStationsConfigured
              : _stationError ?? l10n.kitchenStationHint,
          style: AppStyle.paraXs.copyWith(
            color: _stationError != null
                ? AppColors.textError
                : AppColors.textTertiary,
          ),
        ),
        if (stations.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final station in stations)
                ChoiceChip(
                  // A station that is switched off keeps its dishes but prints
                  // nothing, so say so rather than looking identical.
                  label: Text(
                    station.isActive
                        ? station.name
                        : '${station.name} · ${l10n.printerDisabled}',
                  ),
                  selected: _selectedStationId == station.id,
                  onSelected: (_) => setState(() {
                    _selectedStationId = station.id;
                    _stationError = null;
                  }),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
      ],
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

  void _onAddExtraPressed() {
    try {
      final allModificators = context.read<MenuControlBloc>().state.extras;
      final productName = _nameEnController.text.trim().isNotEmpty
          ? _nameEnController.text.trim()
          : (_nameRuController.text.trim().isNotEmpty
                ? _nameRuController.text.trim()
                : (_nameTmController.text.trim().isNotEmpty
                      ? _nameTmController.text.trim()
                      : l10nOfRead(context).product));
      final productPrice = _priceController.text.trim();
      final imageUrl =
          _displayImageUrl != null && !_displayImageUrl!.startsWith('http')
          ? '${ApiConfig.baseUrl}$_displayImageUrl'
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
                    child: AddExtraDrawer(
                      productName: productName,
                      productPrice: productPrice,
                      productImageUrl: imageUrl,
                      initialSelected: List<Modificator>.from(
                        _editingModificators,
                      ),
                      allModificators: allModificators,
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
          SnackBar(content: Text(l10nOfRead(context).errorLabel(e.toString()))),
        );
      }
    }
  }

  /// Compact row when not editing: drag, image, name, divider, price, edit/delete/switch.
  Widget _buildCompactRow(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(color: AppColors.borderDefault, width: 1),
        ),
      ),
      child: Row(
        children: [
          if (context.watch<AuthProvider>().user?.canManageMenu ?? false)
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
                  )
          else
            const SizedBox(width: 8),
          const SizedBox(width: 8),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.backgroundDefault,
              borderRadius: BorderRadius.circular(12),
            ),
            child: widget.product?.imageUrl != null
                ? Padding(
                    padding: const EdgeInsets.all(6.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                        imageUrl:
                            '${ApiConfig.baseUrl}${widget.product!.imageUrl!}',
                        width: 48,
                        height: 48,
                        fit: BoxFit.contain,
                        placeholder: (_, __) => _buildPhotoMissing(),
                        errorWidget: (_, __, ___) => _buildPhotoMissing(),
                      ),
                    ),
                  )
                : _buildImagePlaceholder(),
          ),
          const SizedBox(width: 12),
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
                        style: AppStyle.b1Semibold,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      height: 16,
                      width: 1,
                      color: AppColors.borderDefault,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${widget.product?.price.toStringAsFixed(2) ?? ''} ${Money.currency}',
                      style: AppStyle.b1Semibold,
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children:
                      widget.product?.modificators
                          .map(
                            (e) => Container(
                              padding: const EdgeInsets.fromLTRB(8, 4, 6, 4),
                              decoration: BoxDecoration(
                                color: AppColors.backgroundDefault,
                                borderRadius: BorderRadius.circular(999),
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
              if (context.watch<AuthProvider>().user?.canManageMenu ??
                  false) ...[
                AppButton.secondary(
                  onPressed: () {
                    setState(() {
                      _isEditing = true;
                      _syncModificatorsFromProduct();
                      _syncCategoriesFromProduct();
                      _syncStationFromProduct();
                    });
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
                AppButton(
                  onPressed: _handleDelete,
                  text: l10nOf(context).delete,
                  style: AppStyle.b3Semibold.copyWith(
                    color: AppColors.textError,
                  ),
                  color: AppColors.backgroundErrorSoft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (context.watch<AuthProvider>().user?.canSetActive ?? false)
                DsSwitch(
                  value: widget.product?.isAvailable ?? true,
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
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Nothing has been uploaded yet, and tapping the slot opens the picker —
  /// so the slot asks for a photo rather than standing in for one.
  Widget _buildImagePlaceholder() {
    return Center(
      child: SvgPicture.asset(
        'assets/icons/CameraPlus.svg',
        height: 32,
        width: 32,
      ),
    );
  }

  /// A photo this dish does have, which has not arrived. A camera here would
  /// say there is none and invite a second upload over the first.
  Widget _buildPhotoMissing() => const Center(child: ZakazetMark());

  /// Minutes as typed, or null when the box is empty — which is how a wrong
  /// estimate gets cleared rather than frozen at its old value.
  int? get _prepMinutesOrNull {
    final text = _prepMinutesController.text.trim();
    if (text.isEmpty) return null;
    final parsed = int.tryParse(text);
    return parsed != null && parsed > 0 ? parsed : null;
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (xFile == null || !mounted) return;

    setState(() => _isUploadingImage = true);

    try {
      final result = await MenuControlApiService().uploadImage(
        folder: 'dishes',
        filePath: xFile.path,
      );

      if (!mounted) return;
      setState(() {
        _pendingImageId = result.id;
        _pendingImageUrl = result.imageUrl;
        _isUploadingImage = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingImage = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  /// The dish behind this row, when it is an existing one.
  MenuDish? get _dish {
    final uuid = MenuIdRegistry.instance.productUuidFor(
      widget.product?.id ?? -1,
    );
    return uuid == null ? null : MenuIdRegistry.instance.dishesById[uuid];
  }

  TextEditingController _ingredientsControllerForLang() {
    switch (LanguageProvider.instance.lang) {
      case 'tm':
        return _ingredientsTmController;
      case 'en':
        return _ingredientsEnController;
      default:
        return _ingredientsRuController;
    }
  }

  String? _trimmedOrNull(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;

    final nameTm = _nameTmController.text.trim();
    final nameRu = _nameRuController.text.trim();
    final nameEn = _nameEnController.text.trim();
    final price = double.tryParse(_priceController.text) ?? 0.0;

    if (nameTm.isEmpty && nameRu.isEmpty && nameEn.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).pleaseEnterName)),
      );
      return;
    }

    // Every dish prints somewhere; the server refuses one that does not, and
    // saying so under the chips beats a 400 in a snackbar.
    final stations = context.read<MenuControlBloc>().state.stations;
    if (stations.isNotEmpty && _selectedStationId == null) {
      setState(() => _stationError = l10nOfRead(context).pleaseSelectStation);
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
        variants: _buildVariants(),
      );

      setState(() => _isSaving = true);
      final bloc = context.read<MenuControlBloc>();
      bloc.add(
        MenuControlCreateProduct(
          product: newProduct,
          categoryId: widget.categoryId,
          imageId: _pendingImageId,
          ingredientsTm: _trimmedOrNull(_ingredientsTmController),
          ingredientsRu: _trimmedOrNull(_ingredientsRuController),
          ingredientsEn: _trimmedOrNull(_ingredientsEnController),
          kitchenStationId: _selectedStationId,
          setKitchenStation: _selectedStationId != null,
          prepMinutes: _prepMinutesOrNull,
          setPrepMinutes: true,
        ),
      );

      await bloc.stream.firstWhere((state) => !state.isCreating);
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _isEditing = false;
        _pendingImageUrl = null;
        _pendingImageId = null;
      });

      if (bloc.state.error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(bloc.state.error!)));
        return;
      }

      widget.onCancelCreate?.call();
      return;
    }

    if (widget.product == null) return;

    final updatedProduct = widget.product!.copyWith(
      name: primaryName,
      price: price,
      imageUrl: imageUrl,
      nameTm: nameTm.isEmpty ? null : nameTm,
      nameRu: nameRu.isEmpty ? null : nameRu,
      nameEn: nameEn.isEmpty ? null : nameEn,
      modificators: _editingModificators,
      variants: _buildVariants(),
    );

    setState(() => _isSaving = true);
    final bloc = context.read<MenuControlBloc>();
    bloc.add(
      MenuControlUpdateProduct(
        productId: widget.product!.id,
        product: updatedProduct,
        categoryId: widget.categoryId,
        imageId: _pendingImageId,
        categoryIds: _selectedCategoryIds.toList(),
        ingredientsTm: _trimmedOrNull(_ingredientsTmController),
        ingredientsRu: _trimmedOrNull(_ingredientsRuController),
        ingredientsEn: _trimmedOrNull(_ingredientsEnController),
        kitchenStationId: _selectedStationId,
        setKitchenStation: _selectedStationId != null,
        prepMinutes: _prepMinutesOrNull,
        setPrepMinutes: true,
      ),
    );

    await bloc.stream.firstWhere((state) => !state.isUpdating);
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (bloc.state.error == null) {
        _isEditing = false;
        _pendingImageUrl = null;
        _pendingImageId = null;
      }
    });

    if (bloc.state.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(bloc.state.error!)));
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
      _syncModificatorsFromProduct();
      _syncCategoriesFromProduct();
      _syncStationFromProduct();
      _stationError = null;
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

  Future<void> _handleRemoveFromCategory() async {
    if (widget.product == null || _isSaving) return;
    if (_selectedCategoryIds.length <= 1) return;
    if (!_selectedCategoryIds.contains(widget.categoryId)) return;

    final remaining = _selectedCategoryIds
        .where((id) => id != widget.categoryId)
        .toList();
    if (remaining.isEmpty) return;

    String categoryName = '';
    for (final category in context.read<MenuControlBloc>().state.categories) {
      if (category.id == widget.categoryId) {
        categoryName = category.getNameForLang(LanguageProvider.instance.lang);
        break;
      }
    }

    showConfirmDialog(
      context: context,
      title: 'Remove from category',
      message: categoryName.isEmpty
          ? 'Remove this dish from the current category?'
          : 'Remove this dish from "$categoryName"? It will remain in other categories.',
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: 'Remove',
      confirmIsDestructive: true,
      onConfirm: () async {
        if (!mounted) return;
        setState(() => _isSaving = true);
        final bloc = context.read<MenuControlBloc>();
        bloc.add(
          MenuControlUpdateProduct(
            productId: widget.product!.id,
            product: widget.product!,
            categoryId: widget.categoryId,
            categoryIds: remaining,
          ),
        );
        await bloc.stream.firstWhere((state) => !state.isUpdating);
        if (!mounted) return;
        setState(() {
          _isSaving = false;
          if (bloc.state.error == null) {
            _isEditing = false;
            _selectedCategoryIds = remaining.toSet();
          }
        });
        if (bloc.state.error != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(bloc.state.error!)));
        }
      },
    );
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

/// One row of the portions editor while it is being typed into.
///
/// A portion is not saved until it has a name, so a half-filled row is a
/// pair of controllers rather than a [DishVariant] with an empty name.
class _VariantDraft {
  _VariantDraft({
    String nameEn = '',
    String? nameRu,
    String? nameTm,
    double? priceDelta,
  }) : nameEn = TextEditingController(text: nameEn),
       nameRu = TextEditingController(text: nameRu ?? ''),
       nameTm = TextEditingController(text: nameTm ?? ''),
       priceDelta = TextEditingController(
         text: priceDelta == null || priceDelta == 0
             ? ''
             : priceDelta.toStringAsFixed(2),
       );

  final TextEditingController nameEn;
  final TextEditingController nameRu;
  final TextEditingController nameTm;
  final TextEditingController priceDelta;

  void dispose() {
    nameEn.dispose();
    nameRu.dispose();
    nameTm.dispose();
    priceDelta.dispose();
  }
}

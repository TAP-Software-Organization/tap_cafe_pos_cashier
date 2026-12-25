import 'package:cached_network_image/cached_network_image.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/config/api_config.dart';
import 'package:tap_console/l10n/app_l10n.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tap_console/services/menu_control_api_service.dart';
import 'package:tap_console/utils/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import 'slot_draft.dart';
import '../../../utils/money.dart';
import '../../../widgets/dish_photo_placeholder.dart';
import '../../../utils/photo_decode.dart';

class ComboEditor extends StatefulWidget {
  const ComboEditor({
    super.key,
    this.combo,
    this.isCreating = false,
    required this.categories,
    required this.dishes,
    this.onCancel,
    this.onSaved,
    this.onEditingChanged,
  });

  final MenuCombo? combo;
  final bool isCreating;
  final List<Category> categories;
  final List<MenuDish> dishes;
  final VoidCallback? onCancel;
  final VoidCallback? onSaved;

  /// Правка открылась или закрылась — вкладка по этому знает, что смена
  /// отбора слева унесла бы несохранённое.
  final ValueChanged<bool>? onEditingChanged;

  @override
  State<ComboEditor> createState() => ComboEditorState();
}

class ComboEditorState extends State<ComboEditor>
    with AutomaticKeepAliveClientMixin {
  /// Открытая правка переживает прокрутку списка: строку, ушедшую за край,
  /// список иначе разобрал бы вместе с набранным.
  @override
  bool get wantKeepAlive => _isEditing;

  bool get isEditing => _isEditing;
  bool _reportedEditing = false;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    updateKeepAlive();
    if (_isEditing != _reportedEditing && !widget.isCreating) {
      _reportedEditing = _isEditing;
      widget.onEditingChanged?.call(_isEditing);
    }
  }

  late final TextEditingController _nameTmController;
  late final TextEditingController _nameRuController;
  late final TextEditingController _nameEnController;
  late final TextEditingController _priceController;
  late Set<String> _selectedCategoryIds;
  late bool _isActive;
  // Читается ещё до своего initState: примесь спрашивает wantKeepAlive.
  late bool _isEditing = widget.isCreating;
  bool _isSaving = false;

  /// A photo picked in this session, waiting to be saved with the combo.
  String? _pendingImageId;
  String? _pendingImageUrl;
  bool _isUploadingImage = false;

  final List<SlotDraft> _slots = [];
  final List<String> _deletedSlotIds = [];

  @override
  void initState() {
    super.initState();
    final combo = widget.combo;
    _isEditing = widget.isCreating;
    _nameTmController = TextEditingController(text: combo?.nameTm ?? '');
    _nameRuController = TextEditingController(text: combo?.nameRu ?? '');
    _nameEnController = TextEditingController(text: combo?.nameEn ?? '');
    _priceController = TextEditingController(
      text: combo?.basePrice.toStringAsFixed(2) ?? '',
    );
    _isActive = combo?.isActive ?? true;
    _selectedCategoryIds = {...?combo?.categoryIds};
    if (widget.isCreating) {
      _slots.add(SlotDraft(nameEn: 'Main'));
    }
  }

  void _clearSlots() {
    for (final slot in _slots) {
      slot.dispose();
    }
    _slots.clear();
    _deletedSlotIds.clear();
  }

  void _loadSlotsFromCombo() {
    _clearSlots();
    final combo = widget.combo;
    if (combo == null) return;
    for (final slot in combo.slots) {
      _slots.add(
        SlotDraft(
          id: slot.id,
          nameTm: slot.nameTm ?? '',
          nameRu: slot.nameRu ?? '',
          nameEn: slot.nameEn ?? slot.name,
          dishIds: slot.options.map((option) => option.dishId).toList(),
        ),
      );
    }
  }

  void _startEditing() {
    setState(() {
      _isEditing = true;
      _loadSlotsFromCombo();
    });
  }

  void _cancelEditing() {
    if (widget.isCreating) {
      widget.onCancel?.call();
      return;
    }
    setState(() {
      _isEditing = false;
      _clearSlots();
      final combo = widget.combo;
      _nameTmController.text = combo?.nameTm ?? '';
      _nameRuController.text = combo?.nameRu ?? '';
      _nameEnController.text = combo?.nameEn ?? '';
      _priceController.text = combo?.basePrice.toStringAsFixed(2) ?? '';
      _isActive = combo?.isActive ?? true;
      _selectedCategoryIds = {...?combo?.categoryIds};
    });
  }

  @override
  void dispose() {
    _nameTmController.dispose();
    _nameRuController.dispose();
    _nameEnController.dispose();
    _priceController.dispose();
    _clearSlots();
    super.dispose();
  }

  String _dishName(String dishId) {
    final lang = LanguageProvider.instance.lang;
    for (final dish in widget.dishes) {
      if (dish.id != dishId) continue;
      switch (lang) {
        case 'tm':
          return (dish.nameTm?.trim().isNotEmpty == true)
              ? dish.nameTm!
              : dish.name;
        case 'ru':
          return (dish.nameRu?.trim().isNotEmpty == true)
              ? dish.nameRu!
              : dish.name;
        case 'en':
          return (dish.nameEn?.trim().isNotEmpty == true)
              ? dish.nameEn!
              : dish.name;
        default:
          return dish.name;
      }
    }
    return dishId;
  }

  String _comboDisplayName() {
    final combo = widget.combo;
    if (combo == null) return '';
    final lang = LanguageProvider.instance.lang;
    switch (lang) {
      case 'tm':
        return (combo.nameTm?.trim().isNotEmpty == true)
            ? combo.nameTm!
            : combo.name;
      case 'ru':
        return (combo.nameRu?.trim().isNotEmpty == true)
            ? combo.nameRu!
            : combo.name;
      case 'en':
        return (combo.nameEn?.trim().isNotEmpty == true)
            ? combo.nameEn!
            : combo.name;
      default:
        return combo.name;
    }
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

    final bloc = context.read<MenuControlBloc>();
    setState(() => _isSaving = true);

    if (widget.isCreating) {
      final slotsPayload = <Map<String, dynamic>>[];
      for (var i = 0; i < _slots.length; i++) {
        final slot = _slots[i];
        if (slot.dishIds.isEmpty) continue;
        slotsPayload.add(slot.toPayload(i));
      }

      if (slotsPayload.isEmpty) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10nOfRead(context).comboNeedsSlot)),
        );
        return;
      }

      bloc.add(
        MenuControlCreateCombo(
          nameTm: nameTm.isEmpty
              ? nameEn.isEmpty
                    ? nameRu
                    : nameEn
              : nameTm,
          nameRu: nameRu.isEmpty
              ? nameEn.isEmpty
                    ? nameTm
                    : nameEn
              : nameRu,
          nameEn: nameEn.isEmpty
              ? nameRu.isEmpty
                    ? nameTm
                    : nameRu
              : nameEn,
          basePrice: price,
          categoryIds: _selectedCategoryIds.toList(),
          slots: slotsPayload,
          imageId: _pendingImageId,
        ),
      );

      await bloc.stream.firstWhere((state) => !state.isCreating);
      if (!mounted) return;
      setState(() => _isSaving = false);

      if (bloc.state.error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(bloc.state.error!)));
        return;
      }

      widget.onSaved?.call();
      return;
    }

    final combo = widget.combo;
    if (combo == null) return;

    final slotsToCreate = <Map<String, dynamic>>[];
    final slotsToUpdate = <({String slotId, Map<String, dynamic> data})>[];

    for (var i = 0; i < _slots.length; i++) {
      final slot = _slots[i];
      if (slot.dishIds.isEmpty) continue;
      final payload = slot.toPayload(i);
      final slotId = slot.id;
      if (slotId == null || slotId.isEmpty) {
        slotsToCreate.add(payload);
      } else {
        slotsToUpdate.add((slotId: slotId, data: payload));
      }
    }

    bloc.add(
      MenuControlSaveComboEdit(
        comboId: combo.id,
        nameTm: nameTm.isEmpty
            ? nameEn.isEmpty
                  ? nameRu
                  : nameEn
            : nameTm,
        nameRu: nameRu.isEmpty
            ? nameEn.isEmpty
                  ? nameTm
                  : nameEn
            : nameRu,
        nameEn: nameEn.isEmpty
            ? nameRu.isEmpty
                  ? nameTm
                  : nameRu
            : nameEn,
        basePrice: price,
        isActive: _isActive,
        categoryIds: _selectedCategoryIds.toList(),
        imageId: _pendingImageId,
        slotsToCreate: slotsToCreate,
        slotsToUpdate: slotsToUpdate,
        slotIdsToDelete: List<String>.from(_deletedSlotIds),
      ),
    );

    await bloc.stream.firstWhere((state) => !state.isUpdating);
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (bloc.state.error == null) {
        _isEditing = false;
        _clearSlots();
      }
    });

    if (bloc.state.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(bloc.state.error!)));
    }
  }

  Future<void> _pickDishesForSlot(int slotIndex) async {
    final selected = {..._slots[slotIndex].dishIds};
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(l10nOfRead(ctx).comboSelectDishes),
              content: SizedBox(
                width: 420,
                height: 420,
                child: widget.dishes.isEmpty
                    ? Center(child: Text(l10nOfRead(ctx).comboNoDishes))
                    : ListView.builder(
                        itemCount: widget.dishes.length,
                        itemBuilder: (_, index) {
                          final dish = widget.dishes[index];
                          final checked = selected.contains(dish.id);
                          return CheckboxListTile(
                            value: checked,
                            title: Text(_dishName(dish.id)),
                            subtitle: Text(Money.format(dish.price)),
                            onChanged: (value) {
                              setDialogState(() {
                                if (value == true) {
                                  selected.add(dish.id);
                                } else {
                                  selected.remove(dish.id);
                                }
                              });
                            },
                          );
                        },
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l10nOfRead(ctx).cancel),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, selected),
                  child: Text(l10nOfRead(ctx).save),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;
    setState(() {
      _slots[slotIndex].dishIds = result.toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 66),
      padding: EdgeInsets.symmetric(
        horizontal: 6,
        vertical: _isEditing ? 12 : 8,
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.hair, width: 1)),
      ),
      child: _isEditing ? _buildEditor() : _buildCollapsed(),
    );
  }

  /// Строка макета GlassMenu: фото, название и серым — из чего комбо
  /// собрано, цена, выключатель «в продаже», таблетка «Изменить».
  Widget _buildCollapsed() {
    final combo = widget.combo!;
    final slotsSummary = combo.slots
        .map((slot) {
          final optionNames = slot.options
              .map((option) {
                if (option.dish != null) {
                  return option.displayName(LanguageProvider.instance.lang);
                }
                return _dishName(option.dishId);
              })
              .join(', ');
          final slotName = slot.nameEn?.trim().isNotEmpty == true
              ? slot.nameEn!
              : slot.name;
          return '$slotName: $optionNames';
        })
        .join(' · ');

    final canManageMenu =
        context.watch<AuthProvider>().user?.canManageMenu ?? false;
    final canSetActive =
        context.watch<AuthProvider>().user?.canSetActive ?? false;
    final url = combo.imageUrl;

    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.chip),
          child: Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.photoTop, AppColors.photoBottom],
              ),
            ),
            child: url == null
                ? null
                : CachedNetworkImage(
                    imageUrl: '${ApiConfig.baseUrl}$url',
                    memCacheWidth: photoDecodeWidth(context, 48),
                    fit: BoxFit.cover,
                    placeholder: (_, _) =>
                        const Center(child: ZakazetMark(size: 20)),
                    errorWidget: (_, _, _) =>
                        const Center(child: ZakazetMark(size: 20)),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _comboDisplayName(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppStyle.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: combo.isActive ? AppColors.ink : AppColors.ink2,
                ),
              ),
              if (slotsSummary.isNotEmpty)
                Text(
                  slotsSummary,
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
        const SizedBox(width: 10),
        Text(
          Money.format(combo.basePrice),
          maxLines: 1,
          softWrap: false,
          style: AppStyle.sum.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: combo.isActive ? AppColors.ink : AppColors.ink2,
          ),
        ),
        if (canSetActive) ...[
          const SizedBox(width: 14),
          DsSwitch(
            value: combo.isActive,
            onChanged: (value) async {
              final bloc = context.read<MenuControlBloc>();
              bloc.add(
                MenuControlSetComboActive(comboId: combo.id, isActive: value),
              );
              await bloc.stream.firstWhere((state) => !state.isUpdating);
              if (!mounted) return;
              if (bloc.state.error != null) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(bloc.state.error!)));
              }
            },
          ),
        ],
        if (canManageMenu) ...[
          const SizedBox(width: 12),
          GlassRowEditPill(
            label: l10nOf(context).edit,
            onPressed: _startEditing,
          ),
        ],
        const SizedBox(width: 6),
      ],
    );
  }

  /// The combo's picture, and the way to replace it.
  ///
  /// A combo is sold from a card exactly like a dish, so a combo without a
  /// photo reads as a broken dish on the guest's tablet.
  Widget _buildPhotoPicker() {
    final url = _pendingImageUrl ?? widget.combo?.imageUrl;

    return GestureDetector(
      onTap: _isUploadingImage ? null : _pickAndUploadImage,
      child: Container(
        width: 64,
        height: 64,
        clipBehavior: Clip.antiAlias,
        // Пустое фото — серый градиент, как у блюд: без рамки и белого поля.
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.photoTop, AppColors.photoBottom],
          ),
          borderRadius: BorderRadius.circular(AppRadius.r12),
        ),
        child: _isUploadingImage
            ? const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : url == null
            ? const Center(
                child: GlassGlyph(
                  GlassIcons.plus,
                  size: 22,
                  color: AppColors.ink3,
                ),
              )
            // The box hands back a path, not an address — `/images/combos/…`.
            // Without the server in front of it every combo that has a photo
            // showed a broken-image icon here, which read as a lost upload.
            : CachedNetworkImage(
                imageUrl: '${ApiConfig.baseUrl}$url',
                memCacheWidth: photoDecodeWidth(context, 160),
                fit: BoxFit.cover,
                placeholder: (_, _) =>
                    const Center(child: ZakazetMark(size: 24)),
                errorWidget: (_, _, _) =>
                    const Center(child: ZakazetMark(size: 24)),
              ),
      ),
    );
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
        folder: 'combos',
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

  Widget _buildEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPhotoPicker(),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameTmController,
                          decoration: _inputDecoration(
                            l10nOf(context).turkmenName,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _nameRuController,
                          decoration: _inputDecoration(
                            l10nOf(context).russianName,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _nameEnController,
                          decoration: _inputDecoration(
                            l10nOf(context).englishName,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            SizedBox(
              width: 160,
              child: TextField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}$')),
                ],
                decoration: _inputDecoration('0.00').copyWith(
                  suffixIcon: Padding(
                    padding: const EdgeInsets.only(right: 12, top: 12),
                    child: Text(Money.currency, style: AppStyle.b2Medium),
                  ),
                ),
              ),
            ),
            if (!widget.isCreating) ...[
              const SizedBox(width: 16),
              Text(l10nOf(context).comboActive, style: AppStyle.b2Medium),
              const SizedBox(width: 8),
              DsSwitch(
                value: _isActive,
                onChanged: (value) => setState(() => _isActive = value),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Text(l10nOf(context).comboCategories, style: AppStyle.b2Medium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: widget.categories.map((category) {
            final uuid = MenuIdRegistry.instance.categoryIds.uuidFor(
              category.id,
            );
            if (uuid == null) return const SizedBox.shrink();
            final selected = _selectedCategoryIds.contains(uuid);
            return DsTagChip(
              label: category.getNameForLang(LanguageProvider.instance.lang),
              selected: selected,
              onTap: () {
                setState(() {
                  if (selected) {
                    _selectedCategoryIds.remove(uuid);
                  } else {
                    _selectedCategoryIds.add(uuid);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text(l10nOf(context).comboSlots, style: AppStyle.b2Medium),
            const Spacer(),
            GlassPill(
              label: l10nOf(context).comboAddSlot,
              icon: Icons.add,
              tone: GlassPillTone.strong,
              height: AppLayout.touchMin,
              horizontalPadding: AppSpace.g6,
              blur: false,
              onPressed: () {
                setState(() => _slots.add(SlotDraft()));
              },
            ),
          ],
        ),
        for (var i = 0; i < _slots.length; i++) _buildSlotEditor(i),
        const SizedBox(height: 16),
        Row(
          children: [
            // Чёрная, не красная: красным на экране остаётся одна плитка справа.
            GlassPill(
              label: widget.isCreating
                  ? l10nOf(context).addCombo
                  : l10nOf(context).save,
              tone: GlassPillTone.selected,
              height: AppLayout.control,
              blur: false,
              onPressed: _isSaving ? null : _handleSave,
            ),
            const SizedBox(width: 8),
            GlassPill(
              label: l10nOf(context).cancel,
              tone: GlassPillTone.strong,
              height: AppLayout.control,
              blur: false,
              onPressed: _cancelEditing,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSlotEditor(int index) {
    final slot = _slots[index];
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l10nOf(context).comboSlotN(index + 1),
                style: AppStyle.b2Semibold,
              ),
              const Spacer(),
              if (_slots.length > 1 || !widget.isCreating)
                IconButton(
                  onPressed: () {
                    setState(() {
                      final removed = _slots.removeAt(index);
                      final slotId = removed.id;
                      if (slotId != null && slotId.isNotEmpty) {
                        _deletedSlotIds.add(slotId);
                      }
                      removed.dispose();
                    });
                  },
                  icon: const GlassGlyph.of(Icons.delete_outline, size: 20),
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: slot.nameTmController,
                  decoration: _inputDecoration('TM'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: slot.nameRuController,
                  decoration: _inputDecoration('RU'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: slot.nameEnController,
                  decoration: _inputDecoration('EN'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final dishId in slot.dishIds)
                Chip(
                  label: Text(_dishName(dishId)),
                  onDeleted: () {
                    setState(() => slot.dishIds.remove(dishId));
                  },
                ),
              ActionChip(
                label: Text(l10nOf(context).comboAddDishes),
                onPressed: () => _pickDishesForSlot(index),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppStyle.b2Medium.copyWith(color: AppColors.textDisabled),
      fillColor: AppColors.solid,
      filled: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.borderSubtle),
      ),
    );
  }
}

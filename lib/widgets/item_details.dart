import 'package:baytown_admin/config/api_config.dart';
import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/models/cart_combo_slot_selection.dart';
import 'package:baytown_admin/models/menu_combo.dart';
import 'package:baytown_admin/models/menu_combo_option.dart';
import 'package:baytown_admin/models/menu_combo_slot.dart';
import 'package:baytown_admin/models/menu_extra.dart';
import 'package:baytown_admin/models/models.dart';
import 'package:baytown_admin/models/modificator.dart';
import 'package:baytown_admin/models/product.dart';
import 'package:baytown_admin/providers/auth_provider.dart';
import 'package:baytown_admin/providers/language_provider.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/menu_id_registry.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/buttons.dart';
import 'package:baytown_admin/widgets/placeholder_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import '../utils/money.dart';
import '../utils/tokens.dart';

class ItemDetails extends StatefulWidget {
  final Product product;
  final void Function(
    int quantity,
    List<int> modificatorIds,
    List<CartComboSlotSelection> comboSlotSelections,
  )
  onAddToCart;

  const ItemDetails({
    super.key,
    required this.product,
    required this.onAddToCart,
  });

  @override
  State<ItemDetails> createState() => _ItemDetailsState();
}

class _ItemDetailsState extends State<ItemDetails> {
  int _quantity = 1;
  final Set<int> _selectedModificatorIds = {};

  /// slotId → selected dishId
  final Map<String, String> _selectedDishBySlot = {};

  /// slotId → selected extra UUIDs for that slot's dish
  final Map<String, Set<String>> _selectedExtrasBySlot = {};

  MenuCombo? get _combo =>
      MenuIdRegistry.instance.comboForProductId(widget.product.id);

  List<MenuComboSlot> get _slots {
    final slots = [...(_combo?.slots ?? const <MenuComboSlot>[])];
    slots.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return slots;
  }

  @override
  void initState() {
    super.initState();
    _applyDefaultSlotSelections();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Registry may populate after first frame; ensure defaults once slots exist.
    if (_selectedDishBySlot.isEmpty && _slots.isNotEmpty) {
      _applyDefaultSlotSelections();
    }
  }

  void _applyDefaultSlotSelections() {
    _selectedDishBySlot.clear();
    _selectedExtrasBySlot.clear();
    for (final slot in _slots) {
      if (slot.options.isEmpty) continue;
      final defaults = slot.options.where((o) => o.isDefault).toList();
      final option = defaults.isNotEmpty ? defaults.first : slot.options.first;
      _selectedDishBySlot[slot.id] = option.dishId;
      _selectedExtrasBySlot[slot.id] = {};
    }
  }

  double get _comboDeltas {
    final ids = MenuIdRegistry.instance;
    var total = 0.0;
    for (final slot in _slots) {
      final dishId = _selectedDishBySlot[slot.id];
      if (dishId == null) continue;
      final option = slot.options.where((o) => o.dishId == dishId);
      if (option.isEmpty) continue;
      total += option.first.priceDelta;
      for (final extraId
          in _selectedExtrasBySlot[slot.id] ?? const <String>{}) {
        total += ids.extraPriceDelta(extraId);
      }
    }
    return total;
  }

  double get _totalPrice {
    final basePrice = widget.product.price;
    final modificatorsPrice = widget.product
        .getSelectedModificators(_selectedModificatorIds.toList())
        .fold(0.0, (sum, m) => sum + m.price);
    return (basePrice + modificatorsPrice + _comboDeltas) * _quantity;
  }

  void _incrementQuantity() => setState(() => _quantity++);

  void _decrementQuantity() {
    if (_quantity > 1) setState(() => _quantity--);
  }

  void _toggleModificator(int id) {
    setState(() {
      if (_selectedModificatorIds.contains(id)) {
        _selectedModificatorIds.remove(id);
      } else {
        _selectedModificatorIds.add(id);
      }
    });
  }

  void _selectSlotOption(String slotId, String dishId) {
    setState(() {
      _selectedDishBySlot[slotId] = dishId;
      _selectedExtrasBySlot[slotId] = {};
    });
  }

  void _toggleSlotExtra(String slotId, String extraId, {String? dishId}) {
    setState(() {
      if (dishId != null && _selectedDishBySlot[slotId] != dishId) {
        _selectedDishBySlot[slotId] = dishId;
        _selectedExtrasBySlot[slotId] = {extraId};
        return;
      }
      final set = _selectedExtrasBySlot.putIfAbsent(slotId, () => {});
      if (set.contains(extraId)) {
        set.remove(extraId);
      } else {
        set.add(extraId);
      }
    });
  }

  List<CartComboSlotSelection> _buildComboSelections() {
    final ids = MenuIdRegistry.instance;
    final selections = <CartComboSlotSelection>[];
    for (final slot in _slots) {
      final dishId = _selectedDishBySlot[slot.id];
      if (dishId == null) continue;
      final option = slot.options.where((o) => o.dishId == dishId);
      if (option.isEmpty) continue;
      final extraIds =
          (_selectedExtrasBySlot[slot.id] ?? const <String>{}).toList()..sort();
      final extrasDelta = extraIds.fold<double>(
        0,
        (sum, id) => sum + ids.extraPriceDelta(id),
      );
      selections.add(
        CartComboSlotSelection(
          comboSlotId: slot.id,
          dishId: dishId,
          priceDelta: option.first.priceDelta,
          extraIds: extraIds,
          extrasPriceDelta: extrasDelta,
        ),
      );
    }
    selections.sort((a, b) => a.comboSlotId.compareTo(b.comboSlotId));
    return selections;
  }

  void _handleAddToCart() {
    widget.onAddToCart(
      _quantity,
      _selectedModificatorIds.toList()..sort(),
      _buildComboSelections(),
    );
  }

  String _slotName(MenuComboSlot slot, String lang) {
    switch (lang) {
      case 'tm':
        return (slot.nameTm?.trim().isNotEmpty == true)
            ? slot.nameTm!
            : slot.name;
      case 'ru':
        return (slot.nameRu?.trim().isNotEmpty == true)
            ? slot.nameRu!
            : slot.name;
      case 'en':
        return (slot.nameEn?.trim().isNotEmpty == true)
            ? slot.nameEn!
            : slot.name;
      default:
        return slot.name;
    }
  }

  String _extraName(MenuExtra extra, String lang) {
    switch (lang) {
      case 'tm':
        return (extra.nameTm?.trim().isNotEmpty == true)
            ? extra.nameTm!
            : extra.name;
      case 'ru':
        return (extra.nameRu?.trim().isNotEmpty == true)
            ? extra.nameRu!
            : extra.name;
      case 'en':
        return (extra.nameEn?.trim().isNotEmpty == true)
            ? extra.nameEn!
            : extra.name;
      default:
        return extra.name;
    }
  }

  String _optionDishName(MenuComboOption option, String lang) {
    final fromOption = option.displayName(lang);
    if (fromOption != option.dishId) return fromOption;
    return MenuIdRegistry.instance.dishDisplayName(option.dishId, lang);
  }

  /// Prefer nested catalog extras; fall back to the dish registry (category
  /// payload) when the combo option dish omits extras.
  List<MenuExtra> _extrasForOption(MenuComboOption option) {
    final nested = option.activeExtras;
    if (nested.isNotEmpty) return nested;
    return MenuIdRegistry.instance.extrasForDish(option.dishId);
  }

  Widget _extraRow({
    required String name,
    required double price,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        height: 56,
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.borderDefault, width: 1),
          ),
        ),
        child: Row(
          children: [
            Expanded(child: Text(name, style: AppStyle.b2Medium)),
            Text(
              Money.addition(price),
              style: AppStyle.b2Medium.copyWith(color: AppColors.textTertiary),
            ),
            const SizedBox(width: 14),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.backgroundSuccess
                    : AppColors.backgroundTertiary,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderDefault, width: 1),
              ),
              child: isSelected
                  ? const Icon(Icons.check, size: 16, color: AppColors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.instance.lang;
    final slots = _slots;
    final canAddToCart =
        context.watch<AuthProvider>().user?.canCreateOrders ?? false;

    return SizedBox(
      width: 420,
      height: double.infinity,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(
                    height: 160,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                      child: Row(
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.backgroundDefault,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Center(
                              child: CachedNetworkImage(
                                imageUrl:
                                    widget.product.imageUrl != null &&
                                        widget.product.imageUrl!.isNotEmpty
                                    ? '${ApiConfig.baseUrl}${widget.product.imageUrl}'
                                    : '',
                                fit: BoxFit.contain,
                                placeholder: (context, url) =>
                                    const PlaceholderImage(),
                                errorWidget: (context, error, stackTrace) =>
                                    const PlaceholderImage(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.product.getNameForLang(lang),
                                    style: AppStyle.b1Semibold,
                                  ),
                                  Text(
                                    Money.format(widget.product.price),
                                    style: AppStyle.b1Semibold.copyWith(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const Spacer(),
                                  Row(
                                    children: [
                                      BistroButton(
                                        width: 54,
                                        height: 36,
                                        onPressed: _decrementQuantity,
                                        color: AppColors.backgroundSecondary,
                                        textColor: AppColors.textBlack,
                                        fontWeight: FontWeight.w600,
                                        padding: EdgeInsets.zero,
                                        child: SvgPicture.asset(
                                          'assets/icons/Minus.svg',
                                          width: 16,
                                          height: 16,
                                        ),
                                      ),
                                      Expanded(
                                        child: Container(
                                          height: 36,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                AppColors.backgroundSecondary,
                                            borderRadius: BorderRadius.circular(
                                              40,
                                            ),
                                          ),
                                          child: Center(
                                            child: Text(
                                              '$_quantity',
                                              style: AppStyle.b2Semibold,
                                            ),
                                          ),
                                        ),
                                      ),
                                      BistroButton(
                                        height: 36,
                                        width: 54,
                                        onPressed: _incrementQuantity,
                                        color: AppColors.backgroundSecondary,
                                        textColor: AppColors.textBlack,
                                        fontWeight: FontWeight.w600,
                                        padding: EdgeInsets.zero,
                                        child: SvgPicture.asset(
                                          'assets/icons/Plus.svg',
                                          width: 16,
                                          height: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.product.modificators.isNotEmpty)
                    ...widget.product.modificators.map(
                      (mod) => _extraRow(
                        name: mod.getNameForLang(lang),
                        price: mod.price,
                        isSelected: _selectedModificatorIds.contains(mod.id),
                        onTap: () => _toggleModificator(mod.id),
                      ),
                    ),
                  if (slots.isNotEmpty)
                    for (final slot in slots) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: AppColors.borderDefault,
                              width: 1,
                            ),
                          ),
                        ),
                        child: Text(
                          _slotName(slot, lang),
                          style: AppStyle.b2Semibold,
                        ),
                      ),
                      ...(() {
                        final options = [...slot.options]
                          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
                        final widgets = <Widget>[];
                        for (final option in options) {
                          final isSelected =
                              _selectedDishBySlot[slot.id] == option.dishId;
                          final dishName = _optionDishName(option, lang);
                          final deltaLabel = option.priceDelta == 0
                              ? null
                              : Money.addition(option.priceDelta);
                          widgets.add(
                            InkWell(
                              onTap: () =>
                                  _selectSlotOption(slot.id, option.dishId),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                height: 56,
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: AppColors.borderDefault,
                                      width: 1,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        dishName,
                                        style: AppStyle.b2Medium,
                                      ),
                                    ),
                                    if (deltaLabel != null)
                                      Text(
                                        deltaLabel,
                                        style: AppStyle.b2Medium.copyWith(
                                          color: AppColors.textTertiary,
                                        ),
                                      ),
                                    const SizedBox(width: 14),
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? AppColors.backgroundSuccess
                                            : AppColors.backgroundTertiary,
                                        border: Border.all(
                                          color: AppColors.borderDefault,
                                          width: 1,
                                        ),
                                      ),
                                      child: isSelected
                                          ? const Icon(
                                              Icons.check,
                                              size: 14,
                                              color: AppColors.white,
                                            )
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                          // Extras for this dish option (from nested payload or registry).
                          for (final extra in _extrasForOption(option)) {
                            final extraSelected =
                                isSelected &&
                                (_selectedExtrasBySlot[slot.id] ??
                                        const <String>{})
                                    .contains(extra.id);
                            widgets.add(
                              Padding(
                                padding: const EdgeInsets.only(left: 16),
                                child: _extraRow(
                                  name: _extraName(extra, lang),
                                  price: extra.priceDelta,
                                  isSelected: extraSelected,
                                  onTap: () => _toggleSlotExtra(
                                    slot.id,
                                    extra.id,
                                    dishId: option.dishId,
                                  ),
                                ),
                              ),
                            );
                          }
                        }
                        return widgets;
                      })(),
                    ],
                  Container(
                    width: double.infinity,
                    height: 1,
                    color: AppColors.borderDefault,
                  ),
                ],
              ),
            ),
          ),
          if (canAddToCart)
            Container(
              height: 141,
              padding: const EdgeInsets.all(20),
              color: AppColors.white,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.backgroundDefault,
                      borderRadius: BorderRadius.circular(AppRadius.r12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(l10nOf(context).total, style: AppStyle.b1Medium),
                        Text(
                          Money.format(_totalPrice),
                          style: AppStyle.b1Semibold,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 9),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: BistroButton.primary(
                      onPressed: _handleAddToCart,
                      text: l10nOf(context).addToCart,
                      style: AppStyle.b1Semibold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:tap_console/l10n/app_l10n.dart';
import 'package:tap_console/models/cart_combo_slot_selection.dart';
import 'package:tap_console/models/menu_combo.dart';
import 'package:tap_console/models/menu_combo_option.dart';
import 'package:tap_console/models/menu_combo_slot.dart';
import 'package:tap_console/models/menu_dish.dart';
import 'package:tap_console/models/menu_extra.dart';
import 'package:tap_console/models/dish_composition.dart';
import 'package:tap_console/models/dish_variant.dart';
import 'package:tap_console/models/modificator.dart';
import 'package:tap_console/models/product.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/utils/tokens.dart';
import 'package:tap_console/widgets/buttons.dart';
import 'package:tap_console/config/api_config.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/services/menu_control_api_service.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../utils/money.dart';
import 'dish_photo_placeholder.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import '../utils/photo_decode.dart';

class ItemDetails extends StatefulWidget {
  final Product product;
  final void Function(
    int quantity,
    List<int> modificatorIds,
    List<CartComboSlotSelection> comboSlotSelections,
    String? variantId,
  )
  onAddToCart;

  /// How to shut the sheet. Asked for rather than done here, because the
  /// sheet is a `Scaffold.drawer` at the till: a drawer is not a route, so
  /// popping the navigator from inside it pops nothing and the close button
  /// does nothing at all. Only the Scaffold that owns it can close it.
  final VoidCallback onClose;

  /// Откуда взять состав блюда. Не задан — с бокса, `GET
  /// /menu/dishes/:id/composition`; тесты подставляют свой.
  final Future<List<DishCompositionItem>> Function(
    String dishId,
    String? variantId,
  )?
  loadComposition;

  const ItemDetails({
    super.key,
    required this.product,
    required this.onAddToCart,
    required this.onClose,
    this.loadComposition,
  });

  @override
  State<ItemDetails> createState() => _ItemDetailsState();
}

class _ItemDetailsState extends State<ItemDetails> {
  int _quantity = 1;
  final Set<int> _selectedModificatorIds = {};

  /// Which portion the guest asked for.
  ///
  /// Starts on the first size the cafe arranged, so the drawer opens with a
  /// price on it. Safe to preselect now that the plus on a dish with sizes
  /// opens this drawer rather than adding: the sizes are always put in
  /// front of the cashier before anything is sold.
  String? _selectedVariantId;

  /// slotId → selected dishId
  final Map<String, String> _selectedDishBySlot = {};

  /// slotId → selected extra UUIDs for that slot's dish
  final Map<String, Set<String>> _selectedExtrasBySlot = {};

  /// The one slot whose alternatives are on screen, if any. One at a time:
  /// every slot expanded at once is the list of radio buttons this replaced.
  String? _swapOpenSlotId;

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
    // Ordered by the cafe's own sortOrder, so "first" is the one they put
    // first — usually the small one.
    if (widget.product.variants.isNotEmpty) {
      _selectedVariantId = widget.product.variants.first.id;
    }
    _loadComposition();
  }

  /// Состав по техкарте, по порции: ключ — id порции, '' для блюда без них.
  /// Живёт, пока открыт лист: вернулся к уже виденной порции — без запроса.
  final Map<String, List<DishCompositionItem>> _composition = {};
  final Set<String> _compositionAsked = {};

  /// Что сейчас на экране. Держит прошлую порцию, пока грузится новая, чтобы
  /// блок не мигал при каждом нажатии на размер.
  List<DishCompositionItem> _shownComposition = const [];

  Future<void> _loadComposition() async {
    if (_combo != null) return;
    final dishId = MenuIdRegistry.instance.productUuidFor(widget.product.id);
    if (dishId == null) return;
    final variantId = _selectedVariantId;
    final key = variantId ?? '';
    final cached = _composition[key];
    if (cached != null) {
      setState(() => _shownComposition = cached);
      return;
    }
    if (!_compositionAsked.add(key)) return;

    List<DishCompositionItem> items;
    try {
      final load =
          widget.loadComposition ??
          (id, variant) => MenuControlApiService().fetchDishComposition(
            id,
            variantId: variant,
          );
      items = await load(dishId, variantId);
    } catch (_) {
      // Старый бокс, нет сети, нет права — состава просто нет. Кассиру это
      // не ошибка: блюдо продаётся и без него.
      items = const [];
    }
    if (!mounted) return;
    setState(() {
      _composition[key] = items;
      if ((_selectedVariantId ?? '') == key) _shownComposition = items;
    });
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
    // The discounted price when there is one — same rule as the basket.
    final basePrice = widget.product.promoPrice ?? widget.product.price;
    final modificatorsPrice = widget.product
        .getSelectedModificators(_selectedModificatorIds.toList())
        .fold(0.0, (sum, m) => sum + m.price);
    final portion = widget.product.variantDelta(_selectedVariantId);
    return (basePrice + modificatorsPrice + _comboDeltas + portion) * _quantity;
  }

  /// A dish sold in sizes cannot go on the order without one. The backend
  /// refuses it too; this is so the cashier meets the rule before the error.
  bool get _portionChosen =>
      widget.product.variants.isEmpty || _selectedVariantId != null;

  void _incrementQuantity() {
    setState(() => _quantity++);
  }

  void _decrementQuantity() {
    if (_quantity > 1) {
      setState(() => _quantity--);
    }
  }

  void _selectVariant(String id) {
    setState(() => _selectedVariantId = id);
    _loadComposition();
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
    if (!_portionChosen) return;
    widget.onAddToCart(
      _quantity,
      _selectedModificatorIds.toList()..sort(),
      _buildComboSelections(),
      _selectedVariantId,
    );
    showToast();
  }

  bool _isToastVisible = false;
  Timer? _toastTimer;

  /// Held and cancelled rather than fired and forgotten: adding a dish closes
  /// the sheet, and a live timer kept the disposed state object alive behind
  /// it for another two seconds.
  void showToast() {
    _toastTimer?.cancel();
    setState(() => _isToastVisible = true);
    _toastTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _isToastVisible = false);
    });
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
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

  /// What is in the dish, in the tablet's language.
  ///
  /// Read off the catalog rather than the cart product: `Product` is the
  /// basket's shape and carries a price and modifiers, not the kitchen's copy.
  String? _ingredients(String lang) {
    final uuid = MenuIdRegistry.instance.productUuidFor(widget.product.id);
    if (uuid == null) return null;
    final text = MenuIdRegistry.instance.dishesById[uuid]?.ingredientsForLang(
      lang,
    );
    return (text == null || text.trim().isEmpty) ? null : text.trim();
  }

  /// A slot the guest may change, rather than one that simply comes with the
  /// combo. Shown as "Заменить" instead of a list of radio buttons: a combo
  /// with four slots of three options each filled the sheet with choices
  /// nobody had asked to make.
  bool _isSwappable(MenuComboSlot slot) => slot.options.length > 1;

  MenuComboOption? _chosenOption(MenuComboSlot slot) {
    final dishId = _selectedDishBySlot[slot.id];
    if (dishId == null) return null;
    for (final option in slot.options) {
      if (option.dishId == dishId) return option;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.instance.lang;
    final slots = _slots;
    final isCombo = slots.isNotEmpty;
    final l10n = l10nOf(context);
    final extras = widget.product.modificators;
    // A waiter or a manager may open a dish to read what is in it without
    // being able to put it on an order.
    final canAddToCart =
        context.watch<AuthProvider>().user?.canCreateOrders ?? false;

    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Hero(
              product: widget.product,
              ingredients: _ingredients(lang),
              // A combo carries a slot per dish underneath, so its photo
              // gives 100px back to the list.
              height: isCombo ? 260 : 360,
              comboSlots: isCombo ? slots.length : 0,
              onClose: widget.onClose,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  if (!isCombo && widget.product.variants.isNotEmpty) ...[
                    _SectionLabel(l10n.portionLabel),
                    for (final variant in widget.product.variants)
                      _SwapRow(
                        name: variant.getNameForLang(lang),
                        priceDelta: variant.priceDelta,
                        isSelected: _selectedVariantId == variant.id,
                        onTap: () => _selectVariant(variant.id),
                        indented: false,
                      ),
                  ],
                  // Из чего блюдо — названия без граммовки. Пустой ответ или
                  // старый бокс без этого адреса — блока нет вовсе.
                  if (!isCombo && _shownComposition.isNotEmpty) ...[
                    _SectionLabel(l10n.dishComposition),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                      child: Text(
                        _shownComposition
                            .map((item) => item.nameForLang(lang))
                            .where((name) => name.isNotEmpty)
                            .join(', '),
                        style: AppStyle.paraSm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                  if (!isCombo && extras.isNotEmpty) ...[
                    _SectionLabel(l10n.addOnsLabel),
                    for (final mod in extras)
                      _ExtraRow(
                        name: mod.getNameForLang(lang),
                        price: mod.price,
                        isSelected: _selectedModificatorIds.contains(mod.id),
                        onTap: () => _toggleModificator(mod.id),
                      ),
                  ],
                  for (var i = 0; i < slots.length; i++)
                    ..._buildSlot(context, slots[i], i, slots.length, lang),
                ],
              ),
            ),
            if (canAddToCart)
              _Footer(
                quantity: _quantity,
                total: _totalPrice,
                // Only a combo explains itself: its price is made of parts,
                // and the saving against the same dishes bought singly is the
                // whole reason to take it.
                comboBase: isCombo
                    ? (widget.product.promoPrice ?? widget.product.price)
                    : null,
                addOns: isCombo ? _comboExtrasTotal : 0,
                saving: isCombo && widget.product.promoPrice != null
                    ? widget.product.price - widget.product.promoPrice!
                    : null,
                onDecrement: _decrementQuantity,
                onIncrement: _incrementQuantity,
                onAdd: _portionChosen ? _handleAddToCart : null,
                disabledHint: _portionChosen ? null : l10n.portionRequired,
              ),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 110,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _isToastVisible ? 1 : 0,
              duration: const Duration(milliseconds: 100),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundSuccessSoft,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    l10n.addedToCart,
                    style: AppStyle.b2Medium.copyWith(
                      color: AppColors.textSuccess,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// What the chosen extras add across every slot of a combo.
  double get _comboExtrasTotal {
    final ids = MenuIdRegistry.instance;
    var total = 0.0;
    for (final slot in _slots) {
      for (final extraId
          in _selectedExtrasBySlot[slot.id] ?? const <String>{}) {
        total += ids.extraPriceDelta(extraId);
      }
    }
    return total;
  }

  /// One dish of a combo: what it is, whether it can be swapped, and its own
  /// extras indented underneath so a tick is never ambiguous.
  List<Widget> _buildSlot(
    BuildContext context,
    MenuComboSlot slot,
    int index,
    int total,
    String lang,
  ) {
    final l10n = l10nOf(context);
    final chosen = _chosenOption(slot);
    final swappable = _isSwappable(slot);
    final expanded = _swapOpenSlotId == slot.id;
    final picked = _selectedExtrasBySlot[slot.id] ?? const <String>{};

    return [
      Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.borderDefault)),
        ),
        child: Row(
          children: [
            _SlotThumb(option: chosen),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    chosen?.displayName(lang) ?? _slotName(slot, lang),
                    style: AppStyle.b1Semibold.copyWith(
                      color: AppColors.textPrimary,
                      height: 22 / 16,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    swappable
                        ? l10n.comboSlotChoice(
                            index + 1,
                            total,
                            _slotName(slot, lang),
                          )
                        : l10n.comboSlotIncluded(index + 1, total),
                    style: AppStyle.b3Medium.copyWith(
                      color: AppColors.textFaint,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (swappable) ...[
              const SizedBox(width: 10),
              AppPressable(
                onPressed: () =>
                    setState(() => _swapOpenSlotId = expanded ? null : slot.id),
                borderRadius: BorderRadius.circular(AppRadius.r10),
                child: Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: expanded
                        ? AppColors.backgroundSecondary
                        : AppColors.white,
                    borderRadius: BorderRadius.circular(AppRadius.r10),
                    border: Border.all(color: AppColors.borderDefault),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      l10n.comboSwap,
                      style: AppStyle.b3Semibold.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      // The alternatives, only while the guest asked for them.
      if (expanded)
        for (final option in _sortedOptions(slot))
          _SwapRow(
            name: option.displayName(lang),
            priceDelta: option.priceDelta,
            isSelected: option.dishId == _selectedDishBySlot[slot.id],
            onTap: () {
              _selectSlotOption(slot.id, option.dishId);
              setState(() => _swapOpenSlotId = null);
            },
          ),
      if (chosen != null)
        for (final extra in chosen.activeExtras)
          _ExtraRow(
            name: _extraName(extra, lang),
            price: extra.priceDelta,
            isSelected: picked.contains(extra.id),
            indented: true,
            onTap: () =>
                _toggleSlotExtra(slot.id, extra.id, dishId: chosen.dishId),
          ),
    ];
  }

  List<MenuComboOption> _sortedOptions(MenuComboSlot slot) {
    final options = [...slot.options];
    options.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return options;
  }
}

/// The dish at the size it deserves: the photo fills the top of the sheet and
/// the name, what is in it and the price ride on the photo itself.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.product,
    required this.ingredients,
    required this.height,
    required this.comboSlots,
    required this.onClose,
  });

  final Product product;
  final String? ingredients;
  final double height;

  /// Above zero when this is a combo, and how many dishes are in it.
  final int comboSlots;

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final url = product.imageUrl;
    final promo = product.promoPrice;

    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (url != null && url.isNotEmpty)
            CachedNetworkImage(
              imageUrl: '${ApiConfig.baseUrl}$url',
              memCacheWidth: photoDecodeWidth(context, 400),
              fit: BoxFit.cover,
              placeholder: (_, _) => const DishPhotoPlaceholder(markSize: 64),
              errorWidget: (_, _, _) =>
                  const DishPhotoPlaceholder(markSize: 64),
            )
          else
            const DishPhotoPlaceholder(markSize: 64),
          // Without it white text on a pale dish is unreadable, and the
          // gradient has to start well above the text to not look like a bar.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                stops: [0, 0.46, 0.7],
                colors: [
                  Color(0xB8000000),
                  Color(0x1F000000),
                  Color(0x00000000),
                ],
              ),
            ),
          ),
          Positioned(
            top: 16,
            right: 16,
            child: AppPressable(
              onPressed: onClose,
              borderRadius: BorderRadius.circular(AppRadius.full),
              child: Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: const GlassGlyph.of(
                  Icons.close,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          if (comboSlots > 0)
            Positioned(
              top: 16,
              left: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.accentBrand,
                  borderRadius: BorderRadius.circular(AppRadius.r8),
                ),
                child: Text(
                  l10n.comboOfDishes(comboSlots),
                  style: AppStyle.b3Semibold.copyWith(color: AppColors.white),
                ),
              ),
            ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 18,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        product.getNameForLang(LanguageProvider.instance.lang),
                        style: AppStyle.h3Semibold.copyWith(
                          color: AppColors.white,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (ingredients != null)
                        Text(
                          ingredients!,
                          style: AppStyle.b2Medium.copyWith(
                            color: AppColors.white.withValues(alpha: 0.82),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (promo != null)
                      Text(
                        Money.amount(product.price),
                        style: AppStyle.b3Medium.copyWith(
                          color: AppColors.white.withValues(alpha: 0.66),
                          decoration: TextDecoration.lineThrough,
                          decorationColor: AppColors.white.withValues(
                            alpha: 0.66,
                          ),
                        ),
                      ),
                    Text(
                      Money.format(promo ?? product.price),
                      style: AppStyle.h4Semibold.copyWith(
                        color: AppColors.white,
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
}

/// A tracked-out uppercase label over a list of extras.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
    child: Text(
      text.toUpperCase(),
      style: AppStyle.b3Semibold.copyWith(
        color: AppColors.textFaint,
        letterSpacing: 12 * 0.06,
      ),
    ),
  );
}

/// One extra, on or off.
class _ExtraRow extends StatelessWidget {
  const _ExtraRow({
    required this.name,
    required this.price,
    required this.isSelected,
    required this.onTap,
    this.indented = false,
  });

  final String name;
  final double price;
  final bool isSelected;
  final VoidCallback onTap;

  /// Combo extras sit past the thumbnail of the dish they belong to.
  final bool indented;

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onPressed: onTap,
      borderRadius: BorderRadius.zero,
      child: Container(
        height: 52,
        padding: EdgeInsets.only(left: indented ? 80 : 20, right: 20),
        decoration: BoxDecoration(
          // Tinting an indented row would fight the group it belongs to, and
          // the tick is enough that close to its dish.
          color: isSelected && !indented ? AppColors.soft : Colors.transparent,
          border: indented
              ? null
              : const Border(top: BorderSide(color: AppColors.borderDefault)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: AppStyle.b2Medium.copyWith(color: AppColors.textPrimary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              Money.addition(price),
              style: AppStyle.b2Medium.copyWith(color: AppColors.textTertiary),
            ),
            const SizedBox(width: 12),
            _Tick(on: isSelected),
          ],
        ),
      ),
    );
  }
}

/// One choice in a radio list: an alternative for a combo slot while the swap
/// list is open, or one of a dish's portions. Indented under the dish it
/// belongs to for the first, flush left for the second.
class _SwapRow extends StatelessWidget {
  const _SwapRow({
    required this.name,
    required this.priceDelta,
    required this.isSelected,
    required this.onTap,
    this.indented = true,
  });

  final String name;
  final double priceDelta;
  final bool isSelected;
  final VoidCallback onTap;
  final bool indented;

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onPressed: onTap,
      borderRadius: BorderRadius.zero,
      child: Container(
        height: 52,
        padding: EdgeInsets.only(left: indented ? 80 : 20, right: 20),
        color: isSelected ? AppColors.soft : Colors.transparent,
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: AppStyle.b2Medium.copyWith(color: AppColors.textPrimary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (priceDelta != 0) ...[
              const SizedBox(width: 12),
              Text(
                Money.addition(priceDelta),
                style: AppStyle.b2Medium.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ],
            const SizedBox(width: 12),
            GlassGlyph.of(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 22,
              color: isSelected ? AppColors.ink : AppColors.borderStrong,
            ),
          ],
        ),
      ),
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) => Container(
    height: 24,
    width: 24,
    decoration: BoxDecoration(
      color: on ? AppColors.backgroundSuccess : AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.r8),
      border: Border.all(
        color: on ? AppColors.backgroundSuccess : AppColors.borderStrong,
      ),
    ),
    child: on
        ? const GlassGlyph.of(Icons.check, size: 14, color: AppColors.white)
        : null,
  );
}

/// The thumbnail of whichever dish currently fills a combo slot.
class _SlotThumb extends StatelessWidget {
  const _SlotThumb({required this.option});

  final MenuComboOption? option;

  @override
  Widget build(BuildContext context) {
    final url = option?.dish?.imageUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.r12),
      child: SizedBox(
        height: 48,
        width: 48,
        child: url != null && url.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: '${ApiConfig.baseUrl}$url',
                memCacheWidth: photoDecodeWidth(context, 48),
                fit: BoxFit.cover,
                placeholder: (_, _) => const DishPhotoPlaceholder(markSize: 20),
                errorWidget: (_, _, _) =>
                    const DishPhotoPlaceholder(markSize: 20),
              )
            : const DishPhotoPlaceholder(markSize: 20),
      ),
    );
  }
}

/// Quantity and the running total, on the button that acts on them.
///
/// There is deliberately no separate "Итого" row: it only pushed the action
/// off the fold on a combo with a long list of extras.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.quantity,
    required this.total,
    required this.comboBase,
    required this.addOns,
    required this.saving,
    required this.onDecrement,
    required this.onIncrement,
    required this.onAdd,
    this.disabledHint,
  });

  final int quantity;
  final double total;

  /// Non-null only for a combo, whose price is worth breaking down.
  final double? comboBase;
  final double addOns;
  final double? saving;

  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  /// Null while the dish still needs a choice — a size. The button goes flat
  /// and says what is missing rather than letting the till send a line the
  /// backend will refuse.
  final VoidCallback? onAdd;

  /// What is missing, shown in place of the price while [onAdd] is null.
  final String? disabledHint;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final base = comboBase;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.borderDefault)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (base != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    addOns > 0
                        ? l10n.comboPriceWithExtras(
                            Money.amount(base),
                            Money.amount(addOns),
                          )
                        : l10n.comboPrice(Money.amount(base)),
                    style: AppStyle.b3Medium.copyWith(
                      color: AppColors.textTertiary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (saving != null) ...[
                  const SizedBox(width: 10),
                  Text(
                    l10n.comboSaving(Money.format(saving!)),
                    style: AppStyle.b3Semibold.copyWith(
                      color: AppColors.success800,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: AppColors.backgroundSecondary,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StepButton(icon: Icons.remove, onTap: onDecrement),
                    // No `alignment:` — inside a Row that wraps the child in
                    // an Align, which takes every pixel the row has and leaves
                    // the button beside it nothing.
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 38),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '$quantity',
                          textAlign: TextAlign.center,
                          style: AppStyle.b1Semibold.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    _StepButton(icon: Icons.add, onTap: onIncrement),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppPressable(
                  onPressed: onAdd,
                  borderRadius: BorderRadius.circular(AppRadius.r14),
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: onAdd == null
                          ? AppColors.borderStrong
                          : AppColors.accentBrand,
                      borderRadius: BorderRadius.circular(AppRadius.r14),
                    ),
                    child: Row(
                      // Centred as a pair. Left-aligned, the words and the
                      // figure sat against the edge of a button wide enough
                      // to look like a mistake.
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // The label gives way, never the figure — «Добавить в
                        // корзину» next to a four-digit total is wider than
                        // the button in Russian.
                        Flexible(
                          child: Text(
                            disabledHint ?? l10n.addToCartShort,
                            style: AppStyle.b1Semibold.copyWith(
                              color: AppColors.textOnBrand,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (disabledHint == null) ...[
                          const SizedBox(width: 12),
                          Text(
                            Money.format(total),
                            style: AppStyle.b1Semibold.copyWith(
                              color: AppColors.textOnBrand,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressable(
    onPressed: onTap,
    borderRadius: BorderRadius.circular(AppRadius.full),
    child: Container(
      height: 44,
      width: 48,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: GlassGlyph.of(icon, size: 16, color: AppColors.textPrimary),
    ),
  );
}

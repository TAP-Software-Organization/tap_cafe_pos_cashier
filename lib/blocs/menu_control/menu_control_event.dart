import 'package:equatable/equatable.dart';
import '../../models/models.dart';

abstract class MenuControlEvent extends Equatable {
  const MenuControlEvent();

  @override
  List<Object?> get props => [];
}

/// Fetch all categories for management
class MenuControlFetchCategories extends MenuControlEvent {
  const MenuControlFetchCategories();
}

/// Спросить фудкост блюд (Расул, 17 дек 2026). Шлёт только экран, где у
/// смотрящего есть права на склад.
class MenuControlFetchFoodCosts extends MenuControlEvent {
  const MenuControlFetchFoodCosts();
}

/// Fetch all extras (modificators) for management
class MenuControlFetchExtras extends MenuControlEvent {
  const MenuControlFetchExtras();
}

/// Fetch all combos for management
class MenuControlFetchCombos extends MenuControlEvent {
  const MenuControlFetchCombos();
}

/// Create a combo with full slot/option tree.
class MenuControlCreateCombo extends MenuControlEvent {
  final String nameTm;
  final String nameRu;
  final String nameEn;
  final double basePrice;
  final List<String> categoryIds;
  final List<Map<String, dynamic>> slots;

  /// The photo, already uploaded. A combo is sold from a card like any dish,
  /// and a card with no picture reads as a missing dish.
  final String? imageId;

  const MenuControlCreateCombo({
    required this.nameTm,
    required this.nameRu,
    required this.nameEn,
    required this.basePrice,
    required this.categoryIds,
    required this.slots,
    this.imageId,
  });

  @override
  List<Object?> get props => [
    nameTm,
    nameRu,
    nameEn,
    basePrice,
    categoryIds,
    slots,
    imageId,
  ];
}

/// Update combo top-level fields (slots managed separately on backend).
class MenuControlUpdateCombo extends MenuControlEvent {
  final String comboId;
  final String nameTm;
  final String nameRu;
  final String nameEn;
  final double basePrice;
  final bool isActive;
  final List<String> categoryIds;

  /// A freshly uploaded photo. Null leaves whatever the combo already has.
  final String? imageId;

  const MenuControlUpdateCombo({
    required this.comboId,
    required this.nameTm,
    required this.nameRu,
    required this.nameEn,
    required this.basePrice,
    required this.isActive,
    required this.categoryIds,
    this.imageId,
  });

  @override
  List<Object?> get props => [
    comboId,
    nameTm,
    nameRu,
    nameEn,
    basePrice,
    isActive,
    categoryIds,
  ];
}

/// Save combo top-level fields and sync slots (create/update/delete).
class MenuControlSaveComboEdit extends MenuControlEvent {
  final String comboId;
  final String nameTm;
  final String nameRu;
  final String nameEn;
  final double basePrice;
  final bool isActive;
  final List<String> categoryIds;
  final List<Map<String, dynamic>> slotsToCreate;
  final List<({String slotId, Map<String, dynamic> data})> slotsToUpdate;
  final List<String> slotIdsToDelete;

  /// A freshly uploaded photo. Null leaves the combo's current one.
  final String? imageId;

  const MenuControlSaveComboEdit({
    required this.comboId,
    required this.nameTm,
    required this.nameRu,
    required this.nameEn,
    required this.basePrice,
    required this.isActive,
    required this.categoryIds,
    required this.slotsToCreate,
    required this.slotsToUpdate,
    required this.slotIdsToDelete,
    this.imageId,
  });

  @override
  List<Object?> get props => [
    comboId,
    nameTm,
    nameRu,
    nameEn,
    basePrice,
    isActive,
    categoryIds,
    slotsToCreate,
    slotsToUpdate,
    slotIdsToDelete,
    imageId,
  ];
}

/// Create a new extra (modificator).
class MenuControlCreateExtra extends MenuControlEvent {
  final String nameTm;
  final String nameRu;
  final String nameEn;
  final double priceDelta;

  /// Что одна порция снимает с полки. Там, где филиал ведёт склад, коробка
  /// без этого дополнение не заведёт: шот сиропа и кусок сыра списываются
  /// так же, как блюдо (Расул, 21 дек 2026).
  final List<Map<String, Object?>> recipe;

  const MenuControlCreateExtra({
    required this.nameTm,
    required this.nameRu,
    required this.nameEn,
    required this.priceDelta,
    this.recipe = const [],
  });

  @override
  List<Object?> get props => [nameTm, nameRu, nameEn, priceDelta, recipe];
}

/// Update an existing extra (modificator).
class MenuControlUpdateExtra extends MenuControlEvent {
  final int extraId;
  final String nameTm;
  final String nameRu;
  final String nameEn;
  final double priceDelta;
  final bool isActive;

  const MenuControlUpdateExtra({
    required this.extraId,
    required this.nameTm,
    required this.nameRu,
    required this.nameEn,
    required this.priceDelta,
    required this.isActive,
  });

  @override
  List<Object?> get props => [
    extraId,
    nameTm,
    nameRu,
    nameEn,
    priceDelta,
    isActive,
  ];
}

/// Create a new dish in a category.
class MenuControlCreateProduct extends MenuControlEvent {
  final Product product;
  final int categoryId;
  final String? imageId;

  /// Free-text ingredient list per language. Kept off [Product] because that
  /// model is the menu grid's, and the grid has no use for it.
  final String? ingredientsTm;
  final String? ingredientsRu;
  final String? ingredientsEn;

  /// Where the dish prints. Null means it is not routed anywhere, which is a
  /// real choice — so [setKitchenStation] says whether the field was decided
  /// at all, and null is only applied when it was.
  final String? kitchenStationId;
  final bool setKitchenStation;

  /// More stations the whole line prints at (card #176). Null leaves the
  /// field out of the request — what a box from before #176 needs, since it
  /// refuses a key it does not know.
  final List<String>? extraStationIds;

  /// How long the kitchen needs, in whole minutes. Null means untimed, which
  /// is a real choice and not an omission — so [setPrepMinutes] says whether
  /// the field was decided at all, the same way routing does above.
  final int? prepMinutes;
  final bool setPrepMinutes;

  /// What one of these takes off the shelf. The box refuses a new dish
  /// without it, so this is not optional in practice — it is a list here
  /// only because the same event shape serves the edit path.
  final List<Map<String, Object?>> recipe;

  const MenuControlCreateProduct({
    required this.product,
    required this.categoryId,
    this.imageId,
    this.ingredientsTm,
    this.ingredientsRu,
    this.ingredientsEn,
    this.kitchenStationId,
    this.setKitchenStation = false,
    this.extraStationIds,
    this.prepMinutes,
    this.setPrepMinutes = false,
    this.recipe = const [],
  });

  @override
  List<Object?> get props => [
    product,
    categoryId,
    imageId,
    ingredientsTm,
    ingredientsRu,
    ingredientsEn,
    kitchenStationId,
    setKitchenStation,
    extraStationIds,
    prepMinutes,
    setPrepMinutes,
    recipe,
  ];
}

/// Update an existing dish.
class MenuControlUpdateProduct extends MenuControlEvent {
  final int productId;
  final Product product;
  final int categoryId;
  final String? imageId;

  /// Local category int ids. When null, existing dish categories are kept.
  final List<int>? categoryIds;

  /// See [MenuControlCreateProduct.ingredientsRu].
  final String? ingredientsTm;
  final String? ingredientsRu;
  final String? ingredientsEn;

  /// See [MenuControlCreateProduct.kitchenStationId].
  final String? kitchenStationId;
  final bool setKitchenStation;

  /// More stations the whole line prints at (card #176). Null leaves the
  /// field out of the request — what a box from before #176 needs, since it
  /// refuses a key it does not know.
  final List<String>? extraStationIds;

  /// How long the kitchen needs, in whole minutes. Null means untimed, which
  /// is a real choice and not an omission — so [setPrepMinutes] says whether
  /// the field was decided at all, the same way routing does above.
  final int? prepMinutes;
  final bool setPrepMinutes;

  const MenuControlUpdateProduct({
    required this.productId,
    required this.product,
    required this.categoryId,
    this.imageId,
    this.categoryIds,
    this.ingredientsTm,
    this.ingredientsRu,
    this.ingredientsEn,
    this.kitchenStationId,
    this.setKitchenStation = false,
    this.extraStationIds,
    this.prepMinutes,
    this.setPrepMinutes = false,
  });

  @override
  List<Object?> get props => [
    productId,
    product,
    categoryId,
    imageId,
    categoryIds,
    kitchenStationId,
    setKitchenStation,
    extraStationIds,
    prepMinutes,
    setPrepMinutes,
  ];
}

/// Delete a product
class MenuControlDeleteProduct extends MenuControlEvent {
  final int productId;

  const MenuControlDeleteProduct(this.productId);

  @override
  List<Object?> get props => [productId];
}

/// Toggle product availability
class MenuControlToggleAvailability extends MenuControlEvent {
  final int productId;
  final bool isAvailable;

  const MenuControlToggleAvailability({
    required this.productId,
    required this.isAvailable,
  });

  @override
  List<Object?> get props => [productId, isAvailable];
}

/// Refresh products list
class MenuControlRefresh extends MenuControlEvent {
  const MenuControlRefresh();
}

/// Search products
class MenuControlSearchProducts extends MenuControlEvent {
  final String query;

  const MenuControlSearchProducts(this.query);

  @override
  List<Object?> get props => [query];
}

/// Filter products by category
class MenuControlFilterByCategory extends MenuControlEvent {
  final int? categoryId;

  const MenuControlFilterByCategory(this.categoryId);

  @override
  List<Object?> get props => [categoryId];
}

/// Filter products by availability
class MenuControlFilterByAvailability extends MenuControlEvent {
  final bool? isAvailable;

  const MenuControlFilterByAvailability(this.isAvailable);

  @override
  List<Object?> get props => [isAvailable];
}

/// Reorder products within a category
class MenuControlReorderProducts extends MenuControlEvent {
  final int categoryId;
  final int oldIndex;
  final int newIndex;

  const MenuControlReorderProducts({
    required this.categoryId,
    required this.oldIndex,
    required this.newIndex,
  });

  @override
  List<Object?> get props => [categoryId, oldIndex, newIndex];
}

/// Add a new category (local, editable).
/// New categories use id -1 until saved via API.
class MenuControlAddCategory extends MenuControlEvent {
  const MenuControlAddCategory();
}

/// Put a category into a folder, or take it back out to the top level.
///
/// A folder is just a category with categories inside it, so this event is
/// the whole of «make a folder»: point one category at another and the first
/// becomes a folder. [parentCategoryId] of null takes it out again.
class MenuControlSetCategoryParent extends MenuControlEvent {
  final int categoryId;
  final int? parentCategoryId;

  const MenuControlSetCategoryParent({
    required this.categoryId,
    required this.parentCategoryId,
  });

  @override
  List<Object?> get props => [categoryId, parentCategoryId];
}

/// Update category names (while editing). All three languages.
class MenuControlUpdateCategoryName extends MenuControlEvent {
  final int categoryId;
  final String nameTm;
  final String nameRu;
  final String nameEn;

  const MenuControlUpdateCategoryName({
    required this.categoryId,
    required this.nameTm,
    required this.nameRu,
    required this.nameEn,
  });

  @override
  List<Object?> get props => [categoryId, nameTm, nameRu, nameEn];
}

/// Cancel editing a category. If categoryId is -1 (new), removes it from the list.
class MenuControlCancelEditCategory extends MenuControlEvent {
  final int categoryId;

  const MenuControlCancelEditCategory(this.categoryId);

  @override
  List<Object?> get props => [categoryId];
}

/// Start editing an existing category (show name field).
class MenuControlStartEditingCategory extends MenuControlEvent {
  final int categoryId;

  const MenuControlStartEditingCategory(this.categoryId);

  @override
  List<Object?> get props => [categoryId];
}

/// Reorder categories.
class MenuControlReorderCategories extends MenuControlEvent {
  final int oldIndex;
  final int newIndex;

  const MenuControlReorderCategories({
    required this.oldIndex,
    required this.newIndex,
  });

  @override
  List<Object?> get props => [oldIndex, newIndex];
}

/// Delete a category.
class MenuControlDeleteCategory extends MenuControlEvent {
  final int categoryId;

  /// Человек видел, что внутри, и подтвердил. Без этого бокс непустую не
  /// удалит: ответит, что в ней что-то появилось.
  final bool withContents;

  const MenuControlDeleteCategory(this.categoryId, {this.withContents = false});

  @override
  List<Object?> get props => [categoryId, withContents];
}

/// Toggle category availability.
class MenuControlToggleCategoryAvailability extends MenuControlEvent {
  final int categoryId;
  final bool isAvailable;

  const MenuControlToggleCategoryAvailability({
    required this.categoryId,
    required this.isAvailable,
  });

  @override
  List<Object?> get props => [categoryId, isAvailable];
}

class MenuControlSetComboActive extends MenuControlEvent {
  final String comboId;
  final bool isActive;

  const MenuControlSetComboActive({
    required this.comboId,
    required this.isActive,
  });

  @override
  List<Object?> get props => [comboId, isActive];
}

/// Link existing dishes into a category (keeps current links).
class MenuControlAddDishesToCategory extends MenuControlEvent {
  final int categoryId;
  final List<int> productIds;

  const MenuControlAddDishesToCategory({
    required this.categoryId,
    required this.productIds,
  });

  @override
  List<Object?> get props => [categoryId, productIds];
}

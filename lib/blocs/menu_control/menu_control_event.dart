import 'package:equatable/equatable.dart';
import '../../models/models.dart';

abstract class MenuControlEvent extends Equatable {
  const MenuControlEvent();

  @override
  List<Object?> get props => [];
}

/// Fetch all products for management
class MenuControlFetchCategories extends MenuControlEvent {
  const MenuControlFetchCategories();
}

/// Create a new product
class MenuControlCreateProduct extends MenuControlEvent {
  final Product product;
  final int categoryId;
  final int? imageId;

  const MenuControlCreateProduct({
    required this.product,
    required this.categoryId,
    this.imageId,
  });

  @override
  List<Object?> get props => [product, categoryId, imageId];
}

/// Update an existing product
class MenuControlUpdateProduct extends MenuControlEvent {
  final int productId;
  final Product product;
  final int? imageId;

  const MenuControlUpdateProduct({
    required this.productId,
    required this.product,
    this.imageId,
  });

  @override
  List<Object?> get props => [productId, product, imageId];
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

  const MenuControlDeleteCategory(this.categoryId);

  @override
  List<Object?> get props => [categoryId];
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
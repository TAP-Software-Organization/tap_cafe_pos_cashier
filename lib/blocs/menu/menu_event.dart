import 'package:equatable/equatable.dart';

abstract class MenuEvent extends Equatable {
  const MenuEvent();

  @override
  List<Object?> get props => [];
}

/// Fetch all products
class MenuFetchProducts extends MenuEvent {
  const MenuFetchProducts();
}

/// Filter products by category
class MenuFilterByCategory extends MenuEvent {
  final int? categoryId;

  const MenuFilterByCategory(this.categoryId);

  @override
  List<Object?> get props => [categoryId];
}

/// Search products by name
class MenuSearchProducts extends MenuEvent {
  final String query;

  const MenuSearchProducts(this.query);

  @override
  List<Object?> get props => [query];
}

/// Refresh products list
class MenuRefresh extends MenuEvent {
  const MenuRefresh();
}

/// Load categories from products
class MenuLoadCategories extends MenuEvent {
  const MenuLoadCategories();
}


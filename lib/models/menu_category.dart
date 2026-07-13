import 'menu_dish.dart';

/// Category returned by the public menu catalog
/// (`GET /public/menu/catalog`), with its dishes nested inline.
class MenuCategory {
  const MenuCategory({
    required this.id,
    required this.branchId,
    required this.name,
    this.parentCategoryId,
    this.imageId,
    this.sortOrder = 0,
    this.isActive = true,
    this.dishes = const [],
  });

  final String id;
  final String branchId;
  final String? parentCategoryId;
  final String? imageId;
  final String name;
  final int sortOrder;
  final bool isActive;
  final List<MenuDish> dishes;

  factory MenuCategory.fromJson(Map<String, dynamic> json) {
    final dishesJson = json['dishes'] as List<dynamic>? ?? const [];
    return MenuCategory(
      id: json['id'] as String,
      branchId: json['branchId'] as String,
      parentCategoryId: json['parentCategoryId'] as String?,
      imageId: json['imageId'] as String?,
      name: (json['name'] as String?) ?? '',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      isActive: (json['isActive'] as bool?) ?? true,
      dishes: dishesJson
          .map((e) => MenuDish.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

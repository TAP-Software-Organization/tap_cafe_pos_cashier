import 'menu_extra.dart';

/// Dish returned by the public menu catalog (`GET /public/menu/catalog`),
/// nested inside its [MenuCategory].
class MenuDish {
  const MenuDish({
    required this.id,
    required this.branchId,
    required this.categoryId,
    required this.name,
    required this.price,
    this.imageId,
    this.kitchenStationId,
    this.description,
    this.isActive = true,
    this.isNew = false,
    this.isComboOnly = false,
    this.isStoplisted = false,
    this.stoplistedAt,
    this.extras = const [],
  });

  final String id;
  final String branchId;
  final String categoryId;
  final String? imageId;
  final String? kitchenStationId;
  final String name;
  final String? description;
  final double price;
  final bool isActive;
  final bool isNew;
  final bool isComboOnly;
  final bool isStoplisted;
  final DateTime? stoplistedAt;
  final List<MenuExtra> extras;

  factory MenuDish.fromJson(Map<String, dynamic> json) {
    final extrasJson = json['extras'] as List<dynamic>? ?? const [];
    return MenuDish(
      id: json['id'] as String,
      branchId: json['branchId'] as String,
      categoryId: json['categoryId'] as String,
      imageId: json['imageId'] as String?,
      kitchenStationId: json['kitchenStationId'] as String?,
      name: (json['name'] as String?) ?? '',
      description: json['description'] as String?,
      price: _parsePrice(json['price']),
      isActive: (json['isActive'] as bool?) ?? true,
      isNew: (json['isNew'] as bool?) ?? false,
      isComboOnly: (json['isComboOnly'] as bool?) ?? false,
      isStoplisted: (json['isStoplisted'] as bool?) ?? false,
      stoplistedAt: json['stoplistedAt'] != null
          ? DateTime.tryParse(json['stoplistedAt'] as String)
          : null,
      extras: extrasJson
          .map((e) => MenuExtra.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static double _parsePrice(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}

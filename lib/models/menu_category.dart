import 'localized_strings.dart';
import 'promo_badge.dart';
import 'menu_combo.dart';
import 'menu_dish.dart';

/// Category returned by the public menu catalog
/// (`GET /public/menu/catalog`), with its dishes (and optionally combos)
/// nested inline.
/// The id given to dishes that belong to no category. The server sends this
/// bucket as a category with no id of its own.
const String uncategorizedCategoryId = 'uncategorized';

class MenuCategory {
  const MenuCategory({
    required this.id,
    required this.branchId,
    required this.name,
    this.parentCategoryId,
    this.imageId,
    this.imageUrl,
    this.nameTm,
    this.nameRu,
    this.nameEn,
    this.sortOrder = 0,
    this.isActive = true,
    this.dishes = const [],
    this.combos = const [],
    this.promotions = const [],
  });

  final String id;
  final String branchId;
  final String? parentCategoryId;
  final String? imageId;
  final String? imageUrl;
  final String name;
  final String? nameTm;
  final String? nameRu;
  final String? nameEn;
  final int sortOrder;
  final bool isActive;
  final List<MenuDish> dishes;
  final List<MenuCombo> combos;

  /// What is on offer across the whole section — for the pill on the tab.
  /// The catalog has always carried it; this app used to drop it on the
  /// floor, so a category on promotion looked like any other.
  final List<PromoBadge> promotions;

  factory MenuCategory.fromJson(Map<String, dynamic> json) {
    final localized = LocalizedStrings.fromJson(json);
    final dishesJson = json['dishes'] as List<dynamic>? ?? const [];
    final combosJson = json['combos'] as List<dynamic>? ?? const [];
    return MenuCategory(
      // The server sends the "uncategorized" bucket without one. A hard cast
      // here threw, and one throw lost the whole catalog — every category and
      // every dish — rather than the single row that was odd.
      id: (json['id'] as String?) ?? uncategorizedCategoryId,
      branchId: json['branchId'] as String,
      parentCategoryId: json['parentCategoryId'] as String?,
      imageId: json['imageId'] as String?,
      imageUrl: json['imageUrl'] as String?,
      name: localized.name,
      nameTm: localized.nameTm,
      nameRu: localized.nameRu,
      nameEn: localized.nameEn,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      isActive: (json['isActive'] as bool?) ?? true,
      dishes: dishesJson
          .map((e) => MenuDish.fromJson(e as Map<String, dynamic>))
          .toList(),
      combos: combosJson
          .map((e) => MenuCombo.fromJson(e as Map<String, dynamic>))
          .toList(),
      promotions: ((json['promotions'] as List<dynamic>?) ?? const [])
          .map((e) => PromoBadge.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

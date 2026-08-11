import 'menu_category.dart';
import 'menu_combo.dart';
import 'menu_promotion.dart';

/// Top-level response of the public menu catalog
/// (`GET /public/menu/catalog`): categories (with nested dishes + combos),
/// plus all currently-active promotions for a dedicated "Promotions" tab.
class MenuCatalog {
  const MenuCatalog({
    this.categories = const [],
    this.combos = const [],
    this.promotions = const [],
  });

  final List<MenuCategory> categories;
  final List<MenuCombo> combos;
  final List<MenuPromotion> promotions;

  factory MenuCatalog.fromJson(Map<String, dynamic> json) {
    final categoriesJson = json['categories'] as List<dynamic>? ?? const [];
    final combosJson = json['combos'] as List<dynamic>? ?? const [];
    final promotionsJson = json['promotions'] as List<dynamic>? ?? const [];
    return MenuCatalog(
      categories: categoriesJson
          .map((e) => MenuCategory.fromJson(e as Map<String, dynamic>))
          .toList(),
      combos: combosJson
          .map((e) => MenuCombo.fromJson(e as Map<String, dynamic>))
          .toList(),
      promotions: promotionsJson
          .map((e) => MenuPromotion.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

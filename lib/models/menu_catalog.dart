import 'menu_category.dart';
import 'menu_combo.dart';

/// Top-level response of the public menu catalog
/// (`GET /public/menu/catalog`): categories (with nested dishes) and combos.
class MenuCatalog {
  const MenuCatalog({this.categories = const [], this.combos = const []});

  final List<MenuCategory> categories;
  final List<MenuCombo> combos;

  factory MenuCatalog.fromJson(Map<String, dynamic> json) {
    final categoriesJson = json['categories'] as List<dynamic>? ?? const [];
    final combosJson = json['combos'] as List<dynamic>? ?? const [];
    return MenuCatalog(
      categories: categoriesJson
          .map((e) => MenuCategory.fromJson(e as Map<String, dynamic>))
          .toList(),
      combos: combosJson
          .map((e) => MenuCombo.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

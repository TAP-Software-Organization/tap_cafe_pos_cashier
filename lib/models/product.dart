import 'package:freezed_annotation/freezed_annotation.dart';

import 'promo_badge.dart';

import 'modificator.dart';

part 'product.freezed.dart';
part 'product.g.dart';

@freezed
class Product with _$Product {
  const factory Product({
    required int id,
    required String name,
    required double price,
    String? imageUrl,
    @Default(true) bool isAvailable,
    String? nameTm,
    String? nameRu,
    String? nameEn,
    @Default([]) List<Modificator> modificators,
    // Display-only promo pricing from the catalog (null when no item-level
    // discount is active right now). Original price stays in [price].
    double? promoPrice,
    int? promoDiscountPercent,
    /// What the photo says about the offer — the kind of promotion and its
    /// own number. Null when nothing applies right now.
    PromoBadge? badge,
    /// A buy-x-get-y this dish counts towards. Changes no price.
    PromoBadge? offer,
  }) = _Product;

  factory Product.fromJson(Map<String, dynamic> json) =>
      _$ProductFromJson(json);
}

extension ProductNames on Product {
  /// Display name for the given lang (tm, ru, en). Falls back to name if localized missing.
  String getNameForLang(String lang) {
    switch (lang) {
      case 'tm':
        return nameTm?.trim().isNotEmpty == true ? nameTm! : name;
      case 'ru':
        return nameRu?.trim().isNotEmpty == true ? nameRu! : name;
      case 'en':
        return nameEn?.trim().isNotEmpty == true ? nameEn! : name;
      default:
        return name;
    }
  }

  /// Unit price including selected modificators (base price + sum of modificator prices).
  double unitPriceWithModificators(List<int> modificatorIds) {
    if (modificatorIds.isEmpty) return price;
    final mods = getSelectedModificators(modificatorIds);
    return price + mods.fold(0.0, (s, m) => s + m.price);
  }

  /// Modificators whose id is in [modificatorIds], in order.
  List<Modificator> getSelectedModificators(List<int> modificatorIds) {
    if (modificatorIds.isEmpty || modificators.isEmpty) return [];
    final idSet = modificatorIds.toSet();
    return modificators.where((m) => idSet.contains(m.id)).toList();
  }
}

import 'package:freezed_annotation/freezed_annotation.dart';

import 'promo_badge.dart';

import 'dish_variant.dart';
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

    /// Турецкий. Колонка в базе была с самого начала, а ввести его было
    /// негде: в карточке блюда не было поля (Расул, 21 дек 2026).
    String? nameTr,
    @Default([]) List<Modificator> modificators,

    /// Whether anything says what one portion takes off the shelf. True by
    /// default: an older box does not send it, and a menu list shouting «no
    /// card» at every dish because the box is a version behind would be
    /// worse than saying nothing.
    @Default(true) bool hasTechCard,

    /// The sizes this dish is sold in. Empty for a dish sold one way only;
    /// where there are any, one of them has to be chosen — the till refuses
    /// a line without one, and so does the backend.
    @Default([]) List<DishVariant> variants,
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
      case 'tr':
        return nameTr?.trim().isNotEmpty == true ? nameTr! : name;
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

  /// The chosen portion, or null when the dish is sold one way only — or when
  /// the catalog has been reloaded and no longer has the size that was picked.
  DishVariant? variantById(String? variantId) {
    if (variantId == null) return null;
    for (final v in variants) {
      if (v.id == variantId) return v;
    }
    return null;
  }

  /// What the chosen portion adds. Zero when none is chosen, so a dish with
  /// no sizes prices exactly as it did before they existed.
  double variantDelta(String? variantId) =>
      variantById(variantId)?.priceDelta ?? 0;

  /// Modificators whose id is in [modificatorIds], in order.
  List<Modificator> getSelectedModificators(List<int> modificatorIds) {
    if (modificatorIds.isEmpty || modificators.isEmpty) return [];
    final idSet = modificatorIds.toSet();
    return modificators.where((m) => idSet.contains(m.id)).toList();
  }
}

import 'package:tap_console/models/product.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'menu_promotion.dart';
import 'promo_badge.dart';

part 'category.freezed.dart';
part 'category.g.dart';

@freezed
class Category with _$Category {
  const factory Category({
    required int id,
    required String name,
    required List<Product> products,
    @Default(true) bool isAvailable,

    /// The folder this category sits in, or null at the top level. A category
    /// is a folder because categories point at it, not because of a flag —
    /// see the backends' `category-folders`.
    int? parentCategoryId,

    /// The folder's picture. A folder is a screen the guest taps into, so it
    /// is shown as a card and needs one; an ordinary category rarely has it.
    String? imageUrl,
    String? nameTm,
    String? nameRu,
    String? nameEn,
    // buy_x_get_y offers for a virtual "Promotions" category (cards, not
    // products). Built manually from the catalog, not part of JSON.
    @JsonKey(includeFromJson: false, includeToJson: false)
    @Default(<MenuPromotion>[])
    List<MenuPromotion> promotions,

    /// What covers the whole section — for the pill on its tab. Built from
    /// the catalog, like [promotions] above.
    @JsonKey(includeFromJson: false, includeToJson: false)
    @Default(<PromoBadge>[])
    List<PromoBadge> sectionOffers,
  }) = _Category;

  factory Category.fromJson(Map<String, dynamic> json) =>
      _$CategoryFromJson(json);
}

extension CategoryNames on Category {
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
}

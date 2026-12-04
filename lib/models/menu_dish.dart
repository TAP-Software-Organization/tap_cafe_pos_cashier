import 'localized_strings.dart';
import 'promo_badge.dart';
import 'dish_variant.dart';
import 'menu_extra.dart';

/// Dish returned by menu APIs (`GET /menu/dishes`, catalog, etc.).
class MenuDish {
  const MenuDish({
    required this.id,
    required this.branchId,
    required this.categoryIds,
    required this.name,
    required this.price,
    this.imageId,
    this.imageUrl,
    this.kitchenStationId,
    this.extraStationIds,
    this.nameTm,
    this.nameRu,
    this.nameEn,
    this.description,
    this.descriptionTm,
    this.descriptionRu,
    this.descriptionEn,
    this.ingredientsTm,
    this.ingredientsRu,
    this.ingredientsEn,
    this.isActive = true,
    this.isNew = false,
    this.isComboOnly = false,
    this.isAvailable = true,
    this.hasTechCard = true,
    this.prepMinutes,
    this.deletedAt,
    this.extras = const [],
    this.variants = const [],
    this.extraIds = const [],
    this.promoPrice,
    this.promoDiscountPercent,
    this.badge,
    this.offer,
  });

  final String id;
  final String branchId;
  final List<String> categoryIds;
  final String? imageId;
  final String? imageUrl;
  final String? kitchenStationId;

  /// More stations the whole line prints at, besides [kitchenStationId]
  /// (card #176). Null when the box did not answer the key at all — a box
  /// from before #176, which would refuse the field on save.
  final List<String>? extraStationIds;
  final String name;
  final String? nameTm;
  final String? nameRu;
  final String? nameEn;
  final String? description;
  final String? descriptionTm;
  final String? descriptionRu;
  final String? descriptionEn;

  /// What is in the dish, as the kitchen typed it. Null when not filled in.
  final String? ingredientsTm;
  final String? ingredientsRu;
  final String? ingredientsEn;
  final double price;
  final bool isActive;
  final bool isNew;
  final bool isComboOnly;

  /// Whether the kitchen can still make it: the server answers this from the
  /// stock ledger, by the dish's tech card, and nobody sets it by hand
  /// (card #115). The dish stays visible and stops being orderable, because
  /// staff asking "why can't I add it" is worse than seeing it greyed.
  ///
  /// Defaults to true, which is what an older server — one that does not keep
  /// stock yet — must mean when it sends nothing.
  final bool isAvailable;

  /// Whether anything says what one portion takes off the shelf.
  ///
  /// A dish may not be created without a tech card, so for a cafe that
  /// started after that rule this is always true. False means a dish from
  /// before the rule, or one an old till wrote straight through replication,
  /// where the rule deliberately stays silent rather than dropping a cafe's
  /// menu. Until a card is written the dish sells and deducts nothing.
  ///
  /// Defaults to true, which is what an older box — one that does not send
  /// this yet — has to mean: a list shouting «no card» at every dish because
  /// the box is a version behind would be worse than saying nothing.
  final bool hasTechCard;

  /// How long the kitchen needs, in whole minutes. Null means nobody has
  /// timed this dish — which is not the same as "ready instantly", so every
  /// screen that shows it has to show nothing rather than a zero.
  final int? prepMinutes;
  final DateTime? deletedAt;
  final List<MenuExtra> extras;

  /// The sizes this dish is sold in, cheapest-looking first. Empty for a dish
  /// sold one way only.
  final List<DishVariant> variants;
  final List<String> extraIds;

  /// Discounted unit price from an active item-level promotion (display only).
  final double? promoPrice;
  final int? promoDiscountPercent;

  /// What the photo should say about the offer — the kind of promotion and
  /// its own number, rather than everything reduced to a percentage.
  final PromoBadge? badge;

  /// A buy-x-get-y this dish counts towards. Changes no price, so a card can
  /// carry it alongside a discount badge.
  final PromoBadge? offer;

  factory MenuDish.fromJson(Map<String, dynamic> json) {
    final localized = LocalizedStrings.fromJson(json);
    final extrasJson = json['extras'] as List<dynamic>? ?? const [];
    final variantsJson = json['variants'] as List<dynamic>? ?? const [];
    final extraIdsJson = json['extraIds'] as List<dynamic>? ?? const [];
    final categoryIdsJson = json['categoryIds'] as List<dynamic>?;
    final categoryIds = categoryIdsJson != null
        ? categoryIdsJson.map((e) => e as String).toList()
        : json['categoryId'] != null
        ? [json['categoryId'] as String]
        : <String>[];

    return MenuDish(
      id: json['id'] as String,
      branchId: json['branchId'] as String,
      categoryIds: categoryIds,
      imageId: json['imageId'] as String?,
      imageUrl: json['imageUrl'] as String?,
      kitchenStationId: json['kitchenStationId'] as String?,
      extraStationIds: json['extraStationIds'] is List
          ? (json['extraStationIds'] as List).map((e) => e as String).toList()
          : null,
      name: localized.name,
      nameTm: localized.nameTm,
      nameRu: localized.nameRu,
      nameEn: localized.nameEn,
      description: localized.description,
      descriptionTm: localized.descriptionTm,
      descriptionRu: localized.descriptionRu,
      descriptionEn: localized.descriptionEn,
      ingredientsTm: localized.ingredientsTm,
      ingredientsRu: localized.ingredientsRu,
      ingredientsEn: localized.ingredientsEn,
      price: _parsePrice(json['price']),
      isActive: (json['isActive'] as bool?) ?? true,
      isNew: (json['isNew'] as bool?) ?? false,
      isComboOnly: (json['isComboOnly'] as bool?) ?? false,
      isAvailable: (json['isAvailable'] as bool?) ?? true,
      hasTechCard: (json['hasTechCard'] as bool?) ?? true,
      prepMinutes: (json['prepMinutes'] as num?)?.toInt(),
      deletedAt: json['deletedAt'] != null
          ? DateTime.tryParse(json['deletedAt'] as String)
          : null,
      extras: extrasJson
          .map((e) => MenuExtra.fromJson(e as Map<String, dynamic>))
          .toList(),
      variants: variantsJson
          .map((v) => DishVariant.fromJson(v as Map<String, dynamic>))
          .toList(),
      extraIds: extraIdsJson.map((e) => e as String).toList(),
      promoPrice: json['discount'] is Map
          ? _parsePrice((json['discount'] as Map)['promoPrice'])
          : null,
      promoDiscountPercent: json['discount'] is Map
          ? ((json['discount'] as Map)['discountPercent'] as num?)?.toInt()
          : null,
      badge: PromoBadge.fromDiscountJson(json['discount']),
      offer: PromoBadge.fromOfferJson(json['offer']),
    );
  }

  static double _parsePrice(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}

extension MenuDishIngredients on MenuDish {
  /// Ingredients in [lang], or null when the dish has none.
  String? ingredientsForLang(String lang) {
    final first = switch (lang) {
      'tm' => ingredientsTm,
      'en' => ingredientsEn,
      _ => ingredientsRu,
    };
    return first ?? ingredientsRu ?? ingredientsEn ?? ingredientsTm;
  }
}

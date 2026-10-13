import 'package:freezed_annotation/freezed_annotation.dart';

part 'dish_variant.freezed.dart';
part 'dish_variant.g.dart';

/// A portion of a dish — Small / Medium / Large, "30 cm", "0.5 л".
///
/// The price is a delta on the dish's own price, not a price of its own: the
/// smallest portion adds nothing and the bigger ones add to it, so raising a
/// dish's price raises every size with it. The backend stores and reads them
/// the same way, which is why nothing here converts between the two.
///
/// Named in three languages like the dish itself: "S" and "30 cm" read the
/// same everywhere, "Большая порция" does not, and the till, the guest
/// tablet and the kitchen screen each read in their own.
@freezed
class DishVariant with _$DishVariant {
  const factory DishVariant({
    required String id,

    /// The base name every screen falls back to.
    required String nameEn,
    String? nameRu,
    String? nameTm,
    @Default(0) double priceDelta,
    @Default(0) int sortOrder,
  }) = _DishVariant;

  factory DishVariant.fromJson(Map<String, dynamic> json) =>
      _$DishVariantFromJson(json);
}

extension DishVariantNames on DishVariant {
  /// The portion's name in [lang], falling back to the base one where the
  /// cafe has not filled that language in.
  String getNameForLang(String lang) {
    final localized = switch (lang) {
      'tm' => nameTm,
      'ru' => nameRu,
      _ => null,
    };
    return localized?.trim().isNotEmpty == true ? localized! : nameEn;
  }
}

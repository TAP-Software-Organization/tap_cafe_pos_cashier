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
/// One name, not three. The column behind it is a single `name`, so a portion
/// reads the same in every language — which is what cafes write anyway: S, M,
/// L, 30 cm.
@freezed
class DishVariant with _$DishVariant {
  const factory DishVariant({
    required String id,
    required String name,
    @Default(0) double priceDelta,
    @Default(0) int sortOrder,
  }) = _DishVariant;

  factory DishVariant.fromJson(Map<String, dynamic> json) =>
      _$DishVariantFromJson(json);
}

import 'package:tap_console/models/product.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'cart_combo_slot_selection.dart';
import 'dish_variant.dart';

part 'cart_item.freezed.dart';
part 'cart_item.g.dart';

@freezed
class CartItem with _$CartItem {
  const factory CartItem({
    required Product product,
    required int quantity,
    @Default([]) List<int> modificatorIds,

    /// Which portion of the dish, by its own id. Null for a dish sold one way
    /// only. Two lines of the same dish in different sizes are two lines.
    String? variantId,

    /// Selected dishes per combo slot. Empty for regular dishes.
    @Default([]) List<CartComboSlotSelection> comboSlotSelections,
  }) = _CartItem;

  factory CartItem.fromJson(Map<String, dynamic> json) =>
      _$CartItemFromJson(json);
}

extension CartItemPricing on CartItem {
  /// Unit price: dish/combo base + extras + combo option deltas.
  double get unitPrice {
    final withExtras = product.unitPriceWithModificators(modificatorIds);
    final comboDelta = comboSlotSelections.fold<double>(
      0,
      (sum, s) => sum + s.totalDelta,
    );
    return withExtras + comboDelta + product.variantDelta(variantId);
  }

  /// The portion's name for the line on screen in [lang], or null when the
  /// dish is sold one way only.
  String? variantNameForLang(String lang) =>
      product.variantById(variantId)?.getNameForLang(lang);

  double get lineTotal => unitPrice * quantity;
}

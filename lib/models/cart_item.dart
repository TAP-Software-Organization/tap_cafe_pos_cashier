import 'package:baytown_admin/models/product.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'cart_combo_slot_selection.dart';

part 'cart_item.freezed.dart';
part 'cart_item.g.dart';

@freezed
class CartItem with _$CartItem {
  const factory CartItem({
    required Product product,
    required int quantity,
    @Default([]) List<int> modificatorIds,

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
    return withExtras + comboDelta;
  }

  double get lineTotal => unitPrice * quantity;
}

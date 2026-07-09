import 'package:freezed_annotation/freezed_annotation.dart';

part 'cart_order.freezed.dart';
part 'cart_order.g.dart';

//"type": "DineIn",
// "paymentMethod": "Cash",
// "items": [
//   {
//     "productId": "uuid-of-product",
//     "quantity": 2,
//     "options": {
//       "size": "Large",
//       "extras": [
//         "Cheese"
//       ]
//     }
//   }
// ],
// "source": "Kiosk",
// "device": "tablet"

@freezed
class CartOrder with _$CartOrder {
  const factory CartOrder({
    required List<CartOrderItem> items,
    required String paymentMethod,
    required String source,
    required String device,
    required String type,
    String? notes,
    double? deliveryPrice,
  }) = _CartOrder;

  factory CartOrder.fromJson(Map<String, dynamic> json) =>
      _$CartOrderFromJson(json);
}

@freezed
class CartOrderItem with _$CartOrderItem {
  const factory CartOrderItem({
    required int productId,
    required int quantity,
    @Default([]) List<int> modificatorIds,
  }) = _CartOrderItem;

  factory CartOrderItem.fromJson(Map<String, dynamic> json) =>
      _$CartOrderItemFromJson(json);
}

import 'package:freezed_annotation/freezed_annotation.dart';

import 'modificator.dart';
import 'product.dart';

part 'order_item.freezed.dart';
part 'order_item.g.dart';

@freezed
class OrderItem with _$OrderItem {
  const factory OrderItem({
    int? id,
    Product? product,
    required int quantity,
    double? itemPrice,
    double? totalPrice,
    @Default([]) List<ModificatorSnapshot> modificators,
  }) = _OrderItem;

  factory OrderItem.fromJson(Map<String, dynamic> json) =>
      _$OrderItemFromJson(json);
}

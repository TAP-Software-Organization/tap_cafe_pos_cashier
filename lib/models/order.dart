import 'order_status.dart';
import 'order_type.dart';
import 'order_item.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'order.freezed.dart';
part 'order.g.dart';

@freezed
class Order with _$Order {
  const factory Order({
    int? id,
    int? orderNumber,
    @JsonKey(fromJson: _orderTypeFromJson, toJson: _orderTypeToJson)
    required OrderType type,
    @JsonKey(fromJson: _orderStatusFromJson) required OrderStatus status,
    required List<OrderItem> items,
    double? totalAmount,
    double? deliveryPrice,
    String? device,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _Order;

  factory Order.fromJson(Map<String, dynamic> json) => _$OrderFromJson(json);
}

OrderType _orderTypeFromJson(dynamic json) => OrderType.fromJson(json);
OrderStatus _orderStatusFromJson(dynamic json) => OrderStatus.fromJson(json);
String _orderTypeToJson(OrderType type) => type.toJson();

extension OrderExtension on Order {
  /// Calculate total from items (uses totalPrice per line when available)
  double calculateTotal() {
    if (totalAmount != null && totalAmount! > 0) return totalAmount!;
    return items.fold(
      0.0,
      (sum, item) =>
          sum +
          (item.totalPrice ?? item.itemPrice ?? item.product?.price ?? 0) *
              item.quantity,
    );
  }

  /// Get display string for order type
  String get typeDisplay {
    switch (type) {
      case OrderType.dineIn:
        return 'Dine In';
      case OrderType.takeaway:
        return 'Takeaway';
      case OrderType.delivery:
        return 'Delivery';
      case OrderType.staff:
        return 'Staff';
    }
  }
}

import 'courier.dart';

enum DeliveryRunStatus {
  assigned('ASSIGNED'),
  pickedUp('PICKED_UP'),
  delivered('DELIVERED'),
  failed('FAILED');

  const DeliveryRunStatus(this.wire);

  final String wire;

  static DeliveryRunStatus fromWire(String? value) {
    for (final status in DeliveryRunStatus.values) {
      if (status.wire == value) return status;
    }
    return DeliveryRunStatus.assigned;
  }

  bool get isFinished =>
      this == DeliveryRunStatus.delivered || this == DeliveryRunStatus.failed;
}

/// The order behind a run, as the delivery endpoints return it — enough to
/// draw a card without going back for the whole order.
class DeliveryOrderBrief {
  const DeliveryOrderBrief({
    required this.id,
    required this.orderNumber,
    required this.address,
    required this.customerName,
    required this.customerPhone,
    required this.total,
    required this.createdAt,
  });

  final String id;
  final int orderNumber;
  final String address;
  final String customerName;
  final String customerPhone;
  final double total;
  final DateTime? createdAt;

  factory DeliveryOrderBrief.fromJson(Map<String, dynamic> json) {
    return DeliveryOrderBrief(
      id: json['id'] as String,
      orderNumber: json['orderNumber'] as int? ?? 0,
      address: json['deliveryAddress'] as String? ?? '',
      customerName: json['customerName'] as String? ?? '',
      customerPhone: json['customerPhone'] as String? ?? '',
      total: _toDouble(json['total']),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  /// Decimals arrive as strings from Prisma, whole numbers as numbers.
  static double _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}

class CourierDelivery {
  const CourierDelivery({
    required this.id,
    required this.orderId,
    required this.status,
    required this.assignedAt,
    this.pickedUpAt,
    this.deliveredAt,
    this.failedAt,
    this.failReason,
    this.courier,
    this.order,
  });

  final String id;
  final String orderId;
  final DeliveryRunStatus status;
  final DateTime? assignedAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;
  final DateTime? failedAt;
  final String? failReason;
  final Courier? courier;
  final DeliveryOrderBrief? order;

  factory CourierDelivery.fromJson(Map<String, dynamic> json) {
    final order = json['order'];
    final courier = json['courier'];
    return CourierDelivery(
      id: json['id'] as String,
      orderId: json['orderId'] as String? ?? '',
      status: DeliveryRunStatus.fromWire(json['status'] as String?),
      assignedAt: _date(json['assignedAt']),
      pickedUpAt: _date(json['pickedUpAt']),
      deliveredAt: _date(json['deliveredAt']),
      failedAt: _date(json['failedAt']),
      failReason: json['failReason'] as String?,
      courier: courier is Map<String, dynamic>
          ? Courier.fromJson(courier)
          : null,
      order: order is Map<String, dynamic>
          ? DeliveryOrderBrief.fromJson(order)
          : null,
    );
  }

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}

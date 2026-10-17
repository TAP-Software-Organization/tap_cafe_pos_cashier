import 'courier.dart';

/// Where a delivery has got to.
///
/// Only [pendingAcceptance] is ever set from this till — naming a courier. The
/// rest arrive by sync, because the courier moves them from their own phone.
enum DeliveryRunStatus {
  pendingAcceptance('PENDING_ACCEPTANCE'),
  assigned('ASSIGNED'),
  rejected('REJECTED'),
  pickedUp('PICKED_UP'),
  onTheRoad('ON_THE_ROAD'),
  delivered('DELIVERED'),
  failed('FAILED');

  const DeliveryRunStatus(this.wire);

  final String wire;

  static DeliveryRunStatus? fromWire(String? value) {
    if (value == null) return null;
    for (final status in DeliveryRunStatus.values) {
      if (status.wire == value) return status;
    }
    return null;
  }

  /// Nothing more will happen to this run on its own.
  bool get isFinished =>
      this == DeliveryRunStatus.delivered || this == DeliveryRunStatus.failed;

  /// The courier has not set off yet, so the order can still change hands.
  bool get isBeforeTheRoad =>
      this == DeliveryRunStatus.pendingAcceptance ||
      this == DeliveryRunStatus.assigned ||
      this == DeliveryRunStatus.rejected;
}

/// The delivery leg of one order: who has it and how far along they are.
///
/// [status] is null when nobody has been named yet — the backend answers for
/// every delivery order, carried or not.
class CourierDelivery {
  const CourierDelivery({
    required this.orderId,
    this.status,
    this.assignedAt,
    this.pickedUpAt,
    this.deliveredAt,
    this.failedAt,
    this.failReason,
    this.courier,
  });

  final String orderId;
  final DeliveryRunStatus? status;
  final DateTime? assignedAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;
  final DateTime? failedAt;

  /// Why the courier could not deliver, as the server writes it: NO_ANSWER,
  /// WRONG_ADDRESS, REFUSED or OTHER. Null until the run failed, and always
  /// null from a box that does not send it — the card then just says "not
  /// delivered".
  final String? failReason;
  final Courier? courier;

  bool get hasCourier => courier != null;

  factory CourierDelivery.fromJson(Map<String, dynamic> json) {
    final courier = json['courier'];
    return CourierDelivery(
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
    );
  }

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}

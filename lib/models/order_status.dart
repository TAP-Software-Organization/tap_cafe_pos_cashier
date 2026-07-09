enum OrderStatus {
  pending('Pending'),
  accepted('Accepted'),
  cancelled('Cancelled');

  final String value;
  const OrderStatus(this.value);

  static OrderStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return OrderStatus.pending;
      case 'accepted':
        return OrderStatus.accepted;
      case 'cancelled':
        return OrderStatus.cancelled;
        case 'completed':
        return OrderStatus.accepted;
      default:
        throw ArgumentError('Invalid order status: $status');
    }
  }

  static OrderStatus fromJson(dynamic json) {
    if (json is String) {
      // Handle string values like 'DineIn', 'Takeaway', 'Delivery'
      switch (json) {
        case 'Accepted':
          return OrderStatus.accepted;
        case 'Pending':
          return OrderStatus.pending;
        case 'Cancelled':
          return OrderStatus.cancelled;
        default:
          // Fallback to case-insensitive matching
          return fromString(json);
      }
    }
    throw ArgumentError('Invalid order type: $json');
  }

  @override
  String toString() => value;
}


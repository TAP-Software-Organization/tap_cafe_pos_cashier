enum OrderType {
  dineIn('DineIn'),
  takeaway('Takeaway'),
  delivery('Delivery');

  final String value;
  const OrderType(this.value);

  static OrderType fromString(String type) {
    switch (type.toLowerCase()) {
      case 'dinein':
      case 'dine_in':
      case 'dine-in':
        return OrderType.dineIn;
      case 'takeaway':
      case 'take_away':
      case 'take-away':
        return OrderType.takeaway;
      case 'delivery':
        return OrderType.delivery;
      default:
        throw ArgumentError('Invalid order type: $type');
    }
  }

  static OrderType fromJson(dynamic json) {
    if (json is String) {
      // Handle string values like 'DineIn', 'Takeaway', 'Delivery'
      switch (json) {
        case 'DineIn':
          return OrderType.dineIn;
        case 'Takeaway':
          return OrderType.takeaway;
        case 'Delivery':
          return OrderType.delivery;
        default:
          // Fallback to case-insensitive matching
          return fromString(json);
      }
    }
    throw ArgumentError('Invalid order type: $json');
  }

  String toJson() => value;

  /// What the API's OrderType enum calls this. `value` is the older display
  /// form ("DineIn"); the server wants SCREAMING_SNAKE.
  String get apiValue => switch (this) {
    OrderType.dineIn => 'DINE_IN',
    OrderType.takeaway => 'TAKEAWAY',
    OrderType.delivery => 'DELIVERY',
  };

  @override
  String toString() => value;
}

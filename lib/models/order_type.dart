enum OrderType {
  dineIn('DineIn'),
  takeaway('Takeaway'),
  delivery('Delivery'),

  /// «Персонал»: еда сотрудникам и знакомым. Без стола, платится как обычный
  /// заказ, в отчётах своим каналом (бокс 1.1.15, 8 дек 2026).
  staff('Staff');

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
      case 'staff':
        return OrderType.staff;
      default:
        // Вид, которого эта касса ещё не знает (бокс новее): без стола и без
        // поездки — то есть «с собой». Падать на чужом заказе нельзя.
        return OrderType.takeaway;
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
        case 'Staff':
          return OrderType.staff;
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
    OrderType.staff => 'STAFF',
  };

  /// Без стола: «С собой», доставка, «Персонал».
  bool get isTableLess => this != OrderType.dineIn;

  @override
  String toString() => value;
}

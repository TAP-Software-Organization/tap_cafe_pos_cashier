/// What the courier drives. The backend keeps these three; anything else the
/// server ever sends through falls back to [CourierVehicle.onFoot] rather than
/// blowing up the list.
enum CourierVehicle {
  bike('BIKE'),
  car('CAR'),
  onFoot('ON_FOOT');

  const CourierVehicle(this.wire);

  final String wire;

  static CourierVehicle fromWire(String? value) {
    for (final vehicle in CourierVehicle.values) {
      if (vehicle.wire == value) return vehicle;
    }
    return CourierVehicle.onFoot;
  }
}

class Courier {
  const Courier({
    required this.id,
    required this.userId,
    required this.phone,
    required this.name,
    required this.vehicleType,
    required this.isActive,
    required this.isAvailable,
    required this.activeDeliveries,
  });

  final String id;
  final String userId;
  final String phone;

  /// Already resolved by the backend: the username, or the phone when the
  /// account has no name yet.
  final String name;
  final CourierVehicle vehicleType;
  final bool isActive;
  final bool isAvailable;

  /// Runs this courier is out on right now.
  final int activeDeliveries;

  bool get isBusy => activeDeliveries > 0;

  factory Courier.fromJson(Map<String, dynamic> json) {
    return Courier(
      id: json['id'] as String,
      userId: json['userId'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      name: json['name'] as String? ?? json['phone'] as String? ?? '',
      vehicleType: CourierVehicle.fromWire(json['vehicleType'] as String?),
      isActive: json['isActive'] as bool? ?? true,
      isAvailable: json['isAvailable'] as bool? ?? false,
      activeDeliveries: json['activeDeliveries'] as int? ?? 0,
    );
  }
}

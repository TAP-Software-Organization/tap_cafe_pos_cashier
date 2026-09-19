/// What the courier rides. Anything the server ever sends that this does not
/// know falls back to [CourierVehicle.onFoot] rather than blowing up the list.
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

/// A courier as the till sees one.
///
/// Couriers are not made here. They belong to the cloud, sign in to a phone
/// app of their own and sync down; this console only reads them, to name one
/// on a delivery order.
class Courier {
  const Courier({
    required this.id,
    required this.phone,
    required this.name,
    required this.vehicle,
    required this.isActive,
    required this.isOnline,
    required this.isAvailable,
  });

  final String id;
  final String phone;

  /// Already resolved by the backend: the username, or the phone when the
  /// account has no name yet.
  final String name;
  final CourierVehicle vehicle;
  final bool isActive;

  /// Whether their app is connected right now.
  final bool isOnline;

  /// Whether they are free to take another run.
  final bool isAvailable;

  factory Courier.fromJson(Map<String, dynamic> json) {
    return Courier(
      id: json['id'] as String,
      phone: json['phone'] as String? ?? '',
      name: json['name'] as String? ?? json['phone'] as String? ?? '',
      vehicle: CourierVehicle.fromWire(json['vehicle'] as String?),
      isActive: json['isActive'] as bool? ?? true,
      isOnline: json['isOnline'] as bool? ?? false,
      isAvailable: json['isAvailable'] as bool? ?? false,
    );
  }
}

/// A table held for a guest.
///
/// Taken at the till when someone rings, or made by a guest from home — those
/// reach the remote server and are replicated in, which is why one can arrive
/// with nobody here behind it and nothing decided about it yet.
class Reservation {
  const Reservation({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.guestsCount,
    required this.reservedFor,
    required this.status,
    this.tableId,
    this.tableName,
    this.durationMinutes = 90,
    this.notes,
  });

  final String id;
  final String customerName;
  final String customerPhone;
  final int guestsCount;

  /// When the guests are coming, in the device's own time.
  final DateTime reservedFor;

  final String status;
  final String? tableId;
  final String? tableName;
  final int durationMinutes;
  final String? notes;

  /// Nobody here has answered it yet — a booking that came in from outside.
  bool get isUnanswered => status == 'PENDING';

  /// Still something the floor works on, rather than history.
  bool get isOpen => status == 'PENDING' || status == 'CONFIRMED';

  bool get hasTable => tableId != null;

  factory Reservation.fromJson(Map<String, dynamic> json) {
    final table = json['table'];
    return Reservation(
      id: json['id'] as String,
      customerName: (json['customerNameSnapshot'] as String?) ?? '',
      customerPhone: (json['customerPhoneSnapshot'] as String?) ?? '',
      guestsCount: (json['guestsCount'] as num?)?.toInt() ?? 0,
      reservedFor:
          DateTime.tryParse(json['reservedFor'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      status: (json['status'] as String?) ?? 'PENDING',
      tableId: json['tableId'] as String?,
      tableName: table is Map ? table['name'] as String? : null,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 90,
      notes: json['notes'] as String?,
    );
  }
}

/// What the card on the orders screen carries.
class ReservationCounts {
  const ReservationCounts({this.today = 0, this.pending = 0});

  /// Bookings still expected today.
  final int today;

  /// Bookings nobody here has answered, whatever day they are for.
  final int pending;

  factory ReservationCounts.fromJson(Map<String, dynamic> json) =>
      ReservationCounts(
        today: (json['today'] as num?)?.toInt() ?? 0,
        pending: (json['pending'] as num?)?.toInt() ?? 0,
      );
}

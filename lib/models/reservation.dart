import 'pos_order.dart' show parseApiDecimal;
import '../utils/order_number.dart';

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
    this.preorder,
    this.preorderDueAt,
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

  /// The food ordered ahead of the visit, when the guest chose any. Priced on
  /// the remote server and replicated in with the booking; null for a booking
  /// taken over the phone.
  final Preorder? preorder;

  /// When the kitchen will be told about the preorder, as the server works it
  /// out. Null when there is nothing waiting — no preorder, one already on the
  /// pass, or one called off.
  ///
  /// Deliberately not computed here: the delay is a server setting, and a card
  /// doing its own arithmetic would go on promising the old hour after someone
  /// changed it.
  final DateTime? preorderDueAt;

  /// Nobody here has answered it yet — a booking that came in from outside.
  bool get isUnanswered => status == 'PENDING';

  /// Still something the floor works on, rather than history.
  bool get isOpen => status == 'PENDING' || status == 'CONFIRMED';

  bool get hasTable => tableId != null;

  bool get hasPreorder => preorder != null && preorder!.items.isNotEmpty;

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
      preorder: json['order'] is Map
          ? Preorder.fromJson(Map<String, dynamic>.from(json['order'] as Map))
          : null,
      preorderDueAt: DateTime.tryParse(
        json['preorderDueAt'] as String? ?? '',
      )?.toLocal(),
    );
  }
}

/// Food a guest chose before the visit.
///
/// It reaches the till as an ordinary dine-in order the booking points at, and
/// the difference that matters is timing: the kitchen is not told about it
/// until shortly before the booking, so a dinner ordered at noon is not cooked
/// at noon.
class Preorder {
  const Preorder({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.total,
    required this.items,
    this.sentAt,
  });

  final String id;
  final int orderNumber;

  /// Номер для людей, 1…100 — тот, что бокс печатает на чеках.
  int get publicNumber => publicOrderNumber(orderNumber);
  final String status;
  final double total;
  final List<PreorderLine> items;

  /// When the kitchen was told. Null while the food is still waiting for its
  /// hour — which is most of a preorder's life.
  final DateTime? sentAt;

  /// The kitchen has it.
  bool get isCooking => sentAt != null;

  /// Nobody at the till has answered it yet — it came in with the booking.
  bool get isUnanswered => status == 'PENDING';

  bool get isCancelled => status == 'CANCELLED';

  factory Preorder.fromJson(Map<String, dynamic> json) => Preorder(
    id: (json['id'] as String?) ?? '',
    orderNumber: (json['orderNumber'] as num?)?.toInt() ?? 0,
    status: (json['orderStatus'] as String?) ?? 'PENDING',
    total: parseApiDecimal(json['total']),
    sentAt: DateTime.tryParse(json['sentAt'] as String? ?? '')?.toLocal(),
    items: (json['items'] as List<dynamic>? ?? const [])
        .map((e) => PreorderLine.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
}

/// One dish of a preorder, named the way it was sold.
class PreorderLine {
  const PreorderLine({
    this.id = '',
    required this.name,
    required this.quantity,
    required this.total,
    this.nameRu,
    this.nameTm,
    this.note,
  });

  /// Id строки заказа — по нему касса снимает строку с предзаказа.
  final String id;
  final String name;
  final String? nameRu;
  final String? nameTm;
  final int quantity;
  final double total;
  final String? note;

  String nameForLang(String lang) {
    final localized = lang == 'ru' ? nameRu : (lang == 'tm' ? nameTm : null);
    if (localized != null && localized.trim().isNotEmpty) return localized;
    return name;
  }

  factory PreorderLine.fromJson(Map<String, dynamic> json) => PreorderLine(
    id: (json['id'] as String?) ?? '',
    name: (json['nameSnapshot'] as String?) ?? '',
    nameRu: json['nameRuSnapshot'] as String?,
    nameTm: json['nameTmSnapshot'] as String?,
    quantity: (json['quantity'] as num?)?.toInt() ?? 0,
    total: parseApiDecimal(json['totalPrice']),
    note: json['note'] as String?,
  );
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

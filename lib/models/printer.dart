/// A kitchen station and the printer that serves it.
///
/// Mirrors the server's `KitchenStation`: dishes are routed to a station, and
/// the station's printer is where that station's tickets come out. The app
/// used to model this as a free-standing "printer" with an int id and an
/// `isKitchen` flag, neither of which the server has.
class Printer {
  const Printer({
    this.id,
    required this.name,
    required this.printerIp,
    this.printerPort = defaultPort,
    this.isActive = true,
  });

  /// The ESC/POS default. Stations are created on this unless told otherwise.
  static const int defaultPort = 9100;

  /// Null while the row is still being created.
  final String? id;

  final String name;

  /// Empty means the station has no printer yet — its tickets have nowhere to
  /// go, which is worth showing rather than hiding.
  final String printerIp;

  final int printerPort;
  final bool isActive;

  bool get hasPrinter => printerIp.trim().isNotEmpty;

  /// `192.168.2.50:9100`, or empty when there is no printer.
  String get address => hasPrinter ? '$printerIp:$printerPort' : '';

  factory Printer.fromJson(Map<String, dynamic> json) {
    return Printer(
      id: json['id'] as String?,
      name: (json['name'] as String?) ?? '',
      printerIp: (json['printerIp'] as String?) ?? '',
      printerPort: (json['printerPort'] as num?)?.toInt() ?? defaultPort,
      isActive: (json['isActive'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toCreateJson() => {
    'name': name,
    if (hasPrinter) 'printerIp': printerIp.trim(),
    if (hasPrinter) 'printerPort': printerPort,
  };

  Map<String, dynamic> toUpdateJson() => {
    'name': name,
    'printerIp': printerIp.trim(),
    'printerPort': printerPort,
    'isActive': isActive,
  };

  Printer copyWith({
    String? name,
    String? printerIp,
    int? printerPort,
    bool? isActive,
  }) => Printer(
    id: id,
    name: name ?? this.name,
    printerIp: printerIp ?? this.printerIp,
    printerPort: printerPort ?? this.printerPort,
    isActive: isActive ?? this.isActive,
  );
}

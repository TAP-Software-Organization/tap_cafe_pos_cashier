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
    this.dishCount = 0,
    this.language = 'en',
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

  /// What this station's tickets print in. Per station rather than per
  /// branch: the bar and the kitchen can be staffed by different people.
  final String language;

  /// How many dishes route here. Deleting the station unroutes all of them,
  /// so the count is worth showing before someone does.
  final int dishCount;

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
      dishCount: (json['dishCount'] as num?)?.toInt() ?? 0,
      language: (json['language'] as String?) ?? 'en',
    );
  }

  Map<String, dynamic> toCreateJson() => {
    'name': name.trim(),
    if (hasPrinter) 'printerIp': printerIp.trim(),
    if (hasPrinter) 'printerPort': printerPort,
    'isActive': isActive,
    'language': language,
  };

  /// An empty address is sent as null, not '' — "this station has no printer"
  /// is one state, and the server stores it as null.
  Map<String, dynamic> toUpdateJson() => {
    'name': name.trim(),
    'printerIp': hasPrinter ? printerIp.trim() : null,
    'printerPort': printerPort,
    'isActive': isActive,
    'language': language,
  };

  Printer copyWith({
    String? name,
    String? printerIp,
    int? printerPort,
    bool? isActive,
    String? language,
  }) => Printer(
    id: id,
    name: name ?? this.name,
    printerIp: printerIp ?? this.printerIp,
    printerPort: printerPort ?? this.printerPort,
    isActive: isActive ?? this.isActive,
    dishCount: dishCount,
    language: language ?? this.language,
  );
}

/// Address checks shared by the printer form — the server enforces the same
/// rules, but a message under the field beats a 400 in a snackbar.
class PrinterAddress {
  const PrinterAddress._();

  static final RegExp _ipv4 = RegExp(
    r'^(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)(\.(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)){3}$',
  );

  static bool isValidIp(String value) => _ipv4.hasMatch(value.trim());

  static bool isValidPort(String value) {
    final port = int.tryParse(value.trim());
    return port != null && port >= 1 && port <= 65535;
  }
}

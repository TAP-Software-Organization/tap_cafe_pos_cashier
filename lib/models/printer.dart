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
    this.ticketMode = TicketMode.printer,
    this.paperWidth,
    this.printerModel,
    this.printsAll,
    this.isBar,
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

  /// Where this station's tickets go: paper, a tablet, or both. A screen
  /// station needs no printer address — its tickets are read, not printed.
  final TicketMode ticketMode;

  /// The paper the printer takes, in mm: 80 (48 columns) or 58 (32). Null
  /// when the box predates the choice — it then prints everything at 80 mm,
  /// and must not be sent the field, which its validation would refuse.
  final int? paperWidth;

  /// Who made the printer, as far as code pages go: 'xprinter' (and most
  /// others) or 'zywell'. Null when the box predates the choice — it then
  /// prints for an Xprinter, and must not be sent the field.
  final String? printerModel;

  /// «Стол раздачи»: сюда печатаются все блюда заказа, в дополнение к
  /// станции, которая их готовит. Null — бокс старше этого флага: тогда
  /// переключатель не показывается и поле не отправляется.
  final bool? printsAll;

  /// «Бар — не на раздачу»: блюда, которые готовит только эта станция, не
  /// печатаются на столе раздачи. Null — бокс старше флага (до 1.1.8): тогда
  /// переключатель не показывается и поле не отправляется.
  final bool? isBar;

  /// Whether this station is worked off a tablet.
  bool get onScreen => ticketMode != TicketMode.printer;

  /// Whether tickets are expected to come out on paper. A station set to
  /// screen only is not missing a printer — it does not want one.
  bool get prints => ticketMode != TicketMode.screen;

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
      ticketMode: TicketMode.fromJson(json['ticketMode'] as String?),
      paperWidth: (json['paperWidth'] as num?)?.toInt(),
      printerModel: json['printerModel'] as String?,
      printsAll: json['printsAll'] as bool?,
      isBar: json['isBar'] as bool?,
    );
  }

  Map<String, dynamic> toCreateJson() => {
    'name': name.trim(),
    if (hasPrinter) 'printerIp': printerIp.trim(),
    if (hasPrinter) 'printerPort': printerPort,
    'isActive': isActive,
    'language': language,
    'ticketMode': ticketMode.wire,
    if (paperWidth != null) 'paperWidth': paperWidth,
    if (printerModel != null) 'printerModel': printerModel,
    if (printsAll != null) 'printsAll': printsAll,
    if (isBar != null) 'isBar': isBar,
  };

  /// An empty address is sent as null, not '' — "this station has no printer"
  /// is one state, and the server stores it as null.
  Map<String, dynamic> toUpdateJson() => {
    'name': name.trim(),
    'printerIp': hasPrinter ? printerIp.trim() : null,
    'printerPort': printerPort,
    'isActive': isActive,
    'language': language,
    'ticketMode': ticketMode.wire,
    if (paperWidth != null) 'paperWidth': paperWidth,
    if (printerModel != null) 'printerModel': printerModel,
    if (printsAll != null) 'printsAll': printsAll,
    if (isBar != null) 'isBar': isBar,
  };

  Printer copyWith({
    String? name,
    String? printerIp,
    int? printerPort,
    bool? isActive,
    String? language,
    TicketMode? ticketMode,
    int? paperWidth,
    String? printerModel,
    bool? printsAll,
    bool? isBar,
  }) => Printer(
    id: id,
    name: name ?? this.name,
    printerIp: printerIp ?? this.printerIp,
    printerPort: printerPort ?? this.printerPort,
    isActive: isActive ?? this.isActive,
    dishCount: dishCount,
    language: language ?? this.language,
    ticketMode: ticketMode ?? this.ticketMode,
    paperWidth: paperWidth ?? this.paperWidth,
    printerModel: printerModel ?? this.printerModel,
    printsAll: printsAll ?? this.printsAll,
    isBar: isBar ?? this.isBar,
  );
}

/// Where a station's tickets go.
///
/// A kitchen with a printer takes paper. A kitchen with a tablet reads them
/// off the screen and answers back — accepted, cooking, ready. `both` is for
/// a screen kitchen that keeps paper as well, so a tablet dying mid-service
/// does not take the orders with it.
enum TicketMode {
  printer('PRINTER'),
  screen('SCREEN'),
  both('BOTH');

  const TicketMode(this.wire);

  /// What the server calls it.
  final String wire;

  static TicketMode fromJson(String? value) => TicketMode.values.firstWhere(
    (mode) => mode.wire == value,
    orElse: () => TicketMode.printer,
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

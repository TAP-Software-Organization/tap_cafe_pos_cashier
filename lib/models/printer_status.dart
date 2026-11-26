/// What a printer says about itself when asked.
///
/// The server puts the same question to a kitchen station's printer and to the
/// receipt printer, so one model covers both. [statusKnown] is the honest
/// part: a printer that accepts the connection but answers no status query
/// leaves every flag below meaningless, and showing "paper fine" for a printer
/// that cannot say would be worse than saying nothing.
class PrinterStatus {
  const PrinterStatus({
    required this.reachable,
    required this.statusKnown,
    required this.online,
    required this.coverOpen,
    required this.paperOut,
    required this.paperLow,
    required this.cutterError,
    this.fault,
    this.printed,
    this.printError,
  });

  final bool reachable;
  final bool statusKnown;
  final bool online;
  final bool coverOpen;
  final bool paperOut;
  final bool paperLow;
  final bool cutterError;

  /// The one thing stopping a ticket from coming out, or null when nothing is.
  /// Named by the server so both apps agree on which cause wins.
  final String? fault;

  /// Whether the test page came out, when one was asked for. Null when it was
  /// not, or when the box predates the test page and only answered the status.
  final bool? printed;
  final String? printError;

  bool get isReady => fault == null;

  factory PrinterStatus.fromJson(Map<String, dynamic> json) => PrinterStatus(
    reachable: json['reachable'] as bool? ?? false,
    statusKnown: json['statusKnown'] as bool? ?? false,
    online: json['online'] as bool? ?? false,
    coverOpen: json['coverOpen'] as bool? ?? false,
    paperOut: json['paperOut'] as bool? ?? false,
    paperLow: json['paperLow'] as bool? ?? false,
    cutterError: json['cutterError'] as bool? ?? false,
    fault: json['fault'] as String?,
    printed: json['printed'] as bool?,
    printError: json['printError'] as String?,
  );
}

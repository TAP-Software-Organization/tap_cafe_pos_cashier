/// A shift as the reports see it — what `/reports/shifts` answers.
///
/// Not [Shift], which is the till's own working shift with its drawer and
/// its cash count. This one is a line in the list a manager picks from: when
/// it ran, who was on it, and whether the money came out even.
class ReportShift {
  const ReportShift({
    required this.id,
    required this.openedAt,
    this.closedAt,
    this.openedBy,
    this.closedBy,
    this.reconciled = false,
    this.cashDifference,
    this.cardDifference,
  });

  factory ReportShift.fromJson(Map<String, dynamic> j) {
    String? who(dynamic v) =>
        v is Map && v['name'] is String ? v['name'] as String : null;
    double? money(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse('$v');
    }

    return ReportShift(
      id: '${j['id']}',
      openedAt: DateTime.parse('${j['openedAt']}').toLocal(),
      closedAt: j['closedAt'] == null
          ? null
          : DateTime.parse('${j['closedAt']}').toLocal(),
      openedBy: who(j['openedBy']),
      closedBy: who(j['closedBy']),
      reconciled: j['reconciled'] == true,
      cashDifference: money(j['cashDifference']),
      cardDifference: money(j['cardDifference']),
    );
  }

  final String id;
  final DateTime openedAt;

  /// null — the shift is still running, and a report of it is «so far».
  final DateTime? closedAt;

  final String? openedBy;
  final String? closedBy;

  /// The box counted the drawer when this shift closed (box 1.1.20 on).
  final bool reconciled;

  /// Counted minus expected at closing; null when nothing was counted.
  final double? cashDifference;
  final double? cardDifference;

  bool get isOpen => closedAt == null;

  /// Whether the money came out even. null — nothing to say: either the
  /// shift is still running or the box never counted it.
  bool? get evenMoney {
    if (!reconciled) return null;
    final cash = cashDifference ?? 0;
    final card = cardDifference ?? 0;
    return cash == 0 && card == 0;
  }

  /// The difference worth showing: cash first, card if cash came out even.
  double? get difference {
    if (!reconciled) return null;
    if ((cashDifference ?? 0) != 0) return cashDifference;
    if ((cardDifference ?? 0) != 0) return cardDifference;
    return 0;
  }

  /// Who the shift belongs to in one word — whoever closed it, or whoever
  /// opened it while it runs.
  String? get who => closedBy ?? openedBy;

  @override
  bool operator ==(Object other) => other is ReportShift && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

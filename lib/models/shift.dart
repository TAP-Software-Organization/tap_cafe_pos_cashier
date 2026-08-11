class Shift {
  const Shift({
    required this.id,
    required this.branchId,
    required this.openedBy,
    required this.openedAt,
    required this.openingCash,
    required this.status,
    this.closedBy,
    this.closedAt,
    this.closingCash,
    this.notes,
  });

  final String id;
  final String branchId;
  final String openedBy;
  final DateTime openedAt;
  final double openingCash;
  final String status;
  final String? closedBy;
  final DateTime? closedAt;
  final double? closingCash;
  final String? notes;

  bool get isOpen => status.toUpperCase() == 'OPEN';

  factory Shift.fromJson(Map<String, dynamic> json) {
    return Shift(
      id: json['id'] as String,
      branchId: json['branchId'] as String,
      openedBy: json['openedBy'] as String,
      openedAt: DateTime.parse(json['openedAt'] as String),
      openingCash: _toDouble(json['openingCash']),
      status: json['status'] as String? ?? 'OPEN',
      closedBy: json['closedBy'] as String?,
      closedAt: json['closedAt'] != null
          ? DateTime.tryParse(json['closedAt'] as String)
          : null,
      closingCash: json['closingCash'] != null
          ? _toDouble(json['closingCash'])
          : null,
      notes: json['notes'] as String?,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}

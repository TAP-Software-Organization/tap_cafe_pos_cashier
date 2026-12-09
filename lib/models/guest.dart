import 'pos_order.dart' show parseApiDecimal;

/// Гость филиала — строка справочника «Гости».
///
/// Визиты и сумма копятся сами, закрытыми счетами; руками заводят только
/// имя, номер и заметку.
class Guest {
  const Guest({
    required this.id,
    required this.fullName,
    this.phone,
    this.notes,
    this.visitsCount = 0,
    this.totalSpent = 0,
  });

  final String id;
  final String fullName;
  final String? phone;
  final String? notes;
  final int visitsCount;
  final double totalSpent;

  factory Guest.fromJson(Map<String, dynamic> json) => Guest(
    id: '${json['id']}',
    fullName: (json['fullName'] as String?) ?? '',
    phone: (json['phone'] as String?)?.trim().isEmpty ?? true
        ? null
        : json['phone'] as String,
    notes: (json['notes'] as String?)?.trim().isEmpty ?? true
        ? null
        : json['notes'] as String,
    visitsCount: (json['visitsCount'] as num?)?.toInt() ?? 0,
    totalSpent: parseApiDecimal(json['totalSpent']),
  );
}

/// Страница справочника: сколько всего — чтобы показать «ещё N».
class GuestPage {
  const GuestPage({required this.items, required this.total});

  final List<Guest> items;
  final int total;

  factory GuestPage.fromJson(Map<String, dynamic> json) => GuestPage(
    items: ((json['items'] as List?) ?? const [])
        .map((item) => Guest.fromJson(item as Map<String, dynamic>))
        .toList(),
    total: (json['total'] as num?)?.toInt() ?? 0,
  );
}

/// Гость, которого филиал уже знает по номеру телефона.
///
/// Собирается боксом из трёх мест разом — прошлых заказов филиала, его
/// справочника клиентов и общего справочника гостей сайта, — поэтому кассе
/// всё равно, откуда именно пришло имя и адрес.
class GuestHit {
  const GuestHit({
    required this.phone,
    this.name,
    this.address,
    this.ordersHere = 0,
    this.lastVisitAt,
  });

  factory GuestHit.fromJson(Map<String, dynamic> json) => GuestHit(
    phone: (json['phone'] ?? '').toString(),
    name: (json['name'] as String?)?.trim().isEmpty ?? true
        ? null
        : (json['name'] as String).trim(),
    address: (json['address'] as String?)?.trim().isEmpty ?? true
        ? null
        : (json['address'] as String).trim(),
    ordersHere: (json['ordersHere'] as num?)?.toInt() ?? 0,
    lastVisitAt: json['lastVisitAt'] == null
        ? null
        : DateTime.tryParse(json['lastVisitAt'].toString())?.toLocal(),
  );

  final String phone;
  final String? name;
  final String? address;

  /// Сколько раз этот номер ел именно здесь. Ноль у гостя, который известен
  /// только по сайту, — и это честнее, чем промолчать.
  final int ordersHere;
  final DateTime? lastVisitAt;

  /// Чем подписать строку подсказки под именем.
  String get subtitle => phone;
}

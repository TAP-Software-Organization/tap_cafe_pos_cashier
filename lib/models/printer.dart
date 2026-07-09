class Printer {
  const Printer({
    this.id,
    required this.name,
    required this.ip,
    required this.isKitchen,
  });

  final int? id;
  final String name;
  final String ip;
  final bool isKitchen;

  factory Printer.fromJson(Map<String, dynamic> json) {
    return Printer(
      id: json['id'] as int?,
      name: (json['name'] as String?) ?? '',
      ip: (json['ip'] as String?) ?? '',
      isKitchen: (json['isKitchen'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'name': name,
        'ip': ip,
        'isKitchen': isKitchen,
      };
}

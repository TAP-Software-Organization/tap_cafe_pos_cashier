/// Принтер чеков у одной из касс филиала.
///
/// К одному боксу подключено несколько касс, и у каждой рядом свой принтер.
/// Раньше счёт печатался только на «принтер чеков филиала» — теперь касса
/// выбирает свой из этого списка (`/settings/receipt-printers`), а принтер
/// филиала остаётся принтером по умолчанию.
class ReceiptPrinter {
  const ReceiptPrinter({
    this.id,
    required this.name,
    this.printerIp = '',
    this.printerPort = defaultPort,
    this.printerModel = 'xprinter',
    this.paperWidth = 80,
    this.language = 'ru',
    this.isCourier = false,
    this.isActive = true,
  });

  static const int defaultPort = 9100;

  /// Null, пока принтер ещё не создан.
  final String? id;
  final String name;

  /// Пусто — адреса ещё нет.
  final String printerIp;
  final int printerPort;

  /// 'xprinter' (и большинство других) или 'zywell'.
  final String printerModel;

  /// 80 или 58 мм.
  final int paperWidth;

  /// 'ru', 'tm' или 'en'.
  final String language;

  /// На этом принтере печатается чек курьеру для доставки. Такой у филиала
  /// один: бокс снимает отметку со старого, когда ставят новую.
  final bool isCourier;
  final bool isActive;

  bool get hasPrinter => printerIp.trim().isNotEmpty;

  String get address => hasPrinter ? '$printerIp:$printerPort' : '';

  factory ReceiptPrinter.fromJson(Map<String, dynamic> json) {
    final model = json['printerModel'] as String?;
    final width = (json['paperWidth'] as num?)?.toInt();
    return ReceiptPrinter(
      id: json['id'] as String?,
      name: (json['name'] as String?) ?? '',
      printerIp: (json['printerIp'] as String?) ?? '',
      printerPort: (json['printerPort'] as num?)?.toInt() ?? defaultPort,
      printerModel: model == 'zywell' ? 'zywell' : 'xprinter',
      paperWidth: width == 58 ? 58 : 80,
      language: (json['language'] as String?) ?? 'ru',
      isCourier: (json['isCourier'] as bool?) ?? false,
      isActive: (json['isActive'] as bool?) ?? true,
    );
  }

  /// Тело для POST и PATCH. Пустой адрес уходит как null: «принтера нет» —
  /// одно состояние, а не пустая строка.
  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'printerIp': hasPrinter ? printerIp.trim() : null,
    'printerPort': printerPort,
    'printerModel': printerModel,
    'paperWidth': paperWidth,
    'language': language,
    'isCourier': isCourier,
    'isActive': isActive,
  };

  ReceiptPrinter copyWith({
    String? name,
    String? printerIp,
    int? printerPort,
    String? printerModel,
    int? paperWidth,
    String? language,
    bool? isCourier,
    bool? isActive,
  }) => ReceiptPrinter(
    id: id,
    name: name ?? this.name,
    printerIp: printerIp ?? this.printerIp,
    printerPort: printerPort ?? this.printerPort,
    printerModel: printerModel ?? this.printerModel,
    paperWidth: paperWidth ?? this.paperWidth,
    language: language ?? this.language,
    isCourier: isCourier ?? this.isCourier,
    isActive: isActive ?? this.isActive,
  );
}

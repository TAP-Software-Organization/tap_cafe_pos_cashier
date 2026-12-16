import 'producible.dart';

/// A product as the receiving sheet needs it: what it is called, what it is
/// counted in, and what the cafe buys it by.
class StockProductOption {
  const StockProductOption({
    required this.id,
    required this.nameEn,
    required this.baseUnit,
    required this.units,
    this.nameRu,
    this.nameTm,
    this.onHand,
    this.lastPricePerBase,
    this.lastPriceAt,
  });

  final String id;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;

  /// What it sits on the shelf in: G, ML, PCS.
  final String baseUnit;

  /// The units it is bought in. Empty means it is bought as it is counted.
  final List<PurchaseUnit> units;

  /// What the cafe holds now, in the base unit. Null from a box before 1.1.7.
  final double? onHand;

  /// What one base unit cost on the last priced delivery. Null: never priced,
  /// or a box before 1.1.7.
  final double? lastPricePerBase;
  final DateTime? lastPriceAt;

  String name(String lang) => pickName(lang, nameEn, nameRu, nameTm);

  /// What a line starts with: the unit the cafe usually buys this by.
  PurchaseUnit? get defaultUnit => units.isEmpty
      ? null
      : units.firstWhere((u) => u.isDefault, orElse: () => units.first);

  factory StockProductOption.fromJson(Map<String, dynamic> json) {
    final base = json['baseUnit'] as String? ?? 'G';
    final last = json['lastPrice'];
    return StockProductOption(
      id: json['id'] as String,
      nameEn: json['nameEn'] as String,
      nameRu: json['nameRu'] as String?,
      nameTm: json['nameTm'] as String?,
      baseUnit: base,
      units: PurchaseUnit.withMetric(
        ((json['units'] as List<dynamic>?) ?? const [])
            .map((e) => PurchaseUnit.fromJson(e as Map<String, dynamic>))
            .toList(),
        base,
      ),
      onHand: json['onHand'] == null
          ? null
          : double.tryParse('${json['onHand']}'),
      lastPricePerBase: last is Map
          ? double.tryParse('${last['perBase']}')
          : null,
      lastPriceAt: last is Map ? DateTime.tryParse('${last['at']}') : null,
    );
  }
}

/// A unit the cafe buys in, and what one of them is worth on the shelf.
class PurchaseUnit {
  const PurchaseUnit({
    required this.id,
    required this.code,
    required this.factorToBase,
    required this.isDefault,
  });

  final String id;
  final String code;
  final double factorToBase;
  final bool isDefault;

  /// A unit the till made up, not one the box keeps: it has no id to send.
  bool get isVirtual => id.startsWith('metric:');

  /// Grams are bought by the kilo and millilitres by the litre: a product
  /// nobody gave a purchase unit still gets кг / л (Rasul, 5 Dec 2026). A
  /// unit of 1000 already on the product is that same thing.
  static List<PurchaseUnit> withMetric(List<PurchaseUnit> units, String base) {
    if (units.any((u) => u.factorToBase == 1000)) return units;
    final code = switch (base) {
      'G' => 'кг',
      'ML' => 'л',
      _ => null,
    };
    if (code == null) return units;
    return [
      ...units,
      PurchaseUnit(
        id: 'metric:$code',
        code: code,
        factorToBase: 1000,
        isDefault: !units.any((u) => u.isDefault),
      ),
    ];
  }

  factory PurchaseUnit.fromJson(Map<String, dynamic> json) => PurchaseUnit(
    id: json['id'] as String,
    code: json['code'] as String,
    factorToBase: double.tryParse('${json['factorToBase']}') ?? 1,
    isDefault: json['isPurchaseDefault'] as bool? ?? false,
  );
}

/// Who sells to this cafe.
class SupplierOption {
  const SupplierOption({required this.id, required this.name});

  final String id;
  final String name;

  factory SupplierOption.fromJson(Map<String, dynamic> json) =>
      SupplierOption(id: json['id'] as String, name: json['name'] as String);
}

/// Everything the receiving sheet needs to be filled in.
class ReceivingOptions {
  const ReceivingOptions({
    required this.products,
    required this.suppliers,
    this.places = const [],
  });

  final List<StockProductOption> products;
  final List<SupplierOption> suppliers;
  final List<StoragePlaceOption> places;

  factory ReceivingOptions.fromJson(Map<String, dynamic> json) =>
      ReceivingOptions(
        products: ((json['products'] as List<dynamic>?) ?? const [])
            .map((e) => StockProductOption.fromJson(e as Map<String, dynamic>))
            .toList(),
        suppliers: ((json['suppliers'] as List<dynamic>?) ?? const [])
            .map((e) => SupplierOption.fromJson(e as Map<String, dynamic>))
            .toList(),
        places: ((json['places'] as List<dynamic>?) ?? const [])
            .map((e) => StoragePlaceOption.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// A product with what the branch holds of it, and what that is worth.
class StockBalance {
  const StockBalance({
    required this.id,
    required this.nameEn,
    required this.unit,
    required this.onHand,
    required this.value,
    required this.low,
    this.nameRu,
    this.nameTm,
    this.minQty,
  });

  final String id;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;
  final String unit;
  final double onHand;

  /// What is on the shelf at what it has cost.
  final double value;

  /// Below the minimum the cafe set. Nobody set one: never low.
  final bool low;
  final double? minQty;

  String name(String lang) => pickName(lang, nameEn, nameRu, nameTm);

  static double _num(dynamic v) => v == null ? 0 : double.tryParse('$v') ?? 0;

  factory StockBalance.fromJson(Map<String, dynamic> json) => StockBalance(
    id: json['id'] as String,
    nameEn: json['nameEn'] as String,
    nameRu: json['nameRu'] as String?,
    nameTm: json['nameTm'] as String?,
    unit: json['baseUnit'] as String? ?? 'G',
    onHand: _num(json['onHand']),
    value: _num(json['value']),
    low: json['low'] as bool? ?? false,
    minQty: json['minQty'] == null ? null : _num(json['minQty']),
  );
}

/// Somewhere stock sits: the kitchen, the bar, the store room.
class StoragePlaceOption {
  const StoragePlaceOption({
    required this.id,
    required this.nameEn,
    required this.isDefault,
    this.nameRu,
    this.nameTm,
  });

  final String id;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;
  final bool isDefault;

  String name(String lang) => pickName(lang, nameEn, nameRu, nameTm);

  factory StoragePlaceOption.fromJson(Map<String, dynamic> json) =>
      StoragePlaceOption(
        id: json['id'] as String,
        nameEn: json['nameEn'] as String,
        nameRu: json['nameRu'] as String?,
        nameTm: json['nameTm'] as String?,
        isDefault: json['isDefault'] as bool? ?? false,
      );
}

/// A line of a stocktake sheet: one product, what the books say, what was
/// found (card #115).
class CountLine {
  const CountLine({
    required this.productId,
    required this.nameEn,
    required this.unit,
    required this.expectedQty,
    this.nameRu,
    this.nameTm,
    this.countedQty,
    this.reason,
    this.diffQty,
  });

  final String productId;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;
  final String unit;

  /// What the ledger says should be there — for the counter's eyes. What the
  /// difference is measured against is worked out again when the count is
  /// posted, because by then the shelf has moved and the sheet has not.
  final double expectedQty;

  /// What was actually found. Null until somebody writes a number down.
  final double? countedQty;
  final String? reason;

  /// Расхождение, с которым лист провели. Живёт только у проведённого: у
  /// черновика его ещё нет, и считать его на кассе нечем — разницу выводит
  /// бокс в момент проведения.
  final double? diffQty;

  String name(String lang) => pickName(lang, nameEn, nameRu, nameTm);

  static double _num(dynamic v) => v == null ? 0 : double.tryParse('$v') ?? 0;

  factory CountLine.fromJson(Map<String, dynamic> json) => CountLine(
    diffQty: json['diffQty'] == null ? null : _num(json['diffQty']),
    productId: json['productId'] as String,
    nameEn: json['nameEn'] as String? ?? '',
    nameRu: json['nameRu'] as String?,
    nameTm: json['nameTm'] as String?,
    unit: json['unit'] as String? ?? 'G',
    expectedQty: _num(json['expectedQty']),
    countedQty: json['countedQty'] == null ? null : _num(json['countedQty']),
    reason: json['reason'] as String?,
  );
}

/// A stocktake document.
class StockCount {
  const StockCount({
    required this.id,
    required this.status,
    required this.lines,
    this.storagePlaceId,
  });

  final String id;
  final String status;
  final String? storagePlaceId;
  final List<CountLine> lines;

  bool get isPosted => status == 'POSTED';

  factory StockCount.fromJson(Map<String, dynamic> json) => StockCount(
    id: json['id'] as String,
    status: json['status'] as String? ?? 'DRAFT',
    storagePlaceId: json['storagePlaceId'] as String?,
    lines: ((json['lines'] as List?) ?? const [])
        .map((e) => CountLine.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// Строка в списке проведённых пересчётов.
///
/// Пересчёт — единственное место, где человек правит книгу рукой, поэтому
/// список нужен не как отчёт, а как доказательство: когда считали, какое
/// место, сколько строк разошлось и кто считал (Расул, 15 дек 2026).
class StockCountSummary {
  const StockCountSummary({
    required this.id,
    required this.status,
    required this.countedAt,
    required this.typedLines,
    required this.differences,
    this.placeNameEn,
    this.placeNameRu,
    this.placeNameTm,
    this.countedBy,
    this.note,
  });

  final String id;
  final String status;
  final DateTime countedAt;

  /// Сколько строк вписали и сколько из них разошлось с книгой.
  final int typedLines;
  final int differences;

  /// Место хранения. Пусто — считали весь филиал.
  final String? placeNameEn;
  final String? placeNameRu;
  final String? placeNameTm;

  /// Кто считал. Пусто — учётка удалена или пересчёт пришёл из кабинета.
  final String? countedBy;
  final String? note;

  bool get isPosted => status == 'POSTED';

  /// Название места на языке кассы; пусто, если считали весь филиал.
  String? place(String lang) => placeNameEn == null
      ? null
      : pickName(lang, placeNameEn!, placeNameRu, placeNameTm);

  static String? _who(dynamic user) {
    if (user is! Map) return null;
    final name = user['username'] as String?;
    return (name == null || name.isEmpty) ? user['phone'] as String? : name;
  }

  factory StockCountSummary.fromJson(Map<String, dynamic> json) {
    final place = json['storagePlace'];
    return StockCountSummary(
      id: json['id'] as String,
      status: json['status'] as String? ?? 'DRAFT',
      countedAt:
          DateTime.tryParse('${json['countedAt']}')?.toLocal() ??
          DateTime.now(),
      typedLines: (json['typedLines'] as num?)?.toInt() ?? 0,
      differences: (json['differences'] as num?)?.toInt() ?? 0,
      placeNameEn: place is Map ? place['nameEn'] as String? : null,
      placeNameRu: place is Map ? place['nameRu'] as String? : null,
      placeNameTm: place is Map ? place['nameTm'] as String? : null,
      countedBy: _who(json['postedByUser']) ?? _who(json['createdByUser']),
      note: json['note'] as String?,
    );
  }
}

/// Строка в списке прошлых приходов.
///
/// Накладная — бумага поставщика, превращённая в остаток и в цену: из неё
/// считается себестоимость каждого блюда. Поэтому её надо уметь открыть и
/// перечитать — кто привёз, на какую сумму, кто принял (Расул, 16 дек 2026).
class SupplyInvoiceSummary {
  const SupplyInvoiceSummary({
    required this.id,
    required this.receivedAt,
    required this.total,
    required this.lines,
    this.number,
    this.supplier,
    this.placeNameEn,
    this.placeNameRu,
    this.placeNameTm,
    this.receivedBy,
    this.note,
    this.cancelled,
  });

  final String id;
  final DateTime receivedAt;
  final double total;
  final int lines;

  /// Номер бумажной накладной, если его вписали.
  final String? number;
  final String? supplier;
  final String? placeNameEn;
  final String? placeNameRu;
  final String? placeNameTm;
  final String? receivedBy;
  final String? note;

  /// Приход отменили в кабинете (16 дек 2026): товара и цены от него больше
  /// нет, а бумага осталась. Бокс до 1.1.45 об этом не говорит — тогда null.
  final InvoiceCancellation? cancelled;

  String? place(String lang) => placeNameEn == null
      ? null
      : pickName(lang, placeNameEn!, placeNameRu, placeNameTm);

  static double _num(dynamic v) => v == null ? 0 : double.tryParse('$v') ?? 0;

  static String? _who(dynamic user) {
    if (user is! Map) return null;
    final name = user['username'] as String?;
    return (name == null || name.isEmpty) ? user['phone'] as String? : name;
  }

  factory SupplyInvoiceSummary.fromJson(Map<String, dynamic> json) {
    final place = json['storagePlace'];
    final supplier = json['supplier'];
    return SupplyInvoiceSummary(
      id: json['id'] as String,
      receivedAt:
          DateTime.tryParse('${json['receivedAt']}')?.toLocal() ??
          DateTime.now(),
      total: _num(json['total']),
      lines: (json['lines'] as num?)?.toInt() ?? 0,
      number: json['number'] as String?,
      supplier: supplier is Map ? supplier['name'] as String? : null,
      placeNameEn: place is Map ? place['nameEn'] as String? : null,
      placeNameRu: place is Map ? place['nameRu'] as String? : null,
      placeNameTm: place is Map ? place['nameTm'] as String? : null,
      receivedBy: _who(json['createdByUser']),
      note: json['note'] as String?,
      cancelled: InvoiceCancellation.fromJson(json['cancelled']),
    );
  }
}

/// Кто, когда и почему отменил приход.
class InvoiceCancellation {
  const InvoiceCancellation({required this.at, this.by, this.note});

  final DateTime at;
  final String? by;
  final String? note;

  static InvoiceCancellation? fromJson(dynamic json) {
    if (json is! Map) return null;
    final at = DateTime.tryParse('${json['at']}');
    if (at == null) return null;
    return InvoiceCancellation(
      at: at.toLocal(),
      by: json['by'] as String?,
      note: json['note'] as String?,
    );
  }
}

/// Строка накладной: чем принимали, сколько и почём.
class SupplyInvoiceLine {
  const SupplyInvoiceLine({
    required this.productId,
    required this.nameEn,
    required this.enteredQty,
    required this.unitPrice,
    required this.lineTotal,
    required this.baseQty,
    required this.baseUnit,
    this.nameRu,
    this.nameTm,
    this.enteredUnit,
  });

  final String productId;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;

  /// То, что набрали руками: два мешка, а не пятьдесят тысяч граммов.
  final double enteredQty;
  final String? enteredUnit;
  final double unitPrice;
  final double lineTotal;

  /// И то же самое в единице, которой склад считает.
  final double baseQty;
  final String baseUnit;

  String name(String lang) => pickName(lang, nameEn, nameRu, nameTm);

  static double _num(dynamic v) => v == null ? 0 : double.tryParse('$v') ?? 0;

  factory SupplyInvoiceLine.fromJson(Map<String, dynamic> json) {
    final product = (json['product'] as Map?) ?? const {};
    return SupplyInvoiceLine(
      productId: json['productId'] as String,
      nameEn: product['nameEn'] as String? ?? '',
      nameRu: product['nameRu'] as String?,
      nameTm: product['nameTm'] as String?,
      enteredQty: _num(json['enteredQty']),
      enteredUnit: json['enteredUnit'] as String?,
      unitPrice: _num(json['unitPrice']),
      lineTotal: _num(json['lineTotal']),
      baseQty: _num(json['baseQty']),
      baseUnit: product['baseUnit'] as String? ?? 'G',
    );
  }
}

/// Накладная целиком.
class SupplyInvoiceFull {
  const SupplyInvoiceFull({required this.summary, required this.lines});

  final SupplyInvoiceSummary summary;
  final List<SupplyInvoiceLine> lines;

  factory SupplyInvoiceFull.fromJson(Map<String, dynamic> json) =>
      SupplyInvoiceFull(
        // В ответе на одну накладную `lines` — это сами строки, а в списке
        // их число: сводка считает их по длине.
        summary: SupplyInvoiceSummary.fromJson({
          ...json,
          'lines': ((json['lines'] as List?) ?? const []).length,
        }),
        lines: ((json['lines'] as List?) ?? const [])
            .map((e) => SupplyInvoiceLine.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

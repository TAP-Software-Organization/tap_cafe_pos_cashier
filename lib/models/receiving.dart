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
  });

  final String id;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;

  /// What it sits on the shelf in: G, ML, PCS.
  final String baseUnit;

  /// The units it is bought in. Empty means it is bought as it is counted.
  final List<PurchaseUnit> units;

  String name(String lang) => pickName(lang, nameEn, nameRu, nameTm);

  /// What a line starts with: the unit the cafe usually buys this by.
  PurchaseUnit? get defaultUnit => units.isEmpty
      ? null
      : units.firstWhere((u) => u.isDefault, orElse: () => units.first);

  factory StockProductOption.fromJson(Map<String, dynamic> json) => StockProductOption(
    id: json['id'] as String,
    nameEn: json['nameEn'] as String,
    nameRu: json['nameRu'] as String?,
    nameTm: json['nameTm'] as String?,
    baseUnit: json['baseUnit'] as String? ?? 'G',
    units: ((json['units'] as List<dynamic>?) ?? const [])
        .map((e) => PurchaseUnit.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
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

  factory ReceivingOptions.fromJson(Map<String, dynamic> json) => ReceivingOptions(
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

  factory StoragePlaceOption.fromJson(Map<String, dynamic> json) => StoragePlaceOption(
    id: json['id'] as String,
    nameEn: json['nameEn'] as String,
    nameRu: json['nameRu'] as String?,
    nameTm: json['nameTm'] as String?,
    isDefault: json['isDefault'] as bool? ?? false,
  );
}

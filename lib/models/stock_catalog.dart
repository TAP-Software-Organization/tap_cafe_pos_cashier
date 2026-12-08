import 'producible.dart' show pickName;

/// One line of the warehouse catalogue, as the till sees it (card #134).
///
/// The same row the cafe admin edits in the browser: a synced table carrying
/// this branch's id, so an ingredient named on the tablet is the ingredient
/// the cloud reports on. What a product costs and what is on hand are read
/// from the ledger, not kept on the row — the box and the cloud must not be
/// free to hold two different answers.
class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.nameEn,
    required this.baseUnit,
    required this.isActive,
    required this.isSemiFinished,
    required this.avgCost,
    required this.onHand,
    this.nameRu,
    this.nameTm,
    this.categoryId,
    this.storagePlaceId,
    this.minQty,
    this.plannedYield,
    this.usedIn = const ProductUsage(),
  });

  final String id;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;

  /// G, ML or PCS — what it is held and counted in.
  final String baseUnit;

  /// Which group of the catalogue it sits in. Null — it waits under «the
  /// rest», and so does a row whose group has been switched off: the id is
  /// kept either way, so switching a group back on puts its shelf back.
  final String? categoryId;

  /// Где кафе эту позицию держит — её дом, а не остаток. Пусто: кафе не
  /// сказало, и списки пишут об этом прямо. Позиция, принятая не в своё
  /// место, лежит не дома и никуда не пропадает: остаток по-прежнему сумма
  /// движений по всем местам.
  final String? storagePlaceId;

  /// Below this the branch is warned. Null: no warning.
  final double? minQty;

  /// What one run of its recipe is expected to yield. Only a batch has one.
  final double? plannedYield;

  final bool isActive;

  /// A product with a recipe. The recipe is the difference, not a flag.
  final bool isSemiFinished;

  final double avgCost;
  final double onHand;

  /// В скольких блюдах, добавках, комбо и заготовках эта позиция стоит.
  ///
  /// Считает бокс, одним проходом по картам: иначе справочник на 700 позиций
  /// спрашивал бы это по строке за раз.
  final ProductUsage usedIn;

  String name(String lang) => pickName(lang, nameEn, nameRu, nameTm);

  static double _num(dynamic v) => v == null ? 0 : double.tryParse('$v') ?? 0;

  factory CatalogProduct.fromJson(Map<String, dynamic> json) => CatalogProduct(
    id: json['id'] as String,
    nameEn: json['nameEn'] as String,
    nameRu: json['nameRu'] as String?,
    nameTm: json['nameTm'] as String?,
    baseUnit: json['baseUnit'] as String? ?? 'G',
    categoryId: json['categoryId'] as String?,
    storagePlaceId: json['storagePlaceId'] as String?,
    minQty: json['minQty'] == null ? null : _num(json['minQty']),
    plannedYield: json['plannedYield'] == null
        ? null
        : _num(json['plannedYield']),
    isActive: json['isActive'] as bool? ?? true,
    isSemiFinished: json['isSemiFinished'] as bool? ?? false,
    avgCost: _num(json['avgCost']),
    onHand: _num(json['onHand']),
    usedIn: ProductUsage.fromJson(json['usedIn']),
  );
}

/// Сколько раз позицию кладут: блюда, добавки, комбо, заготовки.
///
/// Зачем отдельно, а не одним числом: вывести позицию, на которой висит
/// двадцать блюд, и вывести ту, что стоит только в одной заготовке, — разные
/// решения, и человеку надо видеть, какое перед ним.
class ProductUsage {
  const ProductUsage({
    this.dishes = 0,
    this.extras = 0,
    this.combos = 0,
    this.products = 0,
  });

  final int dishes;
  final int extras;
  final int combos;
  final int products;

  int get total => dishes + extras + combos + products;

  /// Нигде не стоит — ни в одной карте. Повод спросить, зачем она на складе.
  bool get isUnused => total == 0;

  static int _int(Object? v) => v is int ? v : int.tryParse('$v') ?? 0;

  factory ProductUsage.fromJson(Object? raw) {
    if (raw is! Map) return const ProductUsage();
    return ProductUsage(
      dishes: _int(raw['dishes']),
      extras: _int(raw['extras']),
      combos: _int(raw['combos']),
      products: _int(raw['products']),
    );
  }
}

/// Один владелец карты, где позиция стоит: блюдо, добавка, комбо, заготовка.
class ProductUse {
  const ProductUse({
    required this.ownerKind,
    required this.ownerId,
    required this.nameEn,
    required this.grossQty,
    this.nameRu,
    this.nameTm,
    this.note,
    this.isActive = true,
  });

  /// DISH, DISH_SIZE, EXTRA, COMBO_OPTION или PRODUCT.
  final String ownerKind;
  final String ownerId;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;

  /// Уточнение к имени: размер порции у блюда, блюдо внутри комбо.
  final String? note;

  final bool isActive;

  /// Сколько уходит со склада на одну порцию.
  final double grossQty;

  String name(String lang) => pickName(lang, nameEn, nameRu, nameTm);

  static double _num(dynamic v) => v == null ? 0 : double.tryParse('$v') ?? 0;

  factory ProductUse.fromJson(Map<String, dynamic> json) => ProductUse(
    ownerKind: json['ownerKind'] as String? ?? 'DISH',
    ownerId: json['ownerId'] as String? ?? '',
    nameEn: json['nameEn'] as String? ?? '',
    nameRu: json['nameRu'] as String?,
    nameTm: json['nameTm'] as String?,
    note: json['note'] as String?,
    isActive: json['isActive'] as bool? ?? true,
    grossQty: _num(json['grossQty']),
  );
}

/// A tech card as it comes back from the box: what one of something takes out
/// of the store room, and what that costs at today's average.
class CatalogRecipe {
  const CatalogRecipe({required this.lines, required this.cost});

  final List<CatalogRecipeLine> lines;
  final double cost;

  static double _num(dynamic v) => v == null ? 0 : double.tryParse('$v') ?? 0;

  factory CatalogRecipe.fromJson(Map<String, dynamic> json) => CatalogRecipe(
    lines: ((json['lines'] as List<dynamic>?) ?? const [])
        .map((e) => CatalogRecipeLine.fromJson(e as Map<String, dynamic>))
        .toList(),
    cost: _num(json['cost']),
  );
}

class CatalogRecipeLine {
  const CatalogRecipeLine({
    required this.productId,
    required this.grossQty,
    required this.cost,
    this.nameEn,
    this.nameRu,
    this.nameTm,
    this.baseUnit,
  });

  final String productId;

  /// What one portion takes off the shelf, and what the cost is counted from.
  final double grossQty;

  final double cost;
  final String? nameEn;
  final String? nameRu;
  final String? nameTm;
  final String? baseUnit;

  String name(String lang) => pickName(lang, nameEn ?? '', nameRu, nameTm);

  static double _num(dynamic v) => v == null ? 0 : double.tryParse('$v') ?? 0;

  factory CatalogRecipeLine.fromJson(Map<String, dynamic> json) {
    final product = json['product'] as Map<String, dynamic>?;
    return CatalogRecipeLine(
      productId: json['productId'] as String,
      grossQty: _num(json['grossQty']),
      cost: _num(json['cost']),
      nameEn: product?['nameEn'] as String?,
      nameRu: product?['nameRu'] as String?,
      nameTm: product?['nameTm'] as String?,
      baseUnit: product?['baseUnit'] as String?,
    );
  }
}

/// A group the catalogue is sorted into: «Beer», «Vegetables and fruit».
///
/// The cafe's own shelf labels, not a list we hand them: a bar of 700 bottles
/// and a kitchen of 700 ingredients are the same flat list until the cafe says
/// where things belong. Switching one off is not deleting it — the products
/// keep its id and wait under «the rest», so the grouping comes back whole.
class CatalogCategory {
  const CatalogCategory({
    required this.id,
    required this.nameEn,
    required this.sortOrder,
    required this.isActive,
    this.nameRu,
    this.nameTm,
  });

  final String id;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;

  /// Where it sits in the list. The cafe's order, not the alphabet: drinks are
  /// read in the order the bar pours them.
  final int sortOrder;

  final bool isActive;

  String name(String lang) => pickName(lang, nameEn, nameRu, nameTm);

  factory CatalogCategory.fromJson(Map<String, dynamic> json) =>
      CatalogCategory(
        id: json['id'] as String,
        nameEn: json['nameEn'] as String,
        nameRu: json['nameRu'] as String?,
        nameTm: json['nameTm'] as String?,
        sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
        isActive: json['isActive'] as bool? ?? true,
      );
}

/// Whose name goes on a delivery note.
class CatalogSupplier {
  const CatalogSupplier({
    required this.id,
    required this.name,
    required this.isActive,
    this.phone,
    this.note,
  });

  final String id;
  final String name;
  final String? phone;
  final String? note;

  /// Switched off, they stay on old invoices but are not offered on new ones.
  final bool isActive;

  factory CatalogSupplier.fromJson(Map<String, dynamic> json) =>
      CatalogSupplier(
        id: json['id'] as String,
        name: json['name'] as String,
        phone: json['phone'] as String?,
        note: json['note'] as String?,
        isActive: json['isActive'] as bool? ?? true,
      );
}

/// Where stock sits: the store room, the kitchen, the bar.
class CatalogPlace {
  const CatalogPlace({
    required this.id,
    required this.nameEn,
    required this.isDefault,
    required this.isActive,
    this.nameRu,
    this.nameTm,
    this.warehouseId,
    this.warehouseEn,
    this.warehouseRu,
    this.warehouseTm,
  });

  final String id;
  final String nameEn;
  final String? nameRu;
  final String? nameTm;

  /// Where a delivery lands unless the person taking it says otherwise.
  /// Set when the branch's first place is created and not edited here:
  /// moving it is a decision about where goods arrive, not a rename.
  final bool isDefault;

  final bool isActive;

  /// The warehouse this place is in (card #138). A cafe with one warehouse
  /// never needs to know; a cafe with a cellar as well as a kitchen store
  /// would otherwise see two lists of names with nothing to tell them apart.
  final String? warehouseId;
  final String? warehouseEn;
  final String? warehouseRu;
  final String? warehouseTm;

  String name(String lang) => pickName(lang, nameEn, nameRu, nameTm);

  String? warehouseName(String lang) => warehouseEn == null
      ? null
      : pickName(lang, warehouseEn!, warehouseRu, warehouseTm);

  factory CatalogPlace.fromJson(Map<String, dynamic> json) => CatalogPlace(
    id: json['id'] as String,
    nameEn: json['nameEn'] as String,
    nameRu: json['nameRu'] as String?,
    nameTm: json['nameTm'] as String?,
    isDefault: json['isDefault'] as bool? ?? false,
    isActive: json['isActive'] as bool? ?? true,
    warehouseId: json['warehouseId'] as String?,
    warehouseEn:
        (json['warehouse'] as Map<String, dynamic>?)?['nameEn'] as String?,
    warehouseRu:
        (json['warehouse'] as Map<String, dynamic>?)?['nameRu'] as String?,
    warehouseTm:
        (json['warehouse'] as Map<String, dynamic>?)?['nameTm'] as String?,
  );
}

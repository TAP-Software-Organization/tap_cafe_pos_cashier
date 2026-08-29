import '../models/menu_combo.dart';
import '../models/menu_dish.dart';
import '../models/menu_extra.dart';
import 'uuid_int_mapper.dart';

/// Shared UUID ↔ int id maps used by [MenuBloc] (for UI models) and
/// cart/order flows (to resolve UUIDs again when submitting orders).
///
/// Dishes and combos share one int id space ([productIds]) so a Product.id
/// never collides between a dish and a combo.
class MenuIdRegistry {
  MenuIdRegistry._();

  static final MenuIdRegistry instance = MenuIdRegistry._();

  final UuidIntMapper categoryIds = UuidIntMapper();
  final UuidIntMapper productIds = UuidIntMapper();
  final UuidIntMapper extraIds = UuidIntMapper();

  /// Full combo objects keyed by UUID.
  final Map<String, MenuCombo> combosById = {};

  /// All dishes keyed by UUID (for resolving combo option labels).
  final Map<String, MenuDish> dishesById = {};

  void registerCombos(Iterable<MenuCombo> combos) {
    combosById
      ..clear()
      ..addEntries(combos.map((c) => MapEntry(c.id, c)));

    // Nested option.dish may omit extras; prefer the richer payload when
    // merging into dishesById so combo extras resolve via extrasForDish.
    for (final combo in combos) {
      for (final slot in combo.slots) {
        for (final option in slot.options) {
          final dish = option.dish;
          if (dish == null) continue;
          final existing = dishesById[dish.id];
          if (existing == null ||
              (dish.extras.isNotEmpty &&
                  dish.extras.length >= existing.extras.length)) {
            dishesById[dish.id] = dish;
          }
        }
      }
    }
  }

  void registerDishes(Iterable<MenuDish> dishes) {
    dishesById
      ..clear()
      ..addEntries(dishes.map((d) => MapEntry(d.id, d)));
  }

  String? productUuidFor(int productId) => productIds.uuidFor(productId);

  /// The catalog extra behind an order line's extra, so it can be shown in the
  /// language the console is in. Order lines snapshot the English name.
  MenuExtra? extraById(String extraId) {
    for (final dish in dishesById.values) {
      for (final extra in dish.extras) {
        if (extra.id == extraId) return extra;
      }
    }
    return null;
  }

  /// An order line's extra in [lang], falling back to the English name the
  /// order recorded when the extra has since left the menu.
  String extraNameOrSnapshot(String? extraId, String snapshot, String lang) {
    if (extraId == null) return snapshot;
    return extraById(extraId) == null
        ? snapshot
        : extraDisplayName(extraId, lang);
  }

  MenuCombo? comboForProductId(int productId) {
    final uuid = productIds.uuidFor(productId);
    if (uuid == null) return null;
    return combosById[uuid];
  }

  bool isComboProduct(int productId) => comboForProductId(productId) != null;

  bool isDishProduct(int productId) {
    final uuid = productIds.uuidFor(productId);
    if (uuid == null) return false;
    return !combosById.containsKey(uuid);
  }

  String dishDisplayName(String dishId, String lang) {
    final dish = dishesById[dishId];
    if (dish == null) return dishId;
    switch (lang) {
      case 'tm':
        return (dish.nameTm?.trim().isNotEmpty == true)
            ? dish.nameTm!
            : dish.name;
      case 'ru':
        return (dish.nameRu?.trim().isNotEmpty == true)
            ? dish.nameRu!
            : dish.name;
      case 'en':
        return (dish.nameEn?.trim().isNotEmpty == true)
            ? dish.nameEn!
            : dish.name;
      default:
        return dish.name;
    }
  }

  List<MenuExtra> extrasForDish(String dishId) {
    final dish = dishesById[dishId];
    if (dish == null) return const [];
    return dish.extras.where((e) => e.isActive).toList();
  }

  String extraDisplayName(String extraId, String lang) {
    for (final dish in dishesById.values) {
      for (final extra in dish.extras) {
        if (extra.id != extraId) continue;
        switch (lang) {
          case 'tm':
            return (extra.nameTm?.trim().isNotEmpty == true)
                ? extra.nameTm!
                : extra.name;
          case 'ru':
            return (extra.nameRu?.trim().isNotEmpty == true)
                ? extra.nameRu!
                : extra.name;
          case 'en':
            return (extra.nameEn?.trim().isNotEmpty == true)
                ? extra.nameEn!
                : extra.name;
          default:
            return extra.name;
        }
      }
    }
    return extraId;
  }

  double extraPriceDelta(String extraId) {
    for (final dish in dishesById.values) {
      for (final extra in dish.extras) {
        if (extra.id == extraId) return extra.priceDelta;
      }
    }
    return 0;
  }
}

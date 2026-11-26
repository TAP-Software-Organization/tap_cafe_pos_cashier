import 'dart:async';
import 'package:tap_console/models/category.dart';
import 'package:tap_console/models/menu_category.dart';
import 'package:tap_console/models/menu_combo.dart';
import 'package:tap_console/models/menu_dish.dart';
import 'package:tap_console/models/menu_extra.dart';
import 'package:tap_console/models/menu_promotion.dart';
import 'package:tap_console/models/modificator.dart';
import 'package:tap_console/models/product.dart';
import 'package:tap_console/utils/menu_id_registry.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/services.dart';
import 'menu_event.dart';
import 'menu_state.dart';
import '../../services/socket_service.dart';

class MenuBloc extends Bloc<MenuEvent, MenuState> {
  final MenuApiService _menuApiService;
  final MenuIdRegistry _ids;

  /// Sentinel UUID for the synthetic "Combos" category shown in the menu.
  static const String combosCategoryUuid =
      '00000000-0000-0000-0000-00000000c0mb';

  /// Sentinel UUID for the synthetic "Promotions" category shown after Combos.
  static const String promotionsCategoryUuid =
      '00000000-0000-0000-0000-0000000pr0mo';

  MenuBloc({
    MenuApiService? menuApiService,
    MenuIdRegistry? idRegistry,
    SocketService? socketService,
  }) : _menuApiService = menuApiService ?? MenuApiService(),
       _ids = idRegistry ?? MenuIdRegistry.instance,
       super(const MenuState()) {
    on<MenuLoadCategories>(_onLoadCategories);
    // The kitchen says a dish ran out, or somebody puts one back. A cashier
    // reading a menu that still lists it will key in an order the till then
    // refuses, which looks like the till being broken.
    _menuChanges = (socketService ?? SocketService.instance).eventStream.listen(
      (payload) {
        if (payload['type'] == 'MENU_CHANGED') add(const MenuLoadCategories());
      },
    );
  }

  StreamSubscription<Map<String, dynamic>>? _menuChanges;

  @override
  Future<void> close() {
    _menuChanges?.cancel();
    return super.close();
  }

  Future<void> _onLoadCategories(
    MenuLoadCategories event,
    Emitter<MenuState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final catalog = await _menuApiService.getCatalog();

      final activeCategories =
          catalog.categories.where((c) => c.isActive).toList()
            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

      final allDishes = <MenuDish>[];
      final allCombosById = <String, MenuCombo>{};

      for (final category in activeCategories) {
        allDishes.addAll(category.dishes);
        for (final combo in category.combos) {
          if (combo.isActive && combo.deletedAt == null) {
            allCombosById[combo.id] = combo;
          }
        }
      }

      for (final combo in catalog.combos) {
        if (combo.isActive && combo.deletedAt == null) {
          allCombosById.putIfAbsent(combo.id, () => combo);
        }
      }

      _ids.registerDishes(allDishes);
      _ids.registerCombos(allCombosById.values);

      final allCombos = allCombosById.values.toList();
      final categories = activeCategories.map(_toCategory).toList();
      if (allCombos.isNotEmpty) {
        categories.add(_toCombosCategory(allCombos));
      }
      if (catalog.promotions.isNotEmpty) {
        categories.add(_toPromotionsCategory(catalog.promotions));
      }

      emit(
        state.copyWith(
          categories: categories,
          combos: allCombos,
          isLoading: false,
          clearError: true,
        ),
      );
    } catch (e) {
      // Swallowing this left the menu on a spinner for ever, which is how a
      // failed load, an empty catalog and a slow one all came to look alike.
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Category _toCategory(MenuCategory menuCategory) {
    final products = <Product>[
      ...menuCategory.dishes.where((dish) => dish.isActive).map(_toProduct),
      ...menuCategory.combos
          .where((combo) => combo.isActive && combo.deletedAt == null)
          .map(_toComboProduct),
    ];

    return Category(
      id: _ids.categoryIds.idFor(menuCategory.id),
      name: menuCategory.name,
      nameTm: menuCategory.nameTm,
      nameRu: menuCategory.nameRu,
      nameEn: menuCategory.nameEn,
      products: products,
      isAvailable: true,
      sectionOffers: menuCategory.promotions,
    );
  }

  Category _toCombosCategory(List<MenuCombo> combos) {
    return Category(
      id: _ids.categoryIds.idFor(combosCategoryUuid),
      name: 'Комбо',
      nameTm: 'Combo',
      nameRu: 'Комбо',
      nameEn: 'Combos',
      products: combos.map(_toComboProduct).toList(),
      isAvailable: true,
    );
  }

  /// Virtual category with active promotions (shown after Combos). Carries no
  /// products — its content is the promotions list, rendered as cards.
  Category _toPromotionsCategory(List<MenuPromotion> promotions) {
    return Category(
      id: _ids.categoryIds.idFor(promotionsCategoryUuid),
      name: 'Акции',
      nameTm: 'Aksiýalar',
      nameRu: 'Акции',
      nameEn: 'Offers',
      products: const [],
      isAvailable: true,
      promotions: promotions,
    );
  }

  Product _toProduct(MenuDish dish) {
    return Product(
      id: _ids.productIds.idFor(dish.id),
      name: dish.name,
      nameTm: dish.nameTm,
      nameRu: dish.nameRu,
      nameEn: dish.nameEn,
      price: dish.price,
      imageUrl: dish.imageUrl,
      // What the kitchen can still make, by the stock ledger (card #115):
      // still on screen, no longer orderable.
      isAvailable: dish.isAvailable,
      promoPrice: dish.promoPrice,
      promoDiscountPercent: dish.promoDiscountPercent,
      badge: dish.badge,
      offer: dish.offer,
      modificators: dish.extras
          .where((extra) => extra.isActive && extra.isAvailable)
          .map(_toModificator)
          .toList(),
      variants: dish.variants,
    );
  }

  Product _toComboProduct(MenuCombo combo) {
    return Product(
      id: _ids.productIds.idFor(combo.id),
      name: combo.name,
      nameTm: combo.nameTm,
      nameRu: combo.nameRu,
      nameEn: combo.nameEn,
      price: combo.basePrice,
      imageUrl: combo.imageUrl,
      isAvailable: true,
    );
  }

  Modificator _toModificator(MenuExtra extra) {
    return Modificator(
      id: _ids.extraIds.idFor(extra.id),
      nameTm: extra.nameTm ?? '',
      nameRu: extra.nameRu ?? '',
      nameEn: extra.nameEn ?? '',
      name: extra.name,
      price: extra.priceDelta,
      isActive: extra.isActive,
    );
  }
}

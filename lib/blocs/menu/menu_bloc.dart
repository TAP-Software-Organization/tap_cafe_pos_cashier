import 'package:baytown_admin/models/category.dart';
import 'package:baytown_admin/models/menu_category.dart';
import 'package:baytown_admin/models/menu_dish.dart';
import 'package:baytown_admin/models/menu_extra.dart';
import 'package:baytown_admin/models/modificator.dart';
import 'package:baytown_admin/models/product.dart';
import 'package:baytown_admin/utils/uuid_int_mapper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/services.dart';
import 'menu_event.dart';
import 'menu_state.dart';

class MenuBloc extends Bloc<MenuEvent, MenuState> {
  final MenuApiService _menuApiService;

  // Existing Category/Product/Modificator (and the cart/order flow built on
  // top of them) use int ids. The new menu API returns UUIDs, so we keep a
  // stable in-memory mapping for display/cart purposes.
  final UuidIntMapper _categoryIds = UuidIntMapper();
  final UuidIntMapper _dishIds = UuidIntMapper();
  final UuidIntMapper _extraIds = UuidIntMapper();

  MenuBloc({MenuApiService? menuApiService})
    : _menuApiService = menuApiService ?? MenuApiService(),
      super(const MenuState()) {
    on<MenuLoadCategories>(_onLoadCategories);
  }

  Future<void> _onLoadCategories(
    MenuLoadCategories event,
    Emitter<MenuState> emit,
  ) async {
    try {
      final catalog = await _menuApiService.getCatalog();

      final activeCategories =
          catalog.categories.where((c) => c.isActive).toList()
            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

      final categories = activeCategories.map((menuCategory) {
        return _toCategory(menuCategory);
      }).toList();

      emit(state.copyWith(categories: categories, combos: catalog.combos));
    } catch (e) {
      print(e);
      // Silently fail - categories will be loaded with products
    }
  }

  Category _toCategory(MenuCategory menuCategory) {
    final products = menuCategory.dishes
        .where((dish) => dish.isActive && !dish.isStoplisted)
        .map(_toProduct)
        .toList();

    return Category(
      id: _categoryIds.idFor(menuCategory.id),
      name: menuCategory.name,
      products: products,
      isAvailable: true,
    );
  }

  Product _toProduct(MenuDish dish) {
    return Product(
      id: _dishIds.idFor(dish.id),
      name: dish.name,
      price: dish.price,
      isAvailable: true,
      modificators: dish.extras
          .where((extra) => extra.isActive)
          .map(_toModificator)
          .toList(),
    );
  }

  Modificator _toModificator(MenuExtra extra) {
    return Modificator(
      id: _extraIds.idFor(extra.id),
      // The API only gives a single name; leave the per-language fields
      // empty so display falls back to `name` for every language.
      nameTm: '',
      nameRu: '',
      nameEn: '',
      name: extra.name,
      price: extra.priceDelta,
    );
  }
}

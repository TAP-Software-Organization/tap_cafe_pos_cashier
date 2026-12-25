import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/models.dart';
import '../../services/services.dart';
import '../../utils/menu_id_registry.dart';
import 'menu_control_event.dart';
import 'menu_control_state.dart';

class MenuControlBloc extends Bloc<MenuControlEvent, MenuControlState> {
  final MenuControlApiService _apiService;
  final PrintersApiService _printersApiService;

  /// Склад — ради фудкоста рядом с блюдом (17 дек 2026).
  final StockApiService _stockApiService;
  final MenuIdRegistry _ids;

  MenuControlBloc({
    MenuControlApiService? apiService,
    PrintersApiService? printersApiService,
    StockApiService? stockApiService,
    MenuIdRegistry? idRegistry,
  }) : _apiService = apiService ?? MenuControlApiService(),
       _printersApiService = printersApiService ?? PrintersApiService(),
       _stockApiService = stockApiService ?? StockApiService(),
       _ids = idRegistry ?? MenuIdRegistry.instance,
       super(const MenuControlState()) {
    on<MenuControlFetchCategories>(_onFetchCategories);
    on<MenuControlFetchFoodCosts>(_onFetchFoodCosts);
    on<MenuControlFetchExtras>(_onFetchExtras);
    on<MenuControlFetchCombos>(_onFetchCombos);
    on<MenuControlCreateExtra>(_onCreateExtra);
    on<MenuControlUpdateExtra>(_onUpdateExtra);
    on<MenuControlCreateCombo>(_onCreateCombo);
    on<MenuControlUpdateCombo>(_onUpdateCombo);
    on<MenuControlSaveComboEdit>(_onSaveComboEdit);
    on<MenuControlCreateProduct>(_onCreateProduct);
    on<MenuControlUpdateProduct>(_onUpdateProduct);
    on<MenuControlDeleteProduct>(_onDeleteProduct);
    on<MenuControlToggleAvailability>(_onToggleAvailability);
    on<MenuControlReorderProducts>(_onReorderProducts);
    on<MenuControlAddCategory>(_onAddCategory);
    on<MenuControlUpdateCategoryName>(_onUpdateCategoryName);
    on<MenuControlSetCategoryParent>(_onSetCategoryParent);
    on<MenuControlCancelEditCategory>(_onCancelEditCategory);
    on<MenuControlStartEditingCategory>(_onStartEditingCategory);
    on<MenuControlReorderCategories>(_onReorderCategories);
    on<MenuControlDeleteCategory>(_onDeleteCategory);
    on<MenuControlToggleCategoryAvailability>(_onToggleCategoryAvailability);
    on<MenuControlSetComboActive>(_onSetComboActive);
    on<MenuControlAddDishesToCategory>(_onAddDishesToCategory);
  }

  String _resolveNameEn(String nameEn, String nameRu, String nameTm) {
    if (nameEn.trim().isNotEmpty) return nameEn.trim();
    if (nameRu.trim().isNotEmpty) return nameRu.trim();
    return nameTm.trim();
  }

  /// Stations are for one field of the dish editor, so a branch that has none
  /// — or a read that fails — must not take the whole menu down with it.
  Future<List<Printer>> _loadStations() async {
    try {
      return await _printersApiService.fetchAll();
    } catch (_) {
      return const [];
    }
  }

  Future<
    ({
      List<Category> categories,
      List<MenuDish> dishes,
      List<Modificator> extras,
      List<Printer> stations,
    })
  >
  _loadMenuData() async {
    final results = await Future.wait([
      _apiService.fetchCategories(),
      _apiService.fetchDishes(),
      _apiService.fetchExtras(),
      _loadStations(),
    ]);

    final apiCategories = results[0] as List<MenuCategory>;
    final apiDishes = results[1] as List<MenuDish>;
    final apiExtras = results[2] as List<MenuExtra>;
    final stations = results[3] as List<Printer>;

    final extras = apiExtras.map(_toModificator).toList();
    final extrasByUuid = _extrasByUuid(extras);
    final dishesByCategory = _groupDishesByCategory(apiDishes);

    final sorted = List<MenuCategory>.from(apiCategories)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    final categories = sorted
        .map(
          (category) => _toCategory(
            category,
            dishes: dishesByCategory[category.id] ?? const [],
            extrasByUuid: extrasByUuid,
          ),
        )
        .toList();

    return (
      categories: categories,
      dishes: apiDishes,
      extras: extras,
      stations: stations,
    );
  }

  Future<void> _onFetchCategories(
    MenuControlFetchCategories event,
    Emitter<MenuControlState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: null));

    try {
      final data = await _loadMenuData();

      emit(
        state.copyWith(
          categories: data.categories,
          extras: data.extras,
          dishes: data.dishes,
          stations: data.stations,
          isLoading: false,
          error: null,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  /// Фудкост блюд (Расул, 17 дек 2026).
  ///
  /// Молча: цифра эта — приписка к списку, и если старый бокс такого адреса
  /// не знает или склад недоступен, список блюд должен открыться как ни в чём
  /// не бывало. Ошибку в state не кладём, иначе экран покажет красное
  /// сообщение там, где ничего не сломалось.
  Future<void> _onFetchFoodCosts(
    MenuControlFetchFoodCosts event,
    Emitter<MenuControlState> emit,
  ) async {
    try {
      final rows = await _stockApiService.dishCosts();
      if (rows.isEmpty) return;
      emit(state.copyWith(foodCosts: {for (final row in rows) row.id: row}));
    } catch (_) {
      // Молчим: см. выше.
    }
  }

  Future<void> _onFetchExtras(
    MenuControlFetchExtras event,
    Emitter<MenuControlState> emit,
  ) async {
    emit(state.copyWith(isLoadingExtras: true, error: null));

    try {
      final apiExtras = await _apiService.fetchExtras();
      final extras = apiExtras.map(_toModificator).toList();

      emit(state.copyWith(extras: extras, isLoadingExtras: false, error: null));
    } catch (e) {
      emit(state.copyWith(isLoadingExtras: false, error: e.toString()));
    }
  }

  Future<void> _onFetchCombos(
    MenuControlFetchCombos event,
    Emitter<MenuControlState> emit,
  ) async {
    emit(state.copyWith(isLoadingCombos: true, clearError: true));

    try {
      final combos = await _apiService.fetchCombos();
      emit(
        state.copyWith(
          combos: combos,
          isLoadingCombos: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoadingCombos: false, error: e.toString()));
    }
  }

  Future<void> _onCreateCombo(
    MenuControlCreateCombo event,
    Emitter<MenuControlState> emit,
  ) async {
    emit(state.copyWith(isCreating: true, clearError: true));

    try {
      await _apiService.createCombo(
        nameEn: event.nameEn,
        nameRu: event.nameRu,
        nameTm: event.nameTm,
        basePrice: event.basePrice,
        categoryIds: event.categoryIds,
        slots: event.slots,
        imageId: event.imageId,
      );

      final combos = await _apiService.fetchCombos();
      emit(state.copyWith(combos: combos, isCreating: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isCreating: false, error: e.toString()));
    }
  }

  Future<void> _onUpdateCombo(
    MenuControlUpdateCombo event,
    Emitter<MenuControlState> emit,
  ) async {
    emit(state.copyWith(isUpdating: true, clearError: true));

    try {
      await _apiService.updateCombo(
        id: event.comboId,
        nameEn: event.nameEn,
        nameRu: event.nameRu,
        nameTm: event.nameTm,
        basePrice: event.basePrice,
        isActive: event.isActive,
        categoryIds: event.categoryIds,
        imageId: event.imageId,
      );

      final combos = await _apiService.fetchCombos();
      emit(state.copyWith(combos: combos, isUpdating: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isUpdating: false, error: e.toString()));
    }
  }

  Future<void> _onSetComboActive(
    MenuControlSetComboActive event,
    Emitter<MenuControlState> emit,
  ) async {
    emit(state.copyWith(isUpdating: true, clearError: true));

    try {
      final updated = await _apiService.setComboActive(
        id: event.comboId,
        isActive: event.isActive,
      );
      final combos = state.combos
          .map((combo) => combo.id == updated.id ? updated : combo)
          .toList();
      emit(state.copyWith(combos: combos, isUpdating: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isUpdating: false, error: e.toString()));
    }
  }

  Future<void> _onSaveComboEdit(
    MenuControlSaveComboEdit event,
    Emitter<MenuControlState> emit,
  ) async {
    emit(state.copyWith(isUpdating: true, clearError: true));

    try {
      await _apiService.updateCombo(
        id: event.comboId,
        nameEn: event.nameEn,
        nameRu: event.nameRu,
        nameTm: event.nameTm,
        basePrice: event.basePrice,
        isActive: event.isActive,
        categoryIds: event.categoryIds,
        imageId: event.imageId,
      );

      for (final slotId in event.slotIdsToDelete) {
        await _apiService.deleteComboSlot(
          comboId: event.comboId,
          slotId: slotId,
        );
      }

      for (final slot in event.slotsToUpdate) {
        await _apiService.updateComboSlot(
          comboId: event.comboId,
          slotId: slot.slotId,
          slot: slot.data,
        );
      }

      for (final slot in event.slotsToCreate) {
        await _apiService.createComboSlot(comboId: event.comboId, slot: slot);
      }

      final combos = await _apiService.fetchCombos();
      emit(state.copyWith(combos: combos, isUpdating: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isUpdating: false, error: e.toString()));
    }
  }

  Future<void> _onCreateExtra(
    MenuControlCreateExtra event,
    Emitter<MenuControlState> emit,
  ) async {
    emit(state.copyWith(isCreating: true, clearError: true));

    try {
      await _apiService.createExtra(
        nameEn: event.nameEn,
        nameRu: event.nameRu,
        nameTm: event.nameTm,
        priceDelta: event.priceDelta,
        recipe: event.recipe,
      );

      final apiExtras = await _apiService.fetchExtras();
      final extras = apiExtras.map(_toModificator).toList();

      emit(state.copyWith(extras: extras, isCreating: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isCreating: false, error: e.toString()));
    }
  }

  Future<void> _onUpdateExtra(
    MenuControlUpdateExtra event,
    Emitter<MenuControlState> emit,
  ) async {
    final uuid = _ids.extraIds.uuidFor(event.extraId);
    if (uuid == null) {
      emit(state.copyWith(error: 'Extra not found'));
      return;
    }

    emit(state.copyWith(isUpdating: true, clearError: true));

    try {
      await _apiService.updateExtra(
        id: uuid,
        nameEn: event.nameEn,
        nameRu: event.nameRu,
        nameTm: event.nameTm,
        priceDelta: event.priceDelta,
        isActive: event.isActive,
      );

      final apiExtras = await _apiService.fetchExtras();
      final extras = apiExtras.map(_toModificator).toList();

      emit(state.copyWith(extras: extras, isUpdating: false, clearError: true));
    } catch (e) {
      emit(state.copyWith(isUpdating: false, error: e.toString()));
    }
  }

  Future<void> _onCreateProduct(
    MenuControlCreateProduct event,
    Emitter<MenuControlState> emit,
  ) async {
    final categoryUuid = _ids.categoryIds.uuidFor(event.categoryId);
    if (categoryUuid == null) {
      emit(state.copyWith(error: 'Category not found'));
      return;
    }

    final extraUuids = event.product.modificators
        .map((modificator) => _ids.extraIds.uuidFor(modificator.id))
        .whereType<String>()
        .toList();

    emit(state.copyWith(isCreating: true, clearError: true));

    try {
      final dish = await _apiService.createDish(
        nameEn: event.product.nameEn ?? event.product.name,
        nameRu: event.product.nameRu ?? event.product.name,
        nameTm: event.product.nameTm ?? event.product.name,
        price: event.product.price,
        ingredientsTm: event.ingredientsTm,
        ingredientsRu: event.ingredientsRu,
        ingredientsEn: event.ingredientsEn,
        categoryIds: [categoryUuid],
        kitchenStationId: event.kitchenStationId,
        setKitchenStation: event.setKitchenStation,
        extraStationIds: event.extraStationIds,
        prepMinutes: event.prepMinutes,
        setPrepMinutes: event.setPrepMinutes,
        imageId: event.imageId,
        extraIds: extraUuids,
        variants: event.product.variants,
        recipe: event.recipe,
      );

      final product = _toProduct(
        dish,
        selectedExtras: event.product.modificators,
      );

      final categories = _addProductToCategories(
        state.categories,
        dish: dish,
        product: product,
      );

      emit(
        state.copyWith(
          categories: categories,
          dishes: [...state.dishes, dish],
          isCreating: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isCreating: false, error: e.toString()));
    }
  }

  Future<void> _onUpdateProduct(
    MenuControlUpdateProduct event,
    Emitter<MenuControlState> emit,
  ) async {
    final dishUuid = _ids.productIds.uuidFor(event.productId);
    if (dishUuid == null) {
      emit(state.copyWith(error: 'Dish not found'));
      return;
    }

    final fallbackCategoryUuid = _ids.categoryIds.uuidFor(event.categoryId);
    if (fallbackCategoryUuid == null) {
      emit(state.copyWith(error: 'Category not found'));
      return;
    }

    final extraUuids = event.product.modificators
        .map((modificator) => _ids.extraIds.uuidFor(modificator.id))
        .whereType<String>()
        .toList();

    MenuDish? existingDish;
    for (final dish in state.dishes) {
      if (dish.id == dishUuid) {
        existingDish = dish;
        break;
      }
    }

    late final List<String> categoryIds;
    if (event.categoryIds != null) {
      categoryIds = event.categoryIds!
          .map((id) => _ids.categoryIds.uuidFor(id))
          .whereType<String>()
          .toList();
      if (categoryIds.isEmpty) {
        emit(state.copyWith(error: 'Select at least one category'));
        return;
      }
    } else if (existingDish?.categoryIds.isNotEmpty == true) {
      categoryIds = existingDish!.categoryIds;
    } else {
      categoryIds = [fallbackCategoryUuid];
    }

    emit(state.copyWith(isUpdating: true, clearError: true));

    try {
      final dish = await _apiService.updateDish(
        id: dishUuid,
        nameEn: event.product.nameEn ?? event.product.name,
        nameRu: event.product.nameRu ?? event.product.name,
        nameTm: event.product.nameTm ?? event.product.name,
        price: event.product.price,
        ingredientsTm: event.ingredientsTm,
        ingredientsRu: event.ingredientsRu,
        ingredientsEn: event.ingredientsEn,
        categoryIds: categoryIds,
        isActive: event.product.isAvailable,
        kitchenStationId: event.kitchenStationId,
        setKitchenStation: event.setKitchenStation,
        extraStationIds: event.extraStationIds,
        prepMinutes: event.prepMinutes,
        setPrepMinutes: event.setPrepMinutes,
        imageId: event.imageId,
        extraIds: extraUuids,
        variants: event.product.variants,
      );

      final product = _toProduct(
        dish,
        selectedExtras: event.product.modificators,
      );

      final categories = _syncProductAcrossCategories(
        state.categories,
        dish: dish,
        product: product,
      );

      final dishes = state.dishes
          .map((item) => item.id == dishUuid ? dish : item)
          .toList();

      emit(
        state.copyWith(
          categories: categories,
          dishes: dishes,
          isUpdating: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isUpdating: false, error: e.toString()));
    }
  }

  Category _toCategory(
    MenuCategory menuCategory, {
    List<MenuDish> dishes = const [],
    Map<String, Modificator> extrasByUuid = const {},
  }) {
    final parentUuid = menuCategory.parentCategoryId;
    return Category(
      id: _ids.categoryIds.idFor(menuCategory.id),
      name: menuCategory.name,
      nameTm: menuCategory.nameTm,
      nameRu: menuCategory.nameRu,
      nameEn: menuCategory.nameEn,
      // Through the same map as the id itself, so a parent and the row it
      // points at are the same number on this screen.
      parentCategoryId: parentUuid == null
          ? null
          : _ids.categoryIds.idFor(parentUuid),
      imageUrl: menuCategory.imageUrl,
      products: dishes
          .map((dish) => _toProduct(dish, extrasByUuid: extrasByUuid))
          .toList(),
      isAvailable: menuCategory.isActive,
    );
  }

  Modificator _toModificator(MenuExtra extra) {
    return Modificator(
      id: _ids.extraIds.idFor(extra.id),
      name: extra.name,
      nameTm: extra.nameTm ?? '',
      nameRu: extra.nameRu ?? '',
      nameEn: extra.nameEn ?? '',
      price: extra.priceDelta,
      isActive: extra.isActive,
    );
  }

  Product _toProduct(
    MenuDish dish, {
    List<Modificator>? selectedExtras,
    Map<String, Modificator> extrasByUuid = const {},
  }) {
    final modificators =
        selectedExtras ??
        _modificatorsForDish(dish, extrasByUuid: extrasByUuid);

    return Product(
      id: _ids.productIds.idFor(dish.id),
      name: dish.name,
      nameTm: dish.nameTm,
      nameRu: dish.nameRu,
      nameEn: dish.nameEn,
      price: dish.price,
      imageUrl: dish.imageUrl,
      isAvailable: dish.isActive,
      hasTechCard: dish.hasTechCard,
      modificators: modificators,
      // Straight off the dish: unlike extras, a portion has no local int id
      // and nothing addresses one except the dish it hangs off.
      variants: dish.variants,
    );
  }

  Map<String, List<MenuDish>> _groupDishesByCategory(List<MenuDish> dishes) {
    final grouped = <String, List<MenuDish>>{};
    for (final dish in dishes) {
      for (final categoryId in dish.categoryIds) {
        grouped.putIfAbsent(categoryId, () => []).add(dish);
      }
    }
    return grouped;
  }

  List<Category> _addProductToCategories(
    List<Category> categories, {
    required MenuDish dish,
    required Product product,
  }) {
    return categories.map((category) {
      final categoryUuid = _ids.categoryIds.uuidFor(category.id);
      if (categoryUuid == null || !dish.categoryIds.contains(categoryUuid)) {
        return category;
      }
      if (category.products.any((item) => item.id == product.id)) {
        return category;
      }
      return category.copyWith(products: [...category.products, product]);
    }).toList();
  }

  List<Category> _replaceProductInCategories(
    List<Category> categories, {
    required int productId,
    required Product product,
  }) {
    return categories.map((category) {
      return category.copyWith(
        products: category.products
            .map((item) => item.id == productId ? product : item)
            .toList(),
      );
    }).toList();
  }

  List<Category> _syncProductAcrossCategories(
    List<Category> categories, {
    required MenuDish dish,
    required Product product,
  }) {
    return categories.map((category) {
      final categoryUuid = _ids.categoryIds.uuidFor(category.id);
      final shouldHave =
          categoryUuid != null && dish.categoryIds.contains(categoryUuid);
      final without = category.products
          .where((item) => item.id != product.id)
          .toList();
      if (!shouldHave) {
        return category.copyWith(products: without);
      }
      return category.copyWith(products: [...without, product]);
    }).toList();
  }

  Future<void> _onAddDishesToCategory(
    MenuControlAddDishesToCategory event,
    Emitter<MenuControlState> emit,
  ) async {
    final categoryUuid = _ids.categoryIds.uuidFor(event.categoryId);
    if (categoryUuid == null) {
      emit(state.copyWith(error: 'Category not found'));
      return;
    }

    final dishUuids = event.productIds
        .map((id) => _ids.productIds.uuidFor(id))
        .whereType<String>()
        .toList();
    if (dishUuids.isEmpty) {
      emit(state.copyWith(error: 'Select at least one dish'));
      return;
    }

    emit(state.copyWith(isUpdating: true, clearError: true));

    try {
      await _apiService.addCategoryDishes(
        categoryId: categoryUuid,
        dishIds: dishUuids,
      );
      final data = await _loadMenuData();
      emit(
        state.copyWith(
          categories: data.categories,
          dishes: data.dishes,
          extras: data.extras,
          isUpdating: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isUpdating: false, error: e.toString()));
    }
  }

  Map<String, Modificator> _extrasByUuid(List<Modificator> extras) {
    final map = <String, Modificator>{};
    for (final extra in extras) {
      final uuid = _ids.extraIds.uuidFor(extra.id);
      if (uuid != null) {
        map[uuid] = extra;
      }
    }
    return map;
  }

  List<Modificator> _modificatorsForDish(
    MenuDish dish, {
    required Map<String, Modificator> extrasByUuid,
  }) {
    if (dish.extras.isNotEmpty) {
      return dish.extras.map(_toModificator).toList();
    }

    return dish.extraIds
        .map((extraId) => extrasByUuid[extraId])
        .whereType<Modificator>()
        .toList();
  }

  Future<void> _onUpdateCategoryName(
    MenuControlUpdateCategoryName event,
    Emitter<MenuControlState> emit,
  ) async {
    final nameEn = _resolveNameEn(event.nameEn, event.nameRu, event.nameTm);
    if (nameEn.isEmpty) {
      emit(state.copyWith(error: 'Category name is required'));
      return;
    }

    emit(state.copyWith(isUpdating: true, clearError: true));

    try {
      if (event.categoryId == kNewCategoryId) {
        await _apiService.createCategory(
          nameEn: nameEn,
          nameRu: event.nameRu.trim().isEmpty ? null : event.nameRu.trim(),
          nameTm: event.nameTm.trim().isEmpty ? null : event.nameTm.trim(),
          sortOrder: state.categories
              .where((c) => c.id != kNewCategoryId)
              .length,
        );
      } else {
        final uuid = _ids.categoryIds.uuidFor(event.categoryId);
        if (uuid == null) {
          emit(state.copyWith(isUpdating: false, error: 'Category not found'));
          return;
        }

        await _apiService.updateCategory(
          id: uuid,
          nameEn: nameEn,
          nameRu: event.nameRu.trim().isEmpty ? null : event.nameRu.trim(),
          nameTm: event.nameTm.trim().isEmpty ? null : event.nameTm.trim(),
        );
      }

      final data = await _loadMenuData();
      emit(
        state.copyWith(
          categories: data.categories,
          dishes: data.dishes,
          extras: data.extras,
          isUpdating: false,
          clearEditingCategoryId: true,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isUpdating: false, error: e.toString()));
    }
  }

  /// Put a category into a folder, or take it back out.
  ///
  /// The refusals that matter — a folder inside a folder, a folder with
  /// dishes in it — are the backend's, and its message is what the cashier
  /// sees. Repeating those rules here would mean two places to keep in step
  /// and a second chance to get them different.
  Future<void> _onSetCategoryParent(
    MenuControlSetCategoryParent event,
    Emitter<MenuControlState> emit,
  ) async {
    final uuid = _ids.categoryIds.uuidFor(event.categoryId);
    if (uuid == null) {
      emit(state.copyWith(error: 'Category not found'));
      return;
    }
    final parentUuid = event.parentCategoryId == null
        ? null
        : _ids.categoryIds.uuidFor(event.parentCategoryId!);

    emit(state.copyWith(isUpdating: true, clearError: true));
    try {
      await _apiService.updateCategory(
        id: uuid,
        parentCategoryId: parentUuid,
        clearParentCategory: parentUuid == null,
      );
      final data = await _loadMenuData();
      emit(
        state.copyWith(
          categories: data.categories,
          dishes: data.dishes,
          extras: data.extras,
          isUpdating: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isUpdating: false, error: e.toString()));
    }
  }

  Future<void> _onDeleteCategory(
    MenuControlDeleteCategory event,
    Emitter<MenuControlState> emit,
  ) async {
    if (event.categoryId == kNewCategoryId) {
      final list = state.categories
          .where((c) => c.id != kNewCategoryId)
          .toList();
      emit(state.copyWith(categories: list, clearEditingCategoryId: true));
      return;
    }

    final uuid = _ids.categoryIds.uuidFor(event.categoryId);
    if (uuid == null) {
      emit(state.copyWith(error: 'Category not found'));
      return;
    }

    emit(state.copyWith(isDeleting: true, clearError: true));

    try {
      final deleted = await _apiService.deleteCategory(
        uuid,
        withContents: event.withContents,
      );
      final data = await _loadMenuData();
      emit(
        state.copyWith(
          categories: data.categories,
          dishes: data.dishes,
          extras: data.extras,
          isDeleting: false,
          clearEditingCategoryId: true,
          clearError: deleted,
          error: deleted ? null : kCategoryOnlyHidden,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isDeleting: false, error: e.toString()));
      // Отказ чаще всего значит, что меню здесь устарело: в категорию
      // успели что-то добавить. Перечитать, чтобы второй вопрос был о том,
      // что есть на самом деле.
      add(const MenuControlFetchCategories());
      add(const MenuControlFetchCombos());
    }
  }

  Future<void> _onToggleCategoryAvailability(
    MenuControlToggleCategoryAvailability event,
    Emitter<MenuControlState> emit,
  ) async {
    final uuid = _ids.categoryIds.uuidFor(event.categoryId);
    if (uuid == null) {
      emit(state.copyWith(error: 'Category not found'));
      return;
    }

    emit(state.copyWith(isUpdating: true, clearError: true));

    try {
      await _apiService.setCategoryActive(
        id: uuid,
        isActive: event.isAvailable,
      );

      final categories = state.categories.map((category) {
        if (category.id != event.categoryId) return category;
        return category.copyWith(isAvailable: event.isAvailable);
      }).toList();

      emit(
        state.copyWith(
          categories: categories,
          isUpdating: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isUpdating: false, error: e.toString()));
    }
  }

  Future<void> _onDeleteProduct(
    MenuControlDeleteProduct event,
    Emitter<MenuControlState> emit,
  ) async {
    final dishUuid = _ids.productIds.uuidFor(event.productId);
    if (dishUuid == null) {
      emit(state.copyWith(error: 'Dish not found'));
      return;
    }

    emit(state.copyWith(isDeleting: true, clearError: true));

    try {
      await _apiService.deleteDish(dishUuid);

      final categories = state.categories.map((category) {
        return category.copyWith(
          products: category.products
              .where((product) => product.id != event.productId)
              .toList(),
        );
      }).toList();

      final dishes = state.dishes.where((dish) => dish.id != dishUuid).toList();

      emit(
        state.copyWith(
          categories: categories,
          dishes: dishes,
          isDeleting: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isDeleting: false, error: e.toString()));
    }
  }

  Future<void> _onToggleAvailability(
    MenuControlToggleAvailability event,
    Emitter<MenuControlState> emit,
  ) async {
    final dishUuid = _ids.productIds.uuidFor(event.productId);
    if (dishUuid == null) {
      emit(state.copyWith(error: 'Dish not found'));
      return;
    }

    emit(state.copyWith(isUpdating: true, clearError: true));

    try {
      final dish = await _apiService.setDishActive(
        id: dishUuid,
        isActive: event.isAvailable,
      );

      final extrasByUuid = _extrasByUuid(state.extras);
      final product = _toProduct(dish, extrasByUuid: extrasByUuid);

      final categories = _replaceProductInCategories(
        state.categories,
        productId: event.productId,
        product: product,
      );

      final dishes = state.dishes
          .map((item) => item.id == dishUuid ? dish : item)
          .toList();

      emit(
        state.copyWith(
          categories: categories,
          dishes: dishes,
          isUpdating: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isUpdating: false, error: e.toString()));
    }
  }

  void _onAddCategory(
    MenuControlAddCategory event,
    Emitter<MenuControlState> emit,
  ) {
    final hasNew = state.categories.any((c) => c.id == kNewCategoryId);
    if (hasNew) return;
    const newCat = Category(id: kNewCategoryId, name: '', products: []);
    emit(
      state.copyWith(
        categories: [newCat, ...state.categories],
        editingCategoryId: kNewCategoryId,
      ),
    );
  }

  void _onCancelEditCategory(
    MenuControlCancelEditCategory event,
    Emitter<MenuControlState> emit,
  ) {
    if (event.categoryId == kNewCategoryId) {
      final list = state.categories
          .where((c) => c.id != kNewCategoryId)
          .toList();
      emit(state.copyWith(categories: list, clearEditingCategoryId: true));
    } else {
      emit(state.copyWith(clearEditingCategoryId: true));
    }
  }

  void _onStartEditingCategory(
    MenuControlStartEditingCategory event,
    Emitter<MenuControlState> emit,
  ) {
    emit(state.copyWith(editingCategoryId: event.categoryId));
  }

  Future<void> _onReorderCategories(
    MenuControlReorderCategories event,
    Emitter<MenuControlState> emit,
  ) async {
    final list = List<Category>.from(state.categories);
    if (event.oldIndex < 0 ||
        event.oldIndex >= list.length ||
        event.newIndex < 0 ||
        event.newIndex >= list.length) {
      return;
    }
    final item = list.removeAt(event.oldIndex);
    list.insert(event.newIndex, item);
    emit(state.copyWith(categories: list));

    try {
      for (var i = 0; i < list.length; i++) {
        final category = list[i];
        if (category.id == kNewCategoryId) continue;

        final uuid = _ids.categoryIds.uuidFor(category.id);
        if (uuid == null) continue;

        await _apiService.updateCategory(id: uuid, sortOrder: i);
      }
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
      add(const MenuControlFetchCategories());
    }
  }

  /// Dragging a dish used to move it on screen and nowhere else — the new
  /// order lived in this bloc until the next refresh threw it away, and the
  /// guest tablet never heard about it at all. Written down now, the same
  /// way a reordered category is.
  Future<void> _onReorderProducts(
    MenuControlReorderProducts event,
    Emitter<MenuControlState> emit,
  ) async {
    List<Product>? moved;

    final categories = state.categories.map((category) {
      if (category.id != event.categoryId) return category;

      final products = List<Product>.from(category.products);
      if (event.oldIndex < 0 ||
          event.oldIndex >= products.length ||
          event.newIndex < 0 ||
          event.newIndex >= products.length) {
        return category;
      }

      final item = products.removeAt(event.oldIndex);
      products.insert(event.newIndex, item);
      moved = products;
      return category.copyWith(products: products);
    }).toList();

    // On screen first: the drag has to land under the finger whether or not
    // the box is reachable.
    emit(state.copyWith(categories: categories));

    final ordered = moved;
    if (ordered == null) return;

    try {
      for (var i = 0; i < ordered.length; i++) {
        final uuid = _ids.productIds.uuidFor(ordered[i].id);
        if (uuid == null) continue;
        await _apiService.setDishSortOrder(id: uuid, sortOrder: i);
      }
    } catch (e) {
      // Put back what the box actually holds rather than leave the screen
      // showing an order nobody else will ever see.
      emit(state.copyWith(error: e.toString()));
      add(const MenuControlFetchCategories());
    }
  }
}

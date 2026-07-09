import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/services.dart';
import '../../models/models.dart';
import 'menu_control_event.dart';
import 'menu_control_state.dart';

class MenuControlBloc extends Bloc<MenuControlEvent, MenuControlState> {
  final ApiService _apiService;

  MenuControlBloc({ApiService? apiService})
    : _apiService = apiService ?? ApiService(),
      super(const MenuControlState()) {
    on<MenuControlFetchCategories>(_onFetchCategories);
    on<MenuControlCreateProduct>(_onCreateProduct);
    on<MenuControlUpdateProduct>(_onUpdateProduct);
    on<MenuControlDeleteProduct>(_onDeleteProduct);
    on<MenuControlToggleAvailability>(_onToggleAvailability);
    on<MenuControlReorderProducts>(_onReorderProducts);
    on<MenuControlAddCategory>(_onAddCategory);
    on<MenuControlUpdateCategoryName>(_onUpdateCategoryName);
    on<MenuControlCancelEditCategory>(_onCancelEditCategory);
    on<MenuControlStartEditingCategory>(_onStartEditingCategory);
    on<MenuControlReorderCategories>(_onReorderCategories);
    on<MenuControlDeleteCategory>(_onDeleteCategory);
    on<MenuControlToggleCategoryAvailability>(_onToggleCategoryAvailability);
  }

  Future<void> _onFetchCategories(
    MenuControlFetchCategories event,
    Emitter<MenuControlState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: null, successMessage: null));

    try {
      final categories = await _apiService.getCategories();

      emit(
        state.copyWith(categories: categories, isLoading: false, error: null),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onCreateProduct(
    MenuControlCreateProduct event,
    Emitter<MenuControlState> emit,
  ) async {
    emit(state.copyWith(isCreating: true, error: null, successMessage: null));

    try {
      await _apiService.createProduct(
        price: event.product.price,
        categoryId: event.categoryId,
        nameTm: event.product.nameTm,
        nameRu: event.product.nameRu,
        nameEn: event.product.nameEn,
        imageUrl: event.product.imageUrl,
        imageId: event.imageId,
        modificatorIds: event.product.modificators.isNotEmpty
            ? event.product.modificators.map((m) => m.id).toList()
            : null,
      );


      await Future.delayed(Duration(milliseconds: 1000), () async {
        final categories = await _apiService.getCategories();
        emit(
          state.copyWith(
            categories: categories,
            isCreating: false,
            successMessage: 'Product created successfully',
          ),
        );
      });
    } catch (e) {
      emit(state.copyWith(isCreating: false, error: e.toString()));
    }
  }

  Future<void> _onUpdateProduct(
    MenuControlUpdateProduct event,
    Emitter<MenuControlState> emit,
  ) async {
    emit(state.copyWith(isUpdating: true, error: null, successMessage: null));

    try {
      final dto = <String, dynamic>{'price': event.product.price};
      if (event.product.nameTm != null && event.product.nameTm!.isNotEmpty) {
        dto['nameTm'] = event.product.nameTm;
      }
      if (event.product.nameRu != null && event.product.nameRu!.isNotEmpty) {
        dto['nameRu'] = event.product.nameRu;
      }
      if (event.product.nameEn != null && event.product.nameEn!.isNotEmpty) {
        dto['nameEn'] = event.product.nameEn;
      }
      if (event.product.imageUrl != null) {
        dto['imageUrl'] = event.product.imageUrl;
      }
      if (event.imageId != null) {
        dto['imageId'] = event.imageId;
      }
      if (event.product.modificators.isNotEmpty) {
        dto['modificatorIds'] =
            event.product.modificators.map((m) => m.id).toList();
      }

      await _apiService.updateProduct(event.productId, dto);

      final categories = await _apiService.getCategories();
      emit(
        state.copyWith(
          categories: categories,
          isUpdating: false,
          successMessage: 'Product updated successfully',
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
    emit(state.copyWith(isDeleting: true, error: null, successMessage: null));

    try {
      await _apiService.deleteProduct(event.productId);

      final categories = await _apiService.getCategories();
      emit(
        state.copyWith(
          categories: categories,
          isDeleting: false,
          successMessage: 'Product deleted successfully',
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
    try {
      await _apiService.updateProductAvailability(
        event.productId,
        event.isAvailable,
      );

      add(MenuControlFetchCategories());

      emit(
        state.copyWith(
          successMessage: event.isAvailable
              ? 'Product made available'
              : 'Product made unavailable',
        ),
      );
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onReorderProducts(
    MenuControlReorderProducts event,
    Emitter<MenuControlState> emit,
  ) async {
    try {
      final categoryIndex = state.categories.indexWhere(
        (cat) => cat.id == event.categoryId,
      );
      if (categoryIndex == -1) {
        emit(state.copyWith(error: 'Category not found'));
        return;
      }

      final category = state.categories[categoryIndex];
      final products = List<Product>.from(category.products);
      if (event.oldIndex < 0 ||
          event.oldIndex >= products.length ||
          event.newIndex < 0 ||
          event.newIndex >= products.length) {
        return;
      }

      final item = products.removeAt(event.oldIndex);
      products.insert(event.newIndex, item);
      final productIds = products.map((p) => p.id).toList();

      await _apiService.reorderProducts(productIds);
      add(MenuControlFetchCategories());
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  void _onAddCategory(
    MenuControlAddCategory event,
    Emitter<MenuControlState> emit,
  ) {
    final hasNew = state.categories.any((c) => c.id == kNewCategoryId);
    if (hasNew) return;
    const newCat = Category(id: kNewCategoryId, name: '', products: []);
    final list = [newCat, ...state.categories];
    emit(state.copyWith(categories: list, editingCategoryId: kNewCategoryId));
  }

  Future<void> _onUpdateCategoryName(
    MenuControlUpdateCategoryName event,
    Emitter<MenuControlState> emit,
  ) async {
    final hasName =
        event.nameTm.trim().isNotEmpty ||
        event.nameRu.trim().isNotEmpty ||
        event.nameEn.trim().isNotEmpty;
    if (!hasName) return;
    final nameTm = event.nameTm.trim();
    final nameRu = event.nameRu.trim();
    final nameEn = event.nameEn.trim();
    final dto = <String, dynamic>{};
    if (nameTm.isNotEmpty) dto['nameTm'] = nameTm;
    if (nameRu.isNotEmpty) dto['nameRu'] = nameRu;
    if (nameEn.isNotEmpty) dto['nameEn'] = nameEn;
    if (dto.isEmpty) return;
    try {
      if (event.categoryId == kNewCategoryId) {
        await _apiService.createCategory(dto);
        final list = state.categories
            .where((c) => c.id != kNewCategoryId)
            .toList();
        emit(state.copyWith(categories: list, clearEditingCategoryId: true));
        add(MenuControlFetchCategories());
      } else {
        await _apiService.updateCategory(event.categoryId, dto);
        emit(state.copyWith(clearEditingCategoryId: true));
        add(MenuControlFetchCategories());
      }
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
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

    final hasNew = list.any((c) => c.id == kNewCategoryId);
    if (hasNew) {
      emit(state.copyWith(categories: list));
      return;
    }

    try {
      final categoryIds = list.map((c) => c.id).toList();
      final categories = await _apiService.reorderCategories(categoryIds);
      emit(state.copyWith(categories: categories));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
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
    try {
      await _apiService.deleteCategory(event.categoryId);
      final list = state.categories
          .where((c) => c.id != event.categoryId)
          .toList();
      emit(state.copyWith(categories: list, clearEditingCategoryId: true));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onToggleCategoryAvailability(
    MenuControlToggleCategoryAvailability event,
    Emitter<MenuControlState> emit,
  ) async {
    if (event.categoryId == kNewCategoryId) {
      return;
    }
    try {
      await _apiService.updateCategory(event.categoryId, <String, dynamic>{
        'isAvailable': event.isAvailable,
      });
      add(MenuControlFetchCategories());
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }
}

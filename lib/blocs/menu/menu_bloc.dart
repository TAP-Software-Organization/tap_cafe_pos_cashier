import 'package:baytown_admin/models/category.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../services/services.dart';
import 'menu_event.dart';
import 'menu_state.dart';

class MenuBloc extends Bloc<MenuEvent, MenuState> {
  final ApiService _apiService;

  MenuBloc({ApiService? apiService})
    : _apiService = apiService ?? ApiService(),
      super(const MenuState()) {
    on<MenuLoadCategories>(_onLoadCategories);
  }

  Future<void> _onLoadCategories(
    MenuLoadCategories event,
    Emitter<MenuState> emit,
  ) async {
    try {
      final categories = await _apiService.getCategories();

      categories.removeWhere((category) => !category.isAvailable);

      List<Category> filteredCategories = [];

      categories.forEach((category) {
        category = category.copyWith(
          products: category.products.where((product) {
            return product.isAvailable;
          }).toList(),
        );
        filteredCategories.add(category);
      });

      emit(state.copyWith(categories: filteredCategories));
    } catch (e) {
      print(e);
      // Silently fail - categories will be loaded with products
    }
  }
}

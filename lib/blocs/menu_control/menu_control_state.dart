import 'package:equatable/equatable.dart';
import '../../models/models.dart';

/// Sentinel id for new categories (not yet saved).
const int kNewCategoryId = -1;

/// Вместо ошибки: бокс старше кассы, удалять категории не умеет и только
/// скрыл её. Экран говорит это словами.
const kCategoryOnlyHidden = 'category-only-hidden';

class MenuControlState extends Equatable {
  final List<Category> categories;
  final List<Modificator> extras;
  final List<MenuCombo> combos;
  final List<MenuDish> dishes;

  /// Kitchen stations, so the dish editor can say where a dish prints.
  /// Empty when the branch has none configured, or when they failed to load —
  /// either way the editor simply offers no routing.
  final List<Printer> stations;
  final bool isLoading;
  final bool isLoadingExtras;
  final bool isLoadingCombos;
  final bool isCreating;
  final bool isUpdating;
  final bool isDeleting;
  final String? error;
  final String? successMessage;

  /// Category being edited. kNewCategoryId (-1) = new category.
  final int? editingCategoryId;

  /// Фудкост по id блюда (Расул, 17 дек 2026). Пусто у того, кому склад
  /// закрыт: себестоимость — складская цифра, и запрос за ней не уходит.
  final Map<String, DishFoodCost> foodCosts;

  const MenuControlState({
    this.categories = const [],
    this.extras = const [],
    this.combos = const [],
    this.dishes = const [],
    this.stations = const [],
    this.isLoading = false,
    this.isLoadingExtras = false,
    this.isLoadingCombos = false,
    this.isCreating = false,
    this.isUpdating = false,
    this.isDeleting = false,
    this.error,
    this.successMessage,
    this.editingCategoryId,
    this.foodCosts = const {},
  });

  MenuControlState copyWith({
    List<Category>? categories,
    List<Modificator>? extras,
    List<MenuCombo>? combos,
    List<MenuDish>? dishes,
    List<Printer>? stations,
    bool? isLoading,
    bool? isLoadingExtras,
    bool? isLoadingCombos,
    bool? isCreating,
    bool? isUpdating,
    bool? isDeleting,
    String? error,
    String? successMessage,
    int? editingCategoryId,
    Map<String, DishFoodCost>? foodCosts,
    bool clearEditingCategoryId = false,
    bool clearError = false,
  }) {
    return MenuControlState(
      categories: categories ?? this.categories,
      extras: extras ?? this.extras,
      combos: combos ?? this.combos,
      dishes: dishes ?? this.dishes,
      stations: stations ?? this.stations,
      isLoading: isLoading ?? this.isLoading,
      isLoadingExtras: isLoadingExtras ?? this.isLoadingExtras,
      isLoadingCombos: isLoadingCombos ?? this.isLoadingCombos,
      isCreating: isCreating ?? this.isCreating,
      isUpdating: isUpdating ?? this.isUpdating,
      isDeleting: isDeleting ?? this.isDeleting,
      error: clearError ? null : (error ?? this.error),
      successMessage: successMessage ?? this.successMessage,
      editingCategoryId: clearEditingCategoryId
          ? null
          : (editingCategoryId ?? this.editingCategoryId),
      foodCosts: foodCosts ?? this.foodCosts,
    );
  }

  @override
  List<Object?> get props => [
    categories,
    extras,
    combos,
    dishes,
    stations,
    isLoading,
    isLoadingExtras,
    isLoadingCombos,
    isCreating,
    isUpdating,
    isDeleting,
    error,
    successMessage,
    editingCategoryId,
    foodCosts,
  ];
}

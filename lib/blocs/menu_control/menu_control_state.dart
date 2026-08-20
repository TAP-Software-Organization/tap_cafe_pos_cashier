import 'package:equatable/equatable.dart';
import '../../models/models.dart';

/// Sentinel id for new categories (not yet saved).
const int kNewCategoryId = -1;

class MenuControlState extends Equatable {
  final List<Category> categories;
  final List<Modificator> extras;
  final List<MenuCombo> combos;
  final List<MenuDish> dishes;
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

  const MenuControlState({
    this.categories = const [],
    this.extras = const [],
    this.combos = const [],
    this.dishes = const [],
    this.isLoading = false,
    this.isLoadingExtras = false,
    this.isLoadingCombos = false,
    this.isCreating = false,
    this.isUpdating = false,
    this.isDeleting = false,
    this.error,
    this.successMessage,
    this.editingCategoryId,
  });

  MenuControlState copyWith({
    List<Category>? categories,
    List<Modificator>? extras,
    List<MenuCombo>? combos,
    List<MenuDish>? dishes,
    bool? isLoading,
    bool? isLoadingExtras,
    bool? isLoadingCombos,
    bool? isCreating,
    bool? isUpdating,
    bool? isDeleting,
    String? error,
    String? successMessage,
    int? editingCategoryId,
    bool clearEditingCategoryId = false,
    bool clearError = false,
  }) {
    return MenuControlState(
      categories: categories ?? this.categories,
      extras: extras ?? this.extras,
      combos: combos ?? this.combos,
      dishes: dishes ?? this.dishes,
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
    );
  }

  @override
  List<Object?> get props => [
    categories,
    extras,
    combos,
    dishes,
    isLoading,
    isLoadingExtras,
    isLoadingCombos,
    isCreating,
    isUpdating,
    isDeleting,
    error,
    successMessage,
    editingCategoryId,
  ];
}

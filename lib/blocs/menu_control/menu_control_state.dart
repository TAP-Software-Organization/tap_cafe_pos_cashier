import 'package:equatable/equatable.dart';
import '../../models/models.dart';

/// Sentinel id for new categories (not yet saved).
const int kNewCategoryId = -1;

class MenuControlState extends Equatable {
  final List<Category> categories;
  final bool isLoading;
  final bool isCreating;
  final bool isUpdating;
  final bool isDeleting;
  final String? error;
  final String? successMessage;
  /// Category being edited. kNewCategoryId (-1) = new category.
  final int? editingCategoryId;

  const MenuControlState({
    this.categories = const [],
    this.isLoading = false,
    this.isCreating = false,
    this.isUpdating = false,
    this.isDeleting = false,
    this.error,
    this.successMessage,
    this.editingCategoryId,
  });

  MenuControlState copyWith({
    List<Category>? categories,
    bool? isLoading,
    bool? isCreating,
    bool? isUpdating,
    bool? isDeleting,
    String? error,
    String? successMessage,
    int? editingCategoryId,
    bool clearEditingCategoryId = false,
  }) {
    return MenuControlState(
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      isCreating: isCreating ?? this.isCreating,
      isUpdating: isUpdating ?? this.isUpdating,
      isDeleting: isDeleting ?? this.isDeleting,
      error: error ?? this.error,
      successMessage: successMessage ?? this.successMessage,
      editingCategoryId: clearEditingCategoryId ? null : (editingCategoryId ?? this.editingCategoryId),
    );
  }

  @override
  List<Object?> get props => [
    categories,
    isLoading,
    isCreating,
    isUpdating,
    isDeleting,
    error,
    successMessage,
    editingCategoryId,
  ];
}

import 'package:equatable/equatable.dart';
import '../../models/models.dart';

class MenuState extends Equatable {
  final List<Category> categories;
  final bool isLoading;
  final String? error;

  const MenuState({
    this.categories = const [],
    this.isLoading = false,
    this.error,
  });

  MenuState copyWith({
    List<Category>? categories,
    bool? isLoading,
    String? error,
  }) {
    return MenuState(
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [categories, isLoading, error];
}

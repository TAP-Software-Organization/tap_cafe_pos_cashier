import 'package:equatable/equatable.dart';
import '../../models/models.dart';

class MenuState extends Equatable {
  final List<Category> categories;
  // Combo meals from the catalog, kept for future use — not shown in the
  // menu UI yet.
  final List<MenuCombo> combos;
  final bool isLoading;
  final String? error;

  const MenuState({
    this.categories = const [],
    this.combos = const [],
    this.isLoading = false,
    this.error,
  });

  MenuState copyWith({
    List<Category>? categories,
    List<MenuCombo>? combos,
    bool? isLoading,
    String? error,
  }) {
    return MenuState(
      categories: categories ?? this.categories,
      combos: combos ?? this.combos,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [categories, combos, isLoading, error];
}

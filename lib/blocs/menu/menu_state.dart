import 'package:equatable/equatable.dart';
import '../../models/models.dart';

class MenuState extends Equatable {
  final List<Category> categories;
  // Combo meals from the catalog, kept for future use — not shown in the
  // menu UI yet.
  final List<MenuCombo> combos;
  final bool isLoading;
  final String? error;

  /// Whether an answer has come back at all. Without it an empty catalog and
  /// a catalog still on its way look the same, and the menu showed a spinner
  /// for a server that had already said "nothing here".
  bool get hasAnswer => !isLoading && error == null;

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
    bool clearError = false,
  }) {
    return MenuState(
      categories: categories ?? this.categories,
      combos: combos ?? this.combos,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [categories, combos, isLoading, error];
}

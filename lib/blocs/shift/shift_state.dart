import 'package:equatable/equatable.dart';

import '../../models/shift.dart';

class ShiftState extends Equatable {
  const ShiftState({
    this.currentShift,
    this.isLoading = false,
    this.isSaving = false,
    this.error,
  });

  final Shift? currentShift;
  final bool isLoading;
  final bool isSaving;
  final String? error;

  bool get isOpen => currentShift?.isOpen ?? false;

  ShiftState copyWith({
    Shift? currentShift,
    bool? isLoading,
    bool? isSaving,
    String? error,
    bool clearShift = false,
    bool clearError = false,
  }) {
    return ShiftState(
      currentShift: clearShift ? null : (currentShift ?? this.currentShift),
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [currentShift, isLoading, isSaving, error];
}

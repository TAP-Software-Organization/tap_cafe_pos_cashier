import 'package:flutter_bloc/flutter_bloc.dart';

import '../../services/shifts_api_service.dart';
import '../../utils/api_error_message.dart';
import 'shift_event.dart';
import 'shift_state.dart';

class ShiftBloc extends Bloc<ShiftEvent, ShiftState> {
  ShiftBloc({ShiftsApiService? apiService})
    : _apiService = apiService ?? ShiftsApiService(),
      super(const ShiftState()) {
    on<ShiftFetchCurrent>(_onFetchCurrent);
    on<ShiftOpen>(_onOpen);
    on<ShiftClose>(_onClose);
    on<ShiftClearError>(_onClearError);
  }

  final ShiftsApiService _apiService;

  Future<void> _onFetchCurrent(
    ShiftFetchCurrent event,
    Emitter<ShiftState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      final shift = await _apiService.fetchCurrentShift();
      emit(
        state.copyWith(
          currentShift: shift,
          clearShift: shift == null,
          isLoading: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: apiErrorMessage(e)));
    }
  }

  Future<void> _onOpen(
    ShiftOpen event,
    Emitter<ShiftState> emit,
  ) async {
    if (state.isSaving) return;

    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      final shift = await _apiService.openShift(openingCash: event.openingCash);
      emit(
        state.copyWith(
          currentShift: shift,
          isSaving: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(e)));
    }
  }

  Future<void> _onClose(
    ShiftClose event,
    Emitter<ShiftState> emit,
  ) async {
    if (state.isSaving) return;

    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await _apiService.closeShift(
        closingCash: event.closingCash,
        notes: event.notes,
      );
      emit(
        state.copyWith(
          clearShift: true,
          isSaving: false,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(e)));
    }
  }

  void _onClearError(ShiftClearError event, Emitter<ShiftState> emit) {
    emit(state.copyWith(clearError: true));
  }
}

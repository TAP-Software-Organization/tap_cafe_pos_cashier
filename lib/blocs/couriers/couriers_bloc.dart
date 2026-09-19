import 'package:flutter_bloc/flutter_bloc.dart';

import '../../services/couriers_api_service.dart';
import '../../utils/api_error_message.dart';
import 'couriers_event.dart';
import 'couriers_state.dart';

class CouriersBloc extends Bloc<CouriersEvent, CouriersState> {
  CouriersBloc({CouriersApiService? apiService})
    : _api = apiService ?? CouriersApiService(),
      super(const CouriersState()) {
    on<CouriersFetchAll>(_onFetchAll);
    on<CouriersShowAddForm>(
      (_, emit) => emit(state.copyWith(isShowingAddForm: true, clearError: true)),
    );
    on<CouriersHideAddForm>(
      (_, emit) => emit(state.copyWith(isShowingAddForm: false, clearError: true)),
    );
    on<CouriersCreate>(_onCreate);
    on<CouriersSetActive>(_onSetActive);
    on<CouriersSetVehicle>(_onSetVehicle);
    on<CouriersDelete>(_onDelete);
    on<CouriersAssign>(_onAssign);
    on<CouriersMoveRun>(_onMoveRun);
    on<CouriersClearError>((_, emit) => emit(state.copyWith(clearError: true)));
  }

  final CouriersApiService _api;

  Future<void> _onFetchAll(
    CouriersFetchAll event,
    Emitter<CouriersState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final couriers = await _api.fetchCouriers();
      final deliveries = await _api.fetchDeliveries();
      final waiting = await _api.fetchUnassigned();
      emit(
        state.copyWith(
          couriers: couriers,
          deliveries: deliveries,
          waiting: waiting,
          isLoading: false,
        ),
      );
    } catch (error) {
      emit(state.copyWith(isLoading: false, error: apiErrorMessage(error)));
    }
  }

  Future<void> _onCreate(
    CouriersCreate event,
    Emitter<CouriersState> emit,
  ) async {
    await _saving(emit, () async {
      await _api.createCourier(
        phone: event.phone,
        username: event.username,
        vehicleType: event.vehicleType,
      );
      emit(state.copyWith(isShowingAddForm: false));
    });
  }

  Future<void> _onSetActive(
    CouriersSetActive event,
    Emitter<CouriersState> emit,
  ) async {
    await _saving(
      emit,
      () => _api.updateCourier(event.courierId, isActive: event.isActive),
    );
  }

  Future<void> _onSetVehicle(
    CouriersSetVehicle event,
    Emitter<CouriersState> emit,
  ) async {
    await _saving(
      emit,
      () => _api.updateCourier(event.courierId, vehicleType: event.vehicleType),
    );
  }

  Future<void> _onDelete(
    CouriersDelete event,
    Emitter<CouriersState> emit,
  ) async {
    await _saving(emit, () => _api.deleteCourier(event.courierId));
  }

  Future<void> _onAssign(
    CouriersAssign event,
    Emitter<CouriersState> emit,
  ) async {
    await _saving(
      emit,
      () => _api.assign(orderId: event.orderId, courierId: event.courierId),
    );
  }

  Future<void> _onMoveRun(
    CouriersMoveRun event,
    Emitter<CouriersState> emit,
  ) async {
    await _saving(
      emit,
      () => _api.setStatus(
        event.deliveryId,
        status: event.status,
        failReason: event.failReason,
      ),
    );
  }

  /// Every write ends the same way: the whole tab is re-read, because one
  /// change moves several lists at once — handing an order over empties a row
  /// from the waiting list, adds a run, and bumps the courier's load.
  Future<void> _saving(
    Emitter<CouriersState> emit,
    Future<void> Function() write,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await write();
    } catch (error) {
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(error)));
      return;
    }

    try {
      final couriers = await _api.fetchCouriers();
      final deliveries = await _api.fetchDeliveries();
      final waiting = await _api.fetchUnassigned();
      emit(
        state.copyWith(
          couriers: couriers,
          deliveries: deliveries,
          waiting: waiting,
          isSaving: false,
        ),
      );
    } catch (error) {
      // The write landed; only the re-read failed. Say so rather than making
      // it look like the change was rejected.
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(error)));
    }
  }
}

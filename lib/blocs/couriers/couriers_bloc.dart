import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/courier.dart';
import '../../models/courier_delivery.dart';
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
      (_, emit) =>
          emit(state.copyWith(isShowingAddForm: true, clearError: true)),
    );
    on<CouriersHideAddForm>(
      (_, emit) =>
          emit(state.copyWith(isShowingAddForm: false, clearError: true)),
    );
    on<CouriersCreate>(_onCreate);
    on<CouriersSetActive>(_onSetActive);
    on<CouriersLoadForOrder>(_onLoadForOrder);
    on<CouriersRefreshKnown>(_onRefreshKnown);
    on<CouriersAssign>(_onAssign);
    on<CouriersUnassign>(_onUnassign);
    on<CouriersClearError>((_, emit) => emit(state.copyWith(clearError: true)));
  }

  final CouriersApiService _api;

  /// The whole roster, stood-down couriers included: the staff list shows them
  /// and they can only be put back on from there. [CouriersState.assignable]
  /// is what the picker narrows this to.
  Future<List<Courier>> _roster() => _api.fetchCouriers(includeInactive: true);

  Future<void> _onFetchAll(
    CouriersFetchAll event,
    Emitter<CouriersState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      emit(state.copyWith(couriers: await _roster(), isLoading: false));
    } catch (error) {
      emit(state.copyWith(isLoading: false, error: apiErrorMessage(error)));
    }
  }

  Future<void> _onCreate(
    CouriersCreate event,
    Emitter<CouriersState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _api.createCourier(
        name: event.name,
        phone: event.phone,
        password: event.password,
        vehicle: event.vehicle,
      );
      emit(
        state.copyWith(
          couriers: await _roster(),
          isSaving: false,
          isShowingAddForm: false,
        ),
      );
    } catch (error) {
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(error)));
    }
  }

  Future<void> _onSetActive(
    CouriersSetActive event,
    Emitter<CouriersState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      // Standing one down has its own verb on the backend; putting them back
      // is an ordinary edit.
      if (event.isActive) {
        await _api.updateCourier(event.courierId, isActive: true);
      } else {
        await _api.deactivateCourier(event.courierId);
      }
      emit(state.copyWith(couriers: await _roster(), isSaving: false));
    } catch (error) {
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(error)));
    }
  }

  /// Orders whose delivery is being read right now. Every delivery card and
  /// the delivery list both ask on their first build; one request is enough.
  final Set<String> _inFlight = {};

  Future<void> _onLoadForOrder(
    CouriersLoadForOrder event,
    Emitter<CouriersState> emit,
  ) async {
    if (!event.force && state.knows(event.orderId)) return;
    if (!event.force && _inFlight.contains(event.orderId)) return;
    _inFlight.add(event.orderId);
    try {
      _remember(emit, await _api.fetchForOrder(event.orderId));
    } catch (error) {
      // No shouting — the order itself is still perfectly usable — but the
      // card is told, so it can say so and offer a retry instead of quietly
      // dropping the courier's payment button.
      emit(
        state.copyWith(
          error: apiErrorMessage(error),
          loadFailed: {...state.loadFailed, event.orderId},
        ),
      );
    } finally {
      _inFlight.remove(event.orderId);
    }
  }

  Future<void> _onRefreshKnown(
    CouriersRefreshKnown event,
    Emitter<CouriersState> emit,
  ) async {
    for (final orderId in state.byOrder.keys.toList()) {
      try {
        _remember(emit, await _api.fetchForOrder(orderId));
      } catch (_) {
        // One unreadable order must not stop the others from refreshing.
      }
    }
  }

  Future<void> _onAssign(
    CouriersAssign event,
    Emitter<CouriersState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      final delivery = await _api.assign(
        orderId: event.orderId,
        courierId: event.courierId,
      );
      _remember(emit, delivery, saving: false);
    } catch (error) {
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(error)));
    }
  }

  Future<void> _onUnassign(
    CouriersUnassign event,
    Emitter<CouriersState> emit,
  ) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _api.unassign(event.orderId);
      // unassign answers {ok}, so the card's own state has to be re-read.
      _remember(emit, await _api.fetchForOrder(event.orderId), saving: false);
    } catch (error) {
      emit(state.copyWith(isSaving: false, error: apiErrorMessage(error)));
    }
  }

  void _remember(
    Emitter<CouriersState> emit,
    CourierDelivery delivery, {
    bool? saving,
  }) {
    emit(
      state.copyWith(
        byOrder: {...state.byOrder, delivery.orderId: delivery},
        loadFailed: state.loadFailed.contains(delivery.orderId)
            ? ({...state.loadFailed}..remove(delivery.orderId))
            : null,
        isSaving: saving ?? state.isSaving,
      ),
    );
  }
}

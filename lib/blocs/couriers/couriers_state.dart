import 'package:equatable/equatable.dart';

import '../../models/courier.dart';
import '../../models/courier_delivery.dart';

class CouriersState extends Equatable {
  const CouriersState({
    this.couriers = const [],
    this.deliveries = const [],
    this.waiting = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.isShowingAddForm = false,
    this.error,
  });

  final List<Courier> couriers;
  final List<CourierDelivery> deliveries;

  /// Delivery orders with nobody carrying them yet.
  final List<DeliveryOrderBrief> waiting;

  final bool isLoading;
  final bool isSaving;
  final bool isShowingAddForm;
  final String? error;

  /// Who can be handed an order right now.
  List<Courier> get assignable =>
      couriers.where((courier) => courier.isActive).toList();

  List<CourierDelivery> get runsInFlight =>
      deliveries.where((run) => !run.status.isFinished).toList();

  List<CourierDelivery> get runsFinished =>
      deliveries.where((run) => run.status.isFinished).toList();

  CouriersState copyWith({
    List<Courier>? couriers,
    List<CourierDelivery>? deliveries,
    List<DeliveryOrderBrief>? waiting,
    bool? isLoading,
    bool? isSaving,
    bool? isShowingAddForm,
    String? error,
    bool clearError = false,
  }) {
    return CouriersState(
      couriers: couriers ?? this.couriers,
      deliveries: deliveries ?? this.deliveries,
      waiting: waiting ?? this.waiting,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      isShowingAddForm: isShowingAddForm ?? this.isShowingAddForm,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    couriers,
    deliveries,
    waiting,
    isLoading,
    isSaving,
    isShowingAddForm,
    error,
  ];
}

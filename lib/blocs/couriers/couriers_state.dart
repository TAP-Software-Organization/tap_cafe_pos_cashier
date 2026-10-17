import 'package:equatable/equatable.dart';

import '../../models/courier.dart';
import '../../models/courier_delivery.dart';

class CouriersState extends Equatable {
  const CouriersState({
    this.couriers = const [],
    this.byOrder = const {},
    this.loadFailed = const {},
    this.isLoading = false,
    this.isSaving = false,
    this.isShowingAddForm = false,
    this.error,
  });

  /// The branch roster, as the backend orders it: online and free first.
  final List<Courier> couriers;

  /// One order's delivery leg, keyed by order id. A key present with a
  /// [CourierDelivery] whose status is null means the backend answered and
  /// nobody is carrying it — different from not having asked yet.
  final Map<String, CourierDelivery> byOrder;

  /// Orders whose delivery could not be read on the last try. The card says
  /// so and offers to retry — a silent card would hide the courier's money
  /// button along with everything else.
  final Set<String> loadFailed;

  final bool isLoading;
  final bool isSaving;
  final bool isShowingAddForm;
  final String? error;

  /// Who can be named on an order right now. The roster carries the ones
  /// stood down as well, and they must not reach the picker.
  List<Courier> get assignable =>
      couriers.where((courier) => courier.isActive).toList();

  CourierDelivery? deliveryFor(String orderId) => byOrder[orderId];

  bool knows(String orderId) => byOrder.containsKey(orderId);

  bool failedToLoad(String orderId) =>
      !knows(orderId) && loadFailed.contains(orderId);

  CouriersState copyWith({
    List<Courier>? couriers,
    Map<String, CourierDelivery>? byOrder,
    Set<String>? loadFailed,
    bool? isLoading,
    bool? isSaving,
    bool? isShowingAddForm,
    String? error,
    bool clearError = false,
  }) {
    return CouriersState(
      couriers: couriers ?? this.couriers,
      byOrder: byOrder ?? this.byOrder,
      loadFailed: loadFailed ?? this.loadFailed,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      isShowingAddForm: isShowingAddForm ?? this.isShowingAddForm,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    couriers,
    byOrder,
    loadFailed,
    isLoading,
    isSaving,
    isShowingAddForm,
    error,
  ];
}

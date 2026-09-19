import 'package:equatable/equatable.dart';

abstract class CouriersEvent extends Equatable {
  const CouriersEvent();

  @override
  List<Object?> get props => [];
}

/// The branch roster — who can be named on an order.
class CouriersFetchAll extends CouriersEvent {
  const CouriersFetchAll();
}

/// Read one order's delivery leg. Cheap and idempotent: the card asks on its
/// first build, and again whenever the desk hears a DELIVERY_UPDATED.
class CouriersLoadForOrder extends CouriersEvent {
  const CouriersLoadForOrder(this.orderId, {this.force = false});

  final String orderId;

  /// Re-read even if it is already in hand — what a realtime event asks for.
  final bool force;

  @override
  List<Object?> get props => [orderId, force];
}

/// Re-read every delivery this session has already looked at. What the desk
/// does when the remote says a courier answered or moved: the till does not
/// know which order it was without asking, and the set on screen is small.
class CouriersRefreshKnown extends CouriersEvent {
  const CouriersRefreshKnown();
}

class CouriersAssign extends CouriersEvent {
  const CouriersAssign({required this.orderId, required this.courierId});

  final String orderId;
  final String courierId;

  @override
  List<Object?> get props => [orderId, courierId];
}

class CouriersUnassign extends CouriersEvent {
  const CouriersUnassign(this.orderId);

  final String orderId;

  @override
  List<Object?> get props => [orderId];
}

class CouriersClearError extends CouriersEvent {
  const CouriersClearError();
}

import 'package:equatable/equatable.dart';

import '../../models/courier.dart';
import '../../models/courier_delivery.dart';

abstract class CouriersEvent extends Equatable {
  const CouriersEvent();

  @override
  List<Object?> get props => [];
}

/// Couriers, runs and the orders still waiting — the whole tab in one go.
class CouriersFetchAll extends CouriersEvent {
  const CouriersFetchAll();
}

class CouriersShowAddForm extends CouriersEvent {
  const CouriersShowAddForm();
}

class CouriersHideAddForm extends CouriersEvent {
  const CouriersHideAddForm();
}

class CouriersCreate extends CouriersEvent {
  const CouriersCreate({
    required this.phone,
    required this.username,
    required this.vehicleType,
  });

  final String phone;
  final String username;
  final CourierVehicle vehicleType;

  @override
  List<Object?> get props => [phone, username, vehicleType];
}

class CouriersSetActive extends CouriersEvent {
  const CouriersSetActive({required this.courierId, required this.isActive});

  final String courierId;
  final bool isActive;

  @override
  List<Object?> get props => [courierId, isActive];
}

class CouriersSetVehicle extends CouriersEvent {
  const CouriersSetVehicle({required this.courierId, required this.vehicleType});

  final String courierId;
  final CourierVehicle vehicleType;

  @override
  List<Object?> get props => [courierId, vehicleType];
}

class CouriersDelete extends CouriersEvent {
  const CouriersDelete(this.courierId);

  final String courierId;

  @override
  List<Object?> get props => [courierId];
}

class CouriersAssign extends CouriersEvent {
  const CouriersAssign({required this.orderId, required this.courierId});

  final String orderId;
  final String courierId;

  @override
  List<Object?> get props => [orderId, courierId];
}

class CouriersMoveRun extends CouriersEvent {
  const CouriersMoveRun({
    required this.deliveryId,
    required this.status,
    this.failReason,
  });

  final String deliveryId;
  final DeliveryRunStatus status;
  final String? failReason;

  @override
  List<Object?> get props => [deliveryId, status, failReason];
}

class CouriersClearError extends CouriersEvent {
  const CouriersClearError();
}

import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../models/courier.dart';
import '../models/courier_delivery.dart';
import 'ds/ds.dart';

/// The vehicle, in the language the console is running in.
String vehicleLabel(BuildContext context, CourierVehicle vehicle) {
  final l10n = l10nOf(context);
  switch (vehicle) {
    case CourierVehicle.bike:
      return l10n.vehicleBike;
    case CourierVehicle.car:
      return l10n.vehicleCar;
    case CourierVehicle.onFoot:
      return l10n.vehicleOnFoot;
  }
}

IconData vehicleIcon(CourierVehicle vehicle) {
  switch (vehicle) {
    case CourierVehicle.bike:
      return Icons.two_wheeler_outlined;
    case CourierVehicle.car:
      return Icons.directions_car_outlined;
    case CourierVehicle.onFoot:
      return Icons.directions_walk_outlined;
  }
}

/// Where a run has got to, in the language the console is running in.
String deliveryStatusLabel(BuildContext context, DeliveryRunStatus status) {
  final l10n = l10nOf(context);
  switch (status) {
    case DeliveryRunStatus.assigned:
      return l10n.statusAssigned;
    case DeliveryRunStatus.pickedUp:
      return l10n.statusPickedUp;
    case DeliveryRunStatus.delivered:
      return l10n.statusDelivered;
    case DeliveryRunStatus.failed:
      return l10n.statusFailed;
  }
}

DsTone deliveryStatusTone(DeliveryRunStatus status) {
  switch (status) {
    case DeliveryRunStatus.assigned:
      return DsTone.info;
    case DeliveryRunStatus.pickedUp:
      return DsTone.warning;
    case DeliveryRunStatus.delivered:
      return DsTone.success;
    case DeliveryRunStatus.failed:
      return DsTone.error;
  }
}

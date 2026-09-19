import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/courier.dart';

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

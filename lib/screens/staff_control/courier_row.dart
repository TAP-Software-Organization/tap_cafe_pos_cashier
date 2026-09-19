import 'package:flutter/material.dart';

import '../../models/courier.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/courier_drawers.dart';
import '../../widgets/courier_labels.dart';
import '../../widgets/ds/ds.dart';

/// A courier in the staff list.
///
/// Read-only on purpose: couriers are taken on in the cloud, where their own
/// phone app signs in. The till sees who rides for this branch and whether
/// they are reachable, and that is all it can say about them.
class CourierRow extends StatelessWidget {
  const CourierRow({super.key, required this.courier});

  final Courier courier;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: DsRow(
        children: [
          Icon(
            vehicleIcon(courier.vehicle),
            size: 22,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpace.s4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(courier.name, style: AppStyle.b2Semibold),
                const SizedBox(height: 2),
                Text(
                  '${courier.phone} · ${vehicleLabel(context, courier.vehicle)}',
                  style: AppStyle.b3Medium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          courierPresenceBadge(context, courier),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../models/courier.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'courier_labels.dart';
import 'ds/ds.dart';

/// Who takes this order. A panel rather than a menu that drops out of a
/// button: the row has to say whether the courier's phone is even connected,
/// and that does not fit on one line of a dropdown.
Future<String?> showAssignCourierDrawer({
  required BuildContext context,
  required List<Courier> couriers,
}) {
  return showDsDrawer<String>(
    context: context,
    builder: (sheetContext) {
      final l10n = l10nOf(sheetContext);
      return DsDrawerSheet(
        title: l10n.pickCourier,
        subtitle: l10n.pickCourierNote,
        onClose: () => Navigator.of(sheetContext).pop(),
        child: couriers.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
                child: Text(
                  l10n.noCouriersYet,
                  style: AppStyle.b2Medium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final courier in couriers)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s2),
                      child: DsRow(
                        onTap: () => Navigator.of(sheetContext).pop(courier.id),
                        children: [
                          Icon(
                            vehicleIcon(courier.vehicle),
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: AppSpace.s3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(courier.name, style: AppStyle.b2Semibold),
                                const SizedBox(height: 2),
                                Text(
                                  vehicleLabel(sheetContext, courier.vehicle),
                                  style: AppStyle.b3Medium.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          courierPresenceBadge(sheetContext, courier),
                        ],
                      ),
                    ),
                ],
              ),
      );
    },
  );
}

/// Whether the courier is reachable, and whether they are free — the two
/// things worth knowing before naming one.
Widget courierPresenceBadge(BuildContext context, Courier courier) {
  final l10n = l10nOf(context);
  if (!courier.isOnline) {
    return DsBadge(label: l10n.courierOffline, tone: DsTone.neutral);
  }
  return DsBadge(
    label: courier.isAvailable ? l10n.courierFree : l10n.courierBusy,
    tone: courier.isAvailable ? DsTone.success : DsTone.warning,
    showDot: true,
  );
}

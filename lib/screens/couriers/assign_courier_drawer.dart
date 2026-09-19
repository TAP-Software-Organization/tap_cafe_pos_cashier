import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/courier.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'courier_vehicle_label.dart';

/// Who takes this order. A panel rather than a menu that drops out of a
/// button: the row has to say how loaded each courier already is, and that
/// does not fit on one line of a dropdown.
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
                        onTap: () =>
                            Navigator.of(sheetContext).pop(courier.id),
                        children: [
                          Icon(
                            vehicleIcon(courier.vehicleType),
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
                                  vehicleLabel(sheetContext, courier.vehicleType),
                                  style: AppStyle.b3Medium.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (courier.isBusy)
                            DsBadge(
                              label: l10n.courierOnRuns(courier.activeDeliveries),
                              tone: DsTone.warning,
                            )
                          else
                            DsBadge(
                              label: l10n.courierFree,
                              tone: DsTone.success,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
      );
    },
  );
}

/// Why a run did not arrive. The backend refuses a FAILED with no reason, so
/// the panel does too rather than bouncing off the server.
Future<String?> showFailDeliveryDrawer(BuildContext context) {
  final controller = TextEditingController();

  return showDsDrawer<String>(
    context: context,
    builder: (sheetContext) {
      final l10n = l10nOf(sheetContext);
      return DsDrawerSheet(
        title: l10n.failReason,
        onClose: () => Navigator.of(sheetContext).pop(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              maxLength: 250,
              maxLines: 3,
              style: AppStyle.b2Medium,
              decoration: InputDecoration(
                hintText: l10n.failReasonHint,
                fillColor: AppColors.white,
                filled: true,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.borderSubtle),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s3),
            DsButton.primary(
              label: l10n.markFailed,
              expand: true,
              onPressed: () {
                final reason = controller.text.trim();
                if (reason.isEmpty) return;
                Navigator.of(sheetContext).pop(reason);
              },
            ),
          ],
        ),
      );
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../models/courier.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/courier_labels.dart';

class CourierRow extends StatelessWidget {
  const CourierRow({super.key, required this.courier, required this.canManage});

  final Courier courier;

  /// Taking couriers on and letting them go is iam.manage_users; assigning a
  /// run is not. A cashier who can only assign still sees the list.
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: DsRow(
        children: [
          Icon(
            vehicleIcon(courier.vehicleType),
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
                  '${courier.phone} · ${vehicleLabel(context, courier.vehicleType)}',
                  style: AppStyle.b3Medium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          _statusBadge(context),
          if (canManage) ...[
            const SizedBox(width: AppSpace.s3),
            DsSwitch(
              value: courier.isActive,
              semanticLabel: courier.name,
              onChanged: (value) => context.read<CouriersBloc>().add(
                CouriersSetActive(courierId: courier.id, isActive: value),
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            DsButton(
              label: l10n.delete,
              variant: DsButtonVariant.danger,
              size: DsButtonSize.sm,
              // A courier still out cannot be let go — the backend refuses it
              // too, but greying the button says so before the tap.
              onPressed: courier.isBusy
                  ? null
                  : () => _confirmDelete(context, l10n.deleteCourierConfirm(courier.name)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusBadge(BuildContext context) {
    final l10n = l10nOf(context);
    if (!courier.isActive) {
      return DsBadge(label: l10n.courierOff, tone: DsTone.neutral);
    }
    if (courier.isBusy) {
      return DsBadge(
        label: l10n.courierOnRuns(courier.activeDeliveries),
        tone: DsTone.warning,
        showDot: true,
      );
    }
    return DsBadge(label: l10n.courierFree, tone: DsTone.success, showDot: true);
  }

  void _confirmDelete(BuildContext context, String message) {
    final bloc = context.read<CouriersBloc>();
    showConfirmDialog(
      context: context,
      title: l10nOfRead(context).delete,
      message: message,
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: l10nOfRead(context).delete,
      confirmIsDestructive: true,
      onConfirm: () => bloc.add(CouriersDelete(courier.id)),
    );
  }
}

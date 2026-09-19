import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../models/courier.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/courier_drawers.dart';
import '../../widgets/courier_labels.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/ds/ds.dart';

/// A courier in the staff list.
///
/// Standing one down is the only edit offered here. It does not delete them —
/// the runs they carried point at the row — it takes them off the roster, and
/// the roster is the only list the till can read, so they disappear from it.
class CourierRow extends StatelessWidget {
  const CourierRow({super.key, required this.courier, this.canManage = false});

  final Courier courier;

  /// Whoever may hand an order over may also keep the roster.
  final bool canManage;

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
          if (canManage) ...[
            const SizedBox(width: AppSpace.s3),
            DsButton(
              label: l10nOf(context).standCourierDown,
              variant: DsButtonVariant.danger,
              size: DsButtonSize.sm,
              onPressed: () => _confirm(context),
            ),
          ],
        ],
      ),
    );
  }

  void _confirm(BuildContext context) {
    final bloc = context.read<CouriersBloc>();
    final l10n = l10nOfRead(context);
    showConfirmDialog(
      context: context,
      title: l10n.standCourierDown,
      message: l10n.standCourierDownConfirm(courier.name),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.standCourierDown,
      confirmIsDestructive: true,
      onConfirm: () => bloc.add(CouriersDeactivate(courier.id)),
    );
  }
}

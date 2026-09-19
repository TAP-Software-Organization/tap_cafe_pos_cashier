import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../models/courier_delivery.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'assign_courier_drawer.dart';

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

class DeliveryRunRow extends StatelessWidget {
  const DeliveryRunRow({
    super.key,
    required this.run,
    required this.canUpdateStatus,
  });

  final CourierDelivery run;
  final bool canUpdateStatus;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final order = run.order;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: DsRow(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      l10n.orderNumberShort(order?.orderNumber ?? 0),
                      style: AppStyle.b2Semibold,
                    ),
                    const SizedBox(width: AppSpace.s2),
                    DsBadge(
                      label: deliveryStatusLabel(context, run.status),
                      tone: deliveryStatusTone(run.status),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    run.courier?.name,
                    if (order != null && order.address.isNotEmpty) order.address,
                  ].whereType<String>().join(' · '),
                  style: AppStyle.b3Medium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (run.failReason != null && run.failReason!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    run.failReason!,
                    style: AppStyle.b3Medium.copyWith(
                      color: AppColors.textError,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (canUpdateStatus) ..._actions(context),
        ],
      ),
    );
  }

  List<Widget> _actions(BuildContext context) {
    final l10n = l10nOf(context);
    final bloc = context.read<CouriersBloc>();

    void move(DeliveryRunStatus status) => bloc.add(
      CouriersMoveRun(deliveryId: run.id, status: status),
    );

    Future<void> fail() async {
      final reason = await showFailDeliveryDrawer(context);
      if (reason == null) return;
      bloc.add(
        CouriersMoveRun(
          deliveryId: run.id,
          status: DeliveryRunStatus.failed,
          failReason: reason,
        ),
      );
    }

    switch (run.status) {
      case DeliveryRunStatus.assigned:
        return [
          DsButton(
            label: l10n.markPickedUp,
            size: DsButtonSize.sm,
            onPressed: () => move(DeliveryRunStatus.pickedUp),
          ),
          const SizedBox(width: AppSpace.s2),
          DsButton(
            label: l10n.markFailed,
            variant: DsButtonVariant.danger,
            size: DsButtonSize.sm,
            onPressed: fail,
          ),
        ];
      case DeliveryRunStatus.pickedUp:
        return [
          DsButton.primary(
            label: l10n.markDelivered,
            size: DsButtonSize.sm,
            onPressed: () => move(DeliveryRunStatus.delivered),
          ),
          const SizedBox(width: AppSpace.s2),
          DsButton(
            label: l10n.markFailed,
            variant: DsButtonVariant.danger,
            size: DsButtonSize.sm,
            onPressed: fail,
          ),
        ];
      case DeliveryRunStatus.delivered:
      case DeliveryRunStatus.failed:
        return const [];
    }
  }
}

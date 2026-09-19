import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/couriers/couriers_bloc.dart';
import '../blocs/couriers/couriers_event.dart';
import '../blocs/couriers/couriers_state.dart';
import '../l10n/app_l10n.dart';
import '../models/app_permissions.dart';
import '../models/courier_delivery.dart';
import '../providers/auth_provider.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'courier_drawers.dart';
import 'courier_labels.dart';
import 'ds/ds.dart';

/// Who is carrying this delivery order, on the order's own card.
///
/// Handing an order over is a decision about that order, so it is made where
/// the order is rather than on a screen of its own — the cashier holding a
/// bill should not have to go looking for whether anybody picked it up.
class OrderCourierBlock extends StatelessWidget {
  const OrderCourierBlock({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final canAssign = user?.canAssignDeliveries ?? false;
    final canUpdateStatus = user?.canUpdateDeliveryStatus ?? false;
    if (!canAssign && !canUpdateStatus) return const SizedBox.shrink();

    return BlocBuilder<CouriersBloc, CouriersState>(
      builder: (context, state) {
        final run = _runFor(state);

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.s2),
          child: Container(
            padding: const EdgeInsets.all(AppSpace.s3),
            decoration: BoxDecoration(
              color: AppColors.backgroundSecondary,
              borderRadius: BorderRadius.circular(AppRadius.r10),
              border: Border.all(color: AppColors.borderDefault),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: run == null
                  ? _unassigned(context, state, canAssign)
                  : _assigned(context, state, run, canAssign, canUpdateStatus),
            ),
          ),
        );
      },
    );
  }

  CourierDelivery? _runFor(CouriersState state) {
    for (final run in state.deliveries) {
      if (run.orderId == orderId) return run;
    }
    return null;
  }

  List<Widget> _unassigned(
    BuildContext context,
    CouriersState state,
    bool canAssign,
  ) {
    final l10n = l10nOf(context);
    return [
      Row(
        children: [
          const Icon(
            Icons.delivery_dining_outlined,
            size: 18,
            color: AppColors.textTertiary,
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Text(
              l10n.waitingForCourier,
              style: AppStyle.labelSm.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
      if (canAssign) ...[
        const SizedBox(height: AppSpace.s2),
        DsButton.primary(
          label: l10n.assignCourier,
          size: DsButtonSize.sm,
          expand: true,
          busy: state.isSaving,
          onPressed: () => _pickCourier(context, state),
        ),
      ],
    ];
  }

  List<Widget> _assigned(
    BuildContext context,
    CouriersState state,
    CourierDelivery run,
    bool canAssign,
    bool canUpdateStatus,
  ) {
    final l10n = l10nOf(context);

    return [
      Row(
        children: [
          const Icon(
            Icons.delivery_dining_outlined,
            size: 18,
            color: AppColors.textTertiary,
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Text(
              run.courier?.name ?? l10n.pickCourier,
              style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
            ),
          ),
          DsBadge(
            label: deliveryStatusLabel(context, run.status),
            tone: deliveryStatusTone(run.status),
          ),
        ],
      ),
      if (run.failReason != null && run.failReason!.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(
          run.failReason!,
          style: AppStyle.paraSm.copyWith(color: AppColors.textError),
        ),
      ],
      ..._moves(context, state, run, canAssign, canUpdateStatus),
    ];
  }

  List<Widget> _moves(
    BuildContext context,
    CouriersState state,
    CourierDelivery run,
    bool canAssign,
    bool canUpdateStatus,
  ) {
    final l10n = l10nOf(context);
    final bloc = context.read<CouriersBloc>();

    void move(DeliveryRunStatus status) =>
        bloc.add(CouriersMoveRun(deliveryId: run.id, status: status));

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

    Widget failButton() => DsButton(
      label: l10n.markFailed,
      variant: DsButtonVariant.danger,
      size: DsButtonSize.sm,
      expand: true,
      onPressed: fail,
    );

    switch (run.status) {
      case DeliveryRunStatus.assigned:
        return [
          if (canUpdateStatus) ...[
            const SizedBox(height: AppSpace.s2),
            DsButton.primary(
              label: l10n.markPickedUp,
              size: DsButtonSize.sm,
              expand: true,
              onPressed: () => move(DeliveryRunStatus.pickedUp),
            ),
            const SizedBox(height: AppSpace.s2),
            failButton(),
          ],
          // Still at the counter, so it can still change hands.
          if (canAssign) ...[
            const SizedBox(height: AppSpace.s2),
            DsButton(
              label: l10n.reassignCourier,
              size: DsButtonSize.sm,
              expand: true,
              onPressed: () => _pickCourier(context, state),
            ),
          ],
        ];
      case DeliveryRunStatus.pickedUp:
        if (!canUpdateStatus) return const [];
        return [
          const SizedBox(height: AppSpace.s2),
          DsButton.primary(
            label: l10n.markDelivered,
            size: DsButtonSize.sm,
            expand: true,
            onPressed: () => move(DeliveryRunStatus.delivered),
          ),
          const SizedBox(height: AppSpace.s2),
          failButton(),
        ];
      case DeliveryRunStatus.failed:
        // A run that did not arrive can go out again with somebody else.
        if (!canAssign) return const [];
        return [
          const SizedBox(height: AppSpace.s2),
          DsButton.primary(
            label: l10n.assignCourier,
            size: DsButtonSize.sm,
            expand: true,
            onPressed: () => _pickCourier(context, state),
          ),
        ];
      case DeliveryRunStatus.delivered:
        return const [];
    }
  }

  Future<void> _pickCourier(BuildContext context, CouriersState state) async {
    final bloc = context.read<CouriersBloc>();
    final courierId = await showAssignCourierDrawer(
      context: context,
      couriers: state.assignable,
    );
    if (courierId == null) return;
    bloc.add(CouriersAssign(orderId: orderId, courierId: courierId));
  }
}

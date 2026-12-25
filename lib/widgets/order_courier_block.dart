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
import 'order_delivery_panel.dart' show deliveryStatusChipKind;

/// Who is carrying this delivery order, on the order's own card.
///
/// The till only names a courier. Their phone does the rest — accept, set off,
/// arrive — and those states come back by sync, which is why there is nothing
/// here to press once a run is under way.
class OrderCourierBlock extends StatefulWidget {
  const OrderCourierBlock({super.key, required this.orderId});

  final String orderId;

  @override
  State<OrderCourierBlock> createState() => _OrderCourierBlockState();
}

class _OrderCourierBlockState extends State<OrderCourierBlock> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CouriersBloc>().add(CouriersLoadForOrder(widget.orderId));
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (!(user?.canAssignDeliveries ?? false)) return const SizedBox.shrink();

    return BlocBuilder<CouriersBloc, CouriersState>(
      builder: (context, state) {
        // Until the backend has answered there is nothing honest to draw —
        // "waiting for a courier" would be a guess.
        if (!state.knows(widget.orderId)) return const SizedBox.shrink();

        final delivery = state.deliveryFor(widget.orderId)!;

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.s2),
          child: Container(
            padding: const EdgeInsets.all(AppSpace.s3),
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(AppRadius.inner),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: delivery.hasCourier
                  ? _withCourier(context, state, delivery)
                  : _waiting(context, state),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _waiting(BuildContext context, CouriersState state) {
    final l10n = l10nOf(context);
    return [
      _line(l10n.waitingForCourier, AppColors.ink2),
      const SizedBox(height: AppSpace.s2),
      DsButton.primary(
        label: l10n.assignCourier,
        size: DsButtonSize.sm,
        expand: true,
        busy: state.isSaving,
        onPressed: () => _pick(context, state),
      ),
    ];
  }

  List<Widget> _withCourier(
    BuildContext context,
    CouriersState state,
    CourierDelivery delivery,
  ) {
    final l10n = l10nOf(context);
    final status = delivery.status;

    return [
      Row(
        children: [
          const GlassGlyph.of(
            Icons.local_shipping_outlined,
            size: 18,
            color: AppColors.ink2,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              delivery.courier!.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.label.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (status != null) ...[
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: GlassChip(
                label: deliveryStatusLabel(context, status),
                kind: deliveryStatusChipKind(status),
              ),
            ),
          ],
        ],
      ),
      // Once the courier has set off, the run is theirs: the till has nothing
      // left to offer, and whatever happens next arrives by sync.
      if (status != null && status.isBeforeTheRoad) ...[
        const SizedBox(height: AppSpace.s2),
        DsButton(
          label: l10n.reassignCourier,
          size: DsButtonSize.sm,
          expand: true,
          onPressed: () => _pick(context, state),
        ),
        const SizedBox(height: AppSpace.s2),
        DsButton(
          label: l10n.unassignCourier,
          variant: DsButtonVariant.danger,
          size: DsButtonSize.sm,
          expand: true,
          onPressed: () => context.read<CouriersBloc>().add(
            CouriersUnassign(widget.orderId),
          ),
        ),
      ],
    ];
  }

  Widget _line(String text, Color color) => Row(
    children: [
      const GlassGlyph.of(
        Icons.local_shipping_outlined,
        size: 18,
        color: AppColors.ink2,
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(text, style: AppStyle.label.copyWith(color: color)),
      ),
    ],
  );

  Future<void> _pick(BuildContext context, CouriersState state) async {
    final bloc = context.read<CouriersBloc>();
    final courierId = await showAssignCourierDrawer(
      context: context,
      couriers: state.assignable,
    );
    if (courierId == null) return;
    bloc.add(CouriersAssign(orderId: widget.orderId, courierId: courierId));
  }
}

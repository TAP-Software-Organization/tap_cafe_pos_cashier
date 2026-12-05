import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../providers/order_provider.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// The guests moved. Pick where to.
///
/// Only free tables are offered, free as the floor shows it
/// ([RestaurantTable.floorStatus]): a table with a bill of its own already
/// has somebody at it, a seated booking has its party there before any bill,
/// and a booked one is being kept for guests on their way.
Future<void> showMoveOrderDrawer(
  BuildContext context, {
  required PosOrder order,
}) {
  return showDsDrawer<void>(
    context: context,
    builder: (_) => MoveOrderDrawer(order: order),
  );
}

class MoveOrderDrawer extends StatefulWidget {
  const MoveOrderDrawer({super.key, required this.order});

  final PosOrder order;

  @override
  State<MoveOrderDrawer> createState() => _MoveOrderDrawerState();
}

class _MoveOrderDrawerState extends State<MoveOrderDrawer> {
  String? _picked;
  bool _busy = false;
  String? _error;

  Future<void> _move(String tableId, String tableName) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final l10n = l10nOf(context);
    try {
      await context.read<OrderProvider>().moveOrderToTable(
        widget.order.id,
        tableId,
      );
      if (!mounted) return;
      // The floor has changed under both tables — the one they left is free
      // now — so the grid behind this drawer is re-read, not left to guess.
      context.read<TablesControlBloc>().add(const TablesControlFetchAll());
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.orderMoved(tableName))),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return BlocBuilder<TablesControlBloc, TablesControlState>(
      builder: (context, state) {
        // Free, standing on its own, and not the one the order is already at.
        final free = state.tables
            .where(
              (t) =>
                  t.floorStatus == TableFloorStatus.free &&
                  !t.isJoinedToAnother &&
                  t.id != widget.order.tableId,
            )
            .toList();
        final hallName = {for (final h in state.halls) h.id: h.name};

        return DsDrawerSheet(
          title: l10n.moveOrder,
          subtitle: '#${widget.order.publicNumber}',
          onClose: () => Navigator.of(context).pop(),
          footer: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              DsButton(
                label: l10n.cancel,
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: AppSpace.s2),
              DsButton.primary(
                label: l10n.moveAction,
                busy: _busy,
                onPressed: _picked == null
                    ? null
                    : () => _move(
                        _picked!,
                        free.firstWhere((t) => t.id == _picked).name,
                      ),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.moveOrderHint,
                style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpace.s3),
                DsAlertBanner(
                  tone: DsTone.error,
                  title: _error!,
                  onDismissed: () => setState(() => _error = null),
                ),
              ],
              const SizedBox(height: AppSpace.s3),
              if (free.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s5),
                  child: Text(
                    l10n.noFreeTablesToMove,
                    style: AppStyle.paraSm.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                )
              else
                for (final table in free)
                  RadioListTile<String>(
                    value: table.id,
                    // ignore: deprecated_member_use
                    groupValue: _picked,
                    // ignore: deprecated_member_use
                    onChanged: _busy
                        ? null
                        : (id) => setState(() => _picked = id),
                    activeColor: AppColors.accentBrand,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      table.name,
                      style: AppStyle.labelSm.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      '${hallName[table.hallId] ?? ''} · '
                      '${l10n.seatsCount(table.seats)}',
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Push tables together for a banquet, or take the party apart again.
///
/// The bill stays on the table this was opened from: joining does not move
/// money, it only says where the party is sitting. Which is also why a table
/// that already has a bill is not offered — the server refuses it, and
/// offering it would be a promise the till cannot keep. Nor is one a booked
/// party is sitting at or on its way to: only tables the floor shows free.
Future<void> showJoinTablesDrawer(
  BuildContext context, {
  required RestaurantTable table,
}) {
  return showDsDrawer<void>(
    context: context,
    builder: (_) => JoinTablesDrawer(table: table),
  );
}

class JoinTablesDrawer extends StatefulWidget {
  const JoinTablesDrawer({super.key, required this.table});

  final RestaurantTable table;

  @override
  State<JoinTablesDrawer> createState() => _JoinTablesDrawerState();
}

class _JoinTablesDrawerState extends State<JoinTablesDrawer> {
  final Set<String> _picked = {};

  /// What can still be pushed into this party: the same hall and not already
  /// part of somebody else's. Busy and booked tables too (Rasul, 11 Dec
  /// 2026): the box 1.1.34 moves a busy table's bill to this one as a bill
  /// of its own, and a booking stays on its table.
  List<RestaurantTable> _candidates(TablesControlState state) {
    return state.tables
        .where(
          (t) =>
              t.id != widget.table.id &&
              t.hallId == widget.table.hallId &&
              !t.isJoinedToAnother &&
              !t.hasJoinedTables,
        )
        .toList();
  }

  void _join() {
    context.read<TablesControlBloc>().add(
      TablesControlJoinTables(
        headTableId: widget.table.id,
        tableIds: _picked.toList(),
      ),
    );
    Navigator.of(context).pop();
  }

  void _split() {
    context.read<TablesControlBloc>().add(
      TablesControlSplitTables(headTableId: widget.table.id),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return BlocBuilder<TablesControlBloc, TablesControlState>(
      builder: (context, state) {
        // The row the bloc holds, not the one this drawer was opened with:
        // joining reloads the floor, and the party has to be drawn as it is.
        final table = state.tables.firstWhere(
          (t) => t.id == widget.table.id,
          orElse: () => widget.table,
        );
        final candidates = _candidates(state);

        return DsDrawerSheet(
          title: l10n.joinTables,
          subtitle: table.name,
          onClose: () => Navigator.of(context).pop(),
          footer: Row(
            children: [
              if (table.hasJoinedTables)
                DsButton(
                  label: l10n.splitTables,
                  icon: Icons.call_split,
                  onPressed: _split,
                ),
              const Spacer(),
              DsButton(
                label: l10n.cancel,
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: AppSpace.s2),
              DsButton.primary(
                label: l10n.joinAction,
                onPressed: _picked.isEmpty ? null : _join,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (table.hasJoinedTables) ...[
                Text(
                  l10n.joinedTables,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpace.s2),
                Wrap(
                  spacing: AppSpace.s2,
                  runSpacing: AppSpace.s2,
                  children: [
                    for (final joined in table.joinedTables)
                      DsBadge(label: joined.name, tone: DsTone.brand),
                  ],
                ),
                const SizedBox(height: AppSpace.s5),
              ],
              Text(
                l10n.joinTablesHint(table.name),
                style: AppStyle.paraXs.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpace.s3),
              if (candidates.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s5),
                  child: Text(
                    l10n.noFreeTablesToJoin,
                    style: AppStyle.paraSm.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                )
              else
                for (final candidate in candidates)
                  CheckboxListTile(
                    value: _picked.contains(candidate.id),
                    onChanged: (on) => setState(() {
                      if (on == true) {
                        _picked.add(candidate.id);
                      } else {
                        _picked.remove(candidate.id);
                      }
                    }),
                    activeColor: AppColors.accentBrand,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      candidate.name,
                      style: AppStyle.labelSm.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      [
                        l10n.seatsCount(candidate.maxPeople),
                        if (candidate.floorStatus == TableFloorStatus.occupied)
                          l10n.joinBillMoves,
                        if (candidate.floorStatus == TableFloorStatus.reserved)
                          l10n.tableReserved,
                      ].join(' · '),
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

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../utils/colors.dart';
import '../utils/glass_layout.dart';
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
  // Не шторка сбоку, а карточка по центру, как окно «Пересадить» на
  // макете: столы плитками, выбранные — чёрные, красная кнопка внизу.
  return showDialog<void>(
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
    final g = GlassLayout.of(context);

    return BlocBuilder<TablesControlBloc, TablesControlState>(
      builder: (context, state) {
        // The row the bloc holds, not the one this drawer was opened with:
        // joining reloads the floor, and the party has to be drawn as it is.
        final table = state.tables.firstWhere(
          (t) => t.id == widget.table.id,
          orElse: () => widget.table,
        );
        final candidates = _candidates(state);
        final caption = AppStyle.caption.copyWith(color: AppColors.ink2);

        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.all(AppSpace.g7),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: GlassSurface(
              level: GlassLevel.solid,
              radius: AppRadius.card,
              padding: const EdgeInsets.all(AppSpace.g7),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.joinTables,
                    style: AppStyle.title.copyWith(color: AppColors.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.joinTablesHint(table.name),
                    style: AppStyle.label.copyWith(
                      color: AppColors.ink2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (table.hasJoinedTables) ...[
                    const SizedBox(height: AppSpace.g5),
                    Wrap(
                      spacing: AppSpace.g3,
                      runSpacing: AppSpace.g2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(l10n.joinedTables, style: caption),
                        for (final joined in table.joinedTables)
                          GlassChip(
                            label: joined.name,
                            kind: GlassChipKind.book,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpace.g5),
                  Flexible(
                    child: candidates.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpace.g7,
                            ),
                            child: Text(
                              l10n.noFreeTablesToJoin,
                              style: AppStyle.label.copyWith(
                                color: AppColors.ink2,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        : SingleChildScrollView(
                            // Тени плиток выходят за край.
                            clipBehavior: Clip.hardEdge,
                            padding: const EdgeInsets.all(2),
                            child: LayoutBuilder(
                              builder: (context, box) {
                                final columns = g.narrow ? 2 : 3;
                                const gap = AppSpace.g3;
                                final width =
                                    (box.maxWidth - gap * (columns - 1)) /
                                    columns;
                                return Wrap(
                                  spacing: gap,
                                  runSpacing: gap,
                                  children: [
                                    for (final candidate in candidates)
                                      SizedBox(
                                        width: width,
                                        child: _JoinTile(
                                          key: ValueKey(
                                            'join-table-${candidate.id}',
                                          ),
                                          table: candidate,
                                          picked: _picked.contains(
                                            candidate.id,
                                          ),
                                          onTap: () => setState(() {
                                            if (!_picked.remove(candidate.id)) {
                                              _picked.add(candidate.id);
                                            }
                                          }),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ),
                  ),
                  const SizedBox(height: AppSpace.g6),
                  Row(
                    children: [
                      // «Куда» с макета: к какому столу и сколько выбрано.
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.ordersGlassJoinWhich(table.name),
                              style: caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              l10n.ordersGlassJoinPicked(_picked.length),
                              style: AppStyle.body.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (table.hasJoinedTables) ...[
                        const SizedBox(width: AppSpace.g3),
                        GlassPill(
                          key: const ValueKey('join-split'),
                          label: g.narrow ? null : l10n.splitTables,
                          tooltip: l10n.splitTables,
                          icon: Icons.call_split,
                          blur: false,
                          onPressed: _split,
                        ),
                      ],
                      const SizedBox(width: AppSpace.g3),
                      GlassPill(
                        label: l10n.cancel,
                        blur: false,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: AppSpace.g3),
                      GlassPrimaryButton.compact(
                        key: const ValueKey('join-apply'),
                        label: l10n.joinAction,
                        icon: Icons.swap_horiz,
                        radius: AppRadius.pill,
                        onPressed: _picked.isEmpty ? null : _join,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Плитка стола в окне соединения — как в окне «Пересадить» на макете:
/// цветной блок с номером слева, справа места и пометка; выбранная — чёрная.
class _JoinTile extends StatelessWidget {
  const _JoinTile({
    super.key,
    required this.table,
    required this.picked,
    required this.onTap,
  });

  final RestaurantTable table;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final (fill, ink) = switch (table.floorStatus) {
      TableFloorStatus.occupied => (
        AppColors.stateBusy,
        AppColors.stateBusyInk,
      ),
      TableFloorStatus.reserved => (
        AppColors.stateBooked,
        AppColors.stateBookedInk,
      ),
      _ => (AppColors.stateFree, AppColors.stateFreeInk),
    };
    final note = [
      l10n.seatsCount(table.maxPeople),
      if (table.floorStatus == TableFloorStatus.occupied) l10n.joinBillMoves,
      if (table.floorStatus == TableFloorStatus.reserved) l10n.tableReserved,
    ].join(' · ');

    return Semantics(
      button: true,
      selected: picked,
      child: GlassSurface(
        level: picked ? GlassLevel.selected : GlassLevel.strong,
        radius: AppRadius.inner,
        height: 64,
        clip: true,
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 6, color: picked ? Colors.transparent : fill),
            const SizedBox(width: AppSpace.g4),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    table.name,
                    style: AppStyle.body.copyWith(
                      color: picked ? AppColors.onSelected : ink,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    note,
                    style: AppStyle.caption.copyWith(
                      color: picked
                          ? AppColors.onSelectedMuted
                          : AppColors.ink2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.g4),
              child: picked
                  ? const GlassGlyph(
                      GlassIcons.check,
                      size: 20,
                      color: AppColors.onSelected,
                    )
                  : const SizedBox(width: 20),
            ),
          ],
        ),
      ),
    );
  }
}

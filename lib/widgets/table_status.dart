import 'package:flutter/material.dart';

import '../models/restaurant_table.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';

/// The colours of a table's status, wherever the till shows it: the block at
/// the left of a floor card, and the pill beside a table in the cart.
///
/// [tint] is the background, [strong] is for large text on it (the card's
/// number), [label] for small text on it. Muted rather than loud — brick,
/// violet, green; the measured ratios are beside the tokens in [AppColors].
/// A free table is green, not grey: grey read as a disabled card.
typedef TableStatusColors = ({Color tint, Color strong, Color label});

/// Colours for [status] — pass [RestaurantTable.floorStatus], never the raw
/// stored status, so a seated booking is drawn as the taken table it is.
TableStatusColors tableStatusColors(TableFloorStatus status) =>
    switch (status) {
      TableFloorStatus.free => (
        tint: AppColors.tableFreeTint,
        strong: AppColors.tableFree,
        label: AppColors.tableFreeLabel,
      ),
      TableFloorStatus.occupied => (
        tint: AppColors.tableBusyTint,
        strong: AppColors.tableBusy,
        label: AppColors.tableBusyLabel,
      ),
      TableFloorStatus.reserved => (
        tint: AppColors.tableBookedTint,
        strong: AppColors.tableBooked,
        label: AppColors.tableBookedLabel,
      ),
    };

/// The status of a table as a small pill, in the floor card's colours: the
/// same table reads the same way on the floor and in the cart.
///
/// Shaped like the kit's `DsPill`; the colours come from the table's status
/// rather than from a tone, which has no brick, violet or floor green.
class TableStatusPill extends StatelessWidget {
  const TableStatusPill({super.key, required this.status, required this.label});

  final TableFloorStatus status;

  /// The status in words — the colour alone is no use to whoever cannot
  /// tell the colours apart.
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = tableStatusColors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.tint,
        borderRadius: BorderRadius.circular(AppRadius.r6),
      ),
      // 11 px, so the darker label tone: it clears 4.5:1 on every tint.
      child: Text(
        label,
        style: AppStyle.b4Medium.copyWith(color: colors.label),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

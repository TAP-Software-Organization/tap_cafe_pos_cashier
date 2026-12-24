import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/restaurant_hall.dart';
import '../../../models/restaurant_table.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../widgets/buttons.dart';
import '../shared/menu_control_section.dart';
import '../shared/menu_control_section_switcher.dart';
import 'assign_waiters_drawer.dart';
import 'hall_section.dart';

class HallsTab extends StatefulWidget {
  const HallsTab({
    super.key,
    required this.onSectionSelected,
    required this.visibleSections,
  });

  final ValueChanged<MenuControlSection> onSectionSelected;
  final List<MenuControlSection> visibleSections;

  @override
  State<HallsTab> createState() => _HallsTabState();
}

class _HallsTabState extends State<HallsTab> {
  RestaurantTable? _assignWaitersTable;

  List<RestaurantHall> _visibleHalls(TablesControlState state) {
    if (state.draftHallId == kNewHallId) {
      return [
        const RestaurantHall(id: kNewHallId, branchId: '', name: ''),
        ...state.halls,
      ];
    }
    return state.halls;
  }

  /// Черновик нового зала стоит первым и места ещё не имеет: перед ним
  /// ничего не поставить, и сам он не тянется.
  void _reorder(TablesControlState state, int from, int to) {
    final skip = state.draftHallId == kNewHallId ? 1 : 0;
    final ids = [for (final hall in state.halls) hall.id];
    final next = movedIds(ids, from - skip, to < skip ? 0 : to - skip);
    if (listEquals(next, ids)) return;
    context.read<TablesControlBloc>().add(TablesControlReorderHalls(next));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TablesControlBloc, TablesControlState>(
      listener: (context, state) {
        if (state.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.error == kFloorOrderUnsupported
                    ? l10nOfRead(context).floorOrderNeedsBoxUpdate
                    : state.error!,
              ),
            ),
          );
        }
      },
      builder: (context, state) {
        final halls = _visibleHalls(state);
        final assignTable = _assignWaitersTable == null
            ? null
            : state.tables
                  .where((table) => table.id == _assignWaitersTable!.id)
                  .firstOrNull;

        return Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      MenuControlSectionSwitcher(
                        selected: MenuControlSection.halls,
                        onSelected: widget.onSectionSelected,
                        visibleSections: widget.visibleSections,
                      ),
                      AppButton.primary(
                        onPressed: () {
                          context.read<TablesControlBloc>().add(
                            const TablesControlAddHall(),
                          );
                        },
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        boxShadow: [],
                        text: l10nOf(context).addHall,
                        style: AppStyle.b1Semibold,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: state.isLoading && halls.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : halls.isEmpty
                      ? Center(
                          child: Text(
                            l10nOf(context).noHallsYet,
                            style: AppStyle.h3Regular.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        )
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          buildDefaultDragHandles: false,
                          onReorder: (from, to) => _reorder(state, from, to),
                          itemCount: halls.length,
                          itemBuilder: (context, index) {
                            final hall = halls[index];
                            return HallSection(
                              key: ValueKey(hall.id),
                              hall: hall,
                              index: index,
                              tables: state.tablesForHall(hall.id),
                              isEditing:
                                  state.editingHallId == hall.id ||
                                  (hall.id == kNewHallId &&
                                      state.editingHallId == kNewHallId),
                              isDraft: hall.id == kNewHallId,
                              onAssignWaiters: (table) {
                                setState(() => _assignWaitersTable = table);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
            if (assignTable != null)
              Positioned.fill(
                child: Row(
                  children: [
                    AssignWaitersDrawer(
                      table: assignTable,
                      waiters: state.waiters,
                      onClose: () => setState(() => _assignWaitersTable = null),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _assignWaitersTable = null),
                        child: Container(color: AppColors.black.withAlpha(50)),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

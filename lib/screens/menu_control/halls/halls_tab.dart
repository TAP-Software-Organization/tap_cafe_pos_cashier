import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/restaurant_hall.dart';
import '../../../models/restaurant_table.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../widgets/ds/ds.dart';
import '../../../widgets/glass_section_scaffold.dart';
import '../shared/menu_control_section.dart';
import '../shared/menu_control_section_switcher.dart';
import 'assign_waiters_drawer.dart';
import 'hall_section.dart';

class HallsTab extends StatefulWidget {
  const HallsTab({
    super.key,
    required this.onSectionSelected,
    required this.visibleSections,
    this.tabs,
  });

  final ValueChanged<MenuControlSection> onSectionSelected;
  final List<MenuControlSection> visibleSections;

  /// Переключатель вкладок раздела, в котором залы стоят сейчас
  /// («Сотрудники» / «Залы и столы» в «Управлении»). Null — свой прежний
  /// переключатель по [visibleSections].
  final Widget? tabs;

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

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TablesControlBloc, TablesControlState>(
      listener: (context, state) {
        if (state.error != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.error!)));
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
            // Раскладка макета GlassHalls: вкладки раздела над списком залов,
            // «Добавить зал» — плиткой в правой колонке.
            GlassSectionScaffold(
              tabs:
                  widget.tabs ??
                  MenuControlSectionSwitcher(
                    selected: MenuControlSection.halls,
                    onSelected: widget.onSectionSelected,
                    visibleSections: widget.visibleSections,
                  ),
              actions: [
                GlassSectionAction(
                  label: l10nOf(context).addHall,
                  icon: Icons.add,
                  tone: GlassTileTone.primary,
                  onPressed: () {
                    context.read<TablesControlBloc>().add(
                      const TablesControlAddHall(),
                    );
                  },
                ),
              ],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                        : ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: halls.length,
                            itemBuilder: (context, index) {
                              final hall = halls[index];
                              return HallSection(
                                key: ValueKey(hall.id),
                                hall: hall,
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

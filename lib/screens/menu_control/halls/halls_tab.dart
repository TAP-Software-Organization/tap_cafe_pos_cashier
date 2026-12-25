import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/restaurant_hall.dart';
import '../../../models/restaurant_table.dart';
import '../../../utils/colors.dart';
import '../../../utils/glass_layout.dart';
import '../../../widgets/ds/ds.dart';
import '../../../widgets/glass_section_scaffold.dart';
import '../shared/menu_control_section.dart';
import '../shared/menu_control_section_switcher.dart';
import 'assign_waiters_drawer.dart';
import 'hall_list_row.dart';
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

  /// Зал, открытый в карточке справа. Null — первый в списке.
  String? _selectedId;

  /// Карточка зала держит своё состояние (поле названия, новая строка
  /// стола), а плитка «Добавить стол» зовёт её действие — по ключу.
  final _sections = <String, GlobalKey<HallSectionState>>{};

  GlobalKey<HallSectionState> _sectionKey(String id) =>
      _sections.putIfAbsent(id, GlobalKey<HallSectionState>.new);

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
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
        // Справа — зал, который сейчас называют (новый встаёт сюда сам),
        // иначе выбранный, иначе первый.
        RestaurantHall? byId(String? id) =>
            id == null ? null : halls.where((h) => h.id == id).firstOrNull;
        final selected =
            byId(state.editingHallId) ?? byId(_selectedId) ?? halls.firstOrNull;
        final section = selected == null ? null : _sectionKey(selected.id);

        final Widget body;
        if (state.isLoading && halls.isEmpty) {
          body = const Center(child: CircularProgressIndicator());
        } else if (halls.isEmpty) {
          body = GlassSectionEmpty(l10n.noHallsYet);
        } else {
          // Макет GlassHalls: слева залы с числом столов, справа — столы
          // выбранного зала.
          body = GlassMasterDetail(
            masterWidth: GlassLayout.of(context).narrow ? 200 : 248,
            // Каждый зал — своя строка с ключом: порядок залов (ветка
            // c/halls-order-soft-delete) включается заменой списка на
            // `ReorderableListView.builder(buildDefaultDragHandles: false,
            // onReorder: …)` и передачей `index` строке — без перекладки.
            // Черновик нового зала стоит первым и места не имеет: ему
            // `index` не дают.
            master: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: halls.length,
              itemBuilder: (context, index) {
                final hall = halls[index];
                return HallListRow(
                  key: ValueKey(hall.id),
                  hallId: hall.id,
                  label: hall.id == kNewHallId ? l10n.addHall : hall.name,
                  selected: hall.id == selected?.id,
                  count: state.tablesForHall(hall.id).length,
                  onTap: () => setState(() => _selectedId = hall.id),
                );
              },
            ),
            detail: selected == null
                ? const SizedBox.shrink()
                : HallSection(
                    key: section,
                    hall: selected,
                    tables: state.tablesForHall(selected.id),
                    isEditing:
                        state.editingHallId == selected.id ||
                        (selected.id == kNewHallId &&
                            state.editingHallId == kNewHallId),
                    isDraft: selected.id == kNewHallId,
                    onAssignWaiters: (table) {
                      setState(() => _assignWaitersTable = table);
                    },
                  ),
          );
        }

        return Stack(
          children: [
            // Раскладка макета GlassHalls: вкладки раздела над карточками,
            // «Добавить стол» и «Добавить зал» — плитками в правой колонке.
            GlassSectionScaffold(
              tabs:
                  widget.tabs ??
                  MenuControlSectionSwitcher(
                    selected: MenuControlSection.halls,
                    onSelected: widget.onSectionSelected,
                    visibleSections: widget.visibleSections,
                  ),
              actions: [
                // Единственное красное на экране. Стол добавляют в зал,
                // открытый справа; пока зала нет или его только называют,
                // добавлять некуда.
                GlassSectionAction(
                  label: l10n.addTable,
                  icon: Icons.add,
                  tone: GlassTileTone.primary,
                  onPressed: selected == null || selected.id == kNewHallId
                      ? null
                      : () => section!.currentState?.startAddingTable(),
                ),
                GlassSectionAction(
                  label: l10n.addHall,
                  icon: Icons.folder_outlined,
                  onPressed: () {
                    context.read<TablesControlBloc>().add(
                      const TablesControlAddHall(),
                    );
                  },
                ),
              ],
              child: body,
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

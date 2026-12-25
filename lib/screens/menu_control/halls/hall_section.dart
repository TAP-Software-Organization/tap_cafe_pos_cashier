import 'package:flutter/material.dart';

import '../../../widgets/ds/ds.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/restaurant_hall.dart';
import '../../../models/restaurant_table.dart';
import '../../../utils/colors.dart';
import '../../../utils/glass_layout.dart';
import '../../../widgets/glass_section_scaffold.dart';
import '../../../widgets/confirm_dialog.dart';
import 'table_row.dart';
import '../../../utils/tokens.dart';

class HallSection extends StatefulWidget {
  const HallSection({
    super.key,
    required this.hall,
    required this.tables,
    required this.isEditing,
    required this.isDraft,
    this.onAssignWaiters,
  });

  final RestaurantHall hall;
  final List<RestaurantTable> tables;
  final bool isEditing;
  final bool isDraft;
  final ValueChanged<RestaurantTable>? onAssignWaiters;

  @override
  State<HallSection> createState() => HallSectionState();
}

class HallSectionState extends State<HallSection> {
  bool _isAddingTable = false;
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.hall.name);
  }

  @override
  void didUpdateWidget(covariant HallSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hall.id != widget.hall.id ||
        (oldWidget.isEditing && !widget.isEditing)) {
      _nameController.text = widget.hall.name;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _saveHall() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).enterHallName)),
      );
      return;
    }

    context.read<TablesControlBloc>().add(
      TablesControlSaveHall(
        hallId: widget.isDraft ? kNewHallId : widget.hall.id,
        name: name,
      ),
    );
  }

  void _deleteHall() {
    if (widget.isDraft) {
      context.read<TablesControlBloc>().add(
        TablesControlCancelEditHall(kNewHallId),
      );
      return;
    }

    showConfirmDialog(
      context: context,
      title: l10nOfRead(context).deleteHall,
      message: l10nOfRead(context).deleteHallConfirm(widget.hall.name),
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: l10nOfRead(context).delete,
      confirmIsDestructive: true,
      onConfirm: () {
        context.read<TablesControlBloc>().add(
          TablesControlDeleteHall(widget.hall.id),
        );
      },
    );
  }

  /// «Добавить стол» — плитка в правой колонке экрана: внизу списка
  /// открывается строка нового стола.
  void startAddingTable() => setState(() => _isAddingTable = true);

  @override
  Widget build(BuildContext context) {
    // Без своей карточки: стекло даёт экран, в котором зал стоит. Шапка на
    // месте, столы листаются под ней.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.isEditing ? _buildEditHeader() : _buildNormalHeader(),
        if (!widget.isEditing) ...[
          // Новая строка — над списком, а не в нём: её не надо искать под
          // столами, и в списке остаются только столы, у которых есть место.
          if (_isAddingTable)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TableRowCard(
                key: const ValueKey('new_table'),
                hallId: widget.hall.id,
                isCreating: true,
                onCancelCreate: () => setState(() => _isAddingTable = false),
              ),
            ),
          Expanded(
            // Каждый стол — своя строка с ключом: порядок столов (ветка
            // c/halls-order-soft-delete) включается заменой списка на
            // `ReorderableListView.builder(buildDefaultDragHandles: false,
            // onReorder: …)` и передачей `index` строке — без перекладки.
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              itemCount: widget.tables.length,
              itemBuilder: (context, index) {
                final table = widget.tables[index];
                return TableRowCard(
                  key: ValueKey(table.id),
                  table: table,
                  onAssignWaiters: widget.onAssignWaiters,
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEditHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: DsField(
              label: l10nOf(context).hallName,
              controller: _nameController,
            ),
          ),
          const SizedBox(width: 12),
          GlassPill(
            label: l10nOf(context).cancel,
            tone: GlassPillTone.strong,
            height: AppLayout.control,
            blur: false,
            onPressed: () {
              context.read<TablesControlBloc>().add(
                TablesControlCancelEditHall(
                  widget.isDraft ? kNewHallId : widget.hall.id,
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          // Чёрная, не красная: красным на экране остаётся одна плитка справа.
          GlassPill(
            label: l10nOf(context).save,
            tone: GlassPillTone.selected,
            height: AppLayout.control,
            blur: false,
            onPressed: _saveHall,
          ),
        ],
      ),
    );
  }

  /// Шапка карточки зала, как на макете `GlassHalls`: название, серым —
  /// сколько столов и мест; справа «Переименовать», «Удалить зал» и
  /// выключатель самого зала.
  Widget _buildNormalHeader() {
    final l10n = l10nOf(context);
    final narrow = GlassLayout.of(context).narrow;
    final seats = widget.tables
        .where((t) => !t.timeOnly)
        .fold<int>(0, (sum, t) => sum + t.maxPeople);
    return GlassSectionHeader(
      title: widget.hall.name,
      subtitle:
          '${l10n.secGlassHallTables(widget.tables.length)} · '
          '${l10n.maxPeople.toLowerCase()}: $seats',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // На экране уже 1200 — значками с подсказкой: рядом с длинным
          // названием зала двум подписям тесно.
          if (narrow)
            GlassIconButton(
              icon: Icons.edit_outlined,
              tooltip: l10n.secGlassHallRename,
              size: AppLayout.touchMin,
              level: GlassLevel.strong,
              blur: false,
              onPressed: _startEditing,
            )
          else
            GlassRowEditPill(
              label: l10n.secGlassHallRename,
              onPressed: _startEditing,
            ),
          const SizedBox(width: 8),
          if (narrow)
            GlassIconButton(
              icon: Icons.delete_outline,
              tooltip: l10n.deleteHall,
              size: AppLayout.touchMin,
              level: GlassLevel.strong,
              color: AppColors.tintInk,
              blur: false,
              onPressed: _deleteHall,
            )
          else
            GlassPill(
              label: l10n.deleteHall,
              icon: Icons.delete_outline,
              tone: GlassPillTone.danger,
              height: AppLayout.touchMin,
              horizontalPadding: AppSpace.g6,
              blur: false,
              onPressed: _deleteHall,
            ),
          const SizedBox(width: 10),
          DsSwitch(
            value: widget.hall.isActive,
            onChanged: (value) {
              context.read<TablesControlBloc>().add(
                TablesControlToggleHallAvailability(
                  hallId: widget.hall.id,
                  isActive: value,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _startEditing() {
    context.read<TablesControlBloc>().add(
      TablesControlStartEditingHall(widget.hall.id),
    );
  }
}

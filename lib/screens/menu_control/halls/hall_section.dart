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
    this.index,
    this.onAssignWaiters,
  });

  final RestaurantHall hall;
  final List<RestaurantTable> tables;
  final bool isEditing;
  final bool isDraft;

  /// Место в списке залов — за что тянуть. Без него зал не перетаскивается.
  final int? index;
  final ValueChanged<RestaurantTable>? onAssignWaiters;

  @override
  State<HallSection> createState() => _HallSectionState();
}

class _HallSectionState extends State<HallSection> {
  bool _isExpanded = true;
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

  void _reorderTables(int from, int to) {
    final ids = [for (final table in widget.tables) table.id];
    final next = movedIds(ids, from, to);
    if (listEquals(next, ids)) return;
    context.read<TablesControlBloc>().add(
      TablesControlReorderTables(hallId: widget.hall.id, ids: next),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(AppRadius.r14),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.r14),
        child: Column(
          children: [
            widget.isEditing ? _buildEditHeader() : _buildNormalHeader(),
            if (_isExpanded && !widget.isEditing)
              Column(
                children: [
                  ReorderableListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    onReorder: _reorderTables,
                    children: [
                      for (final (index, table) in widget.tables.indexed)
                        TableRowCard(
                          key: ValueKey(table.id),
                          table: table,
                          index: index,
                          onAssignWaiters: widget.onAssignWaiters,
                        ),
                    ],
                  ),
                  if (_isAddingTable)
                    TableRowCard(
                      key: const ValueKey('new_table'),
                      hallId: widget.hall.id,
                      isCreating: true,
                      onCancelCreate: () =>
                          setState(() => _isAddingTable = false),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _nameController,
              decoration: InputDecoration(
                hintText: l10nOf(context).hallName,
                hintStyle: AppStyle.b2Medium.copyWith(
                  color: AppColors.textDisabled,
                ),
                fillColor: AppColors.white,
                filled: true,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppColors.borderSubtle),
                ),
              ),
              style: AppStyle.b2Medium,
            ),
          ),
          const SizedBox(width: 12),
          AppButton.primary(
            height: 40,
            onPressed: _saveHall,
            padding: const EdgeInsets.symmetric(horizontal: 38, vertical: 8),
            text: l10nOf(context).save,
            style: AppStyle.b1Semibold,
            boxShadow: [],
          ),
          const SizedBox(width: 12),
          AppButton.secondary(
            onPressed: () {
              context.read<TablesControlBloc>().add(
                TablesControlCancelEditHall(
                  widget.isDraft ? kNewHallId : widget.hall.id,
                ),
              );
            },
            height: 40,
            color: AppColors.backgroundDefault,
            text: l10nOf(context).cancel,
            style: AppStyle.b1Semibold,
            boxShadow: [],
            padding: const EdgeInsets.symmetric(horizontal: 23, vertical: 8),
          ),
        ],
      ),
    );
  }

  Widget _buildNormalHeader() {
    return GestureDetector(
      onTap: () => setState(() => _isExpanded = !_isExpanded),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            if (widget.index != null) ...[
              ReorderableDragStartListener(
                key: ValueKey('drag-hall-${widget.hall.id}'),
                index: widget.index!,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.drag_handle, color: AppColors.textTertiary),
                ),
              ),
              const SizedBox(width: 4),
            ],
            Text(widget.hall.name, style: AppStyle.b1Semibold),
            const SizedBox(width: 12),
            Container(height: 18, width: 1, color: AppColors.borderDefault),
            const SizedBox(width: 12),
            Text(
              l10nOf(context).items(widget.tables.length),
              style: AppStyle.b2Medium,
            ),
            const SizedBox(width: 4),
            Icon(
              _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: AppColors.textSecondary,
            ),
            const Spacer(),
            AppButton.primary(
              onPressed: () => setState(() => _isAddingTable = true),
              text: l10nOf(context).addTable,
              style: AppStyle.b3Semibold,
              boxShadow: [],
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            ),
            const SizedBox(width: 8),
            AppButton.secondary(
              onPressed: () {
                context.read<TablesControlBloc>().add(
                  TablesControlStartEditingHall(widget.hall.id),
                );
              },
              text: l10nOf(context).edit,
              style: AppStyle.b3Semibold,
              color: AppColors.backgroundDefault,
              boxShadow: [],
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            ),
            const SizedBox(width: 8),
            AppButton(
              onPressed: _deleteHall,
              text: l10nOf(context).delete,
              style: AppStyle.b3Semibold.copyWith(color: AppColors.textError),
              color: AppColors.backgroundErrorSoft,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            ),
            const SizedBox(width: 8),
            Switch(
              value: widget.hall.isActive,
              inactiveTrackColor: AppColors.backgroundDefault,
              inactiveThumbColor: AppColors.backgroundDefault,
              activeTrackColor: AppColors.success500,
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
      ),
    );
  }
}

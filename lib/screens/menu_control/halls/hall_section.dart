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
    this.onAssignWaiters,
  });

  final RestaurantHall hall;
  final List<RestaurantTable> tables;
  final bool isEditing;
  final bool isDraft;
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
                  ...widget.tables.map(
                    (table) => TableRowCard(
                      key: ValueKey(table.id),
                      table: table,
                      onAssignWaiters: widget.onAssignWaiters,
                    ),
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
          BistroButton.primary(
            height: 40,
            onPressed: _saveHall,
            padding: const EdgeInsets.symmetric(horizontal: 38, vertical: 8),
            text: l10nOf(context).save,
            style: AppStyle.b1Semibold,
            boxShadow: [],
          ),
          const SizedBox(width: 12),
          BistroButton.secondary(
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
        child: Row(
          children: [
            Text(widget.hall.name, style: AppStyle.h3Semibold),
            const SizedBox(width: 20),
            Container(height: 24, width: 1, color: AppColors.borderDefault),
            const SizedBox(width: 20),
            Text(
              l10nOf(context).items(widget.tables.length),
              style: AppStyle.b1Medium,
            ),
            const SizedBox(width: 4),
            Icon(
              _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: AppColors.textSecondary,
            ),
            const Spacer(),
            BistroButton.primary(
              onPressed: () => setState(() => _isAddingTable = true),
              text: l10nOf(context).addTable,
              style: AppStyle.b2Semibold,
              boxShadow: [],
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            const SizedBox(width: 10),
            BistroButton.secondary(
              onPressed: () {
                context.read<TablesControlBloc>().add(
                  TablesControlStartEditingHall(widget.hall.id),
                );
              },
              text: l10nOf(context).edit,
              style: AppStyle.b2Semibold,
              color: AppColors.backgroundDefault,
              boxShadow: [],
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
            ),
            const SizedBox(width: 10),
            BistroButton(
              onPressed: _deleteHall,
              text: l10nOf(context).delete,
              style: AppStyle.b2Semibold.copyWith(color: AppColors.textError),
              color: AppColors.backgroundErrorSoft,
              padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 8),
            ),
            const SizedBox(width: 10),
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

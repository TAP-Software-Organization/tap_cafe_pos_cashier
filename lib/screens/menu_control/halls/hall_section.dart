import 'package:flutter/material.dart';

import '../../../widgets/ds/ds.dart';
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
      // Карточка группы в облике «Стекло»: светлое стекло, скругление 22,
      // строки внутри — на волосяной линии.
      decoration: BoxDecoration(
        color: AppColors.glassFallback,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: AppColors.glassEdge),
        boxShadow: AppShadow.inset,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.tile),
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
          // Чёрная, не красная: красным на экране остаётся одна плитка справа.
          AppButton.primary(
            color: AppColors.selected,
            height: 40,
            onPressed: _saveHall,
            padding: const EdgeInsets.symmetric(horizontal: 38, vertical: 8),
            text: l10nOf(context).save,
            style: AppStyle.b1Semibold,
            boxShadow: [],
          ),
          const SizedBox(width: 12),
          GlassPill(
            label: l10nOf(context).cancel,
            tone: GlassPillTone.strong,
            height: AppLayout.touchMin,
            horizontalPadding: AppSpace.g6,
            blur: false,
            onPressed: () {
              context.read<TablesControlBloc>().add(
                TablesControlCancelEditHall(
                  widget.isDraft ? kNewHallId : widget.hall.id,
                ),
              );
            },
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
            // Название и число столов занимают то, что осталось от кнопок,
            // и длинное название сокращается: в «Управлении» справа стоит
            // колонка действий, и шапке зала досталось меньше ширины.
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      widget.hall.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.b1Semibold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    height: 18,
                    width: 1,
                    color: AppColors.borderDefault,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    l10nOf(context).items(widget.tables.length),
                    maxLines: 1,
                    style: AppStyle.b2Medium,
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Не красная: такая кнопка стоит в шапке каждого зала, а красное
            // на экране одно — «Добавить зал» справа.
            GlassPill(
              label: l10nOf(context).addTable,
              tone: GlassPillTone.strong,
              height: AppLayout.touchMin,
              horizontalPadding: AppSpace.g6,
              blur: false,
              onPressed: () => setState(() => _isAddingTable = true),
            ),
            const SizedBox(width: 8),
            GlassPill(
              label: l10nOf(context).edit,
              tone: GlassPillTone.strong,
              height: AppLayout.touchMin,
              horizontalPadding: AppSpace.g6,
              blur: false,
              onPressed: () {
                context.read<TablesControlBloc>().add(
                  TablesControlStartEditingHall(widget.hall.id),
                );
              },
            ),
            const SizedBox(width: 8),
            GlassPill(
              label: l10nOf(context).delete,
              tone: GlassPillTone.danger,
              height: AppLayout.touchMin,
              horizontalPadding: AppSpace.g6,
              blur: false,
              onPressed: _deleteHall,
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

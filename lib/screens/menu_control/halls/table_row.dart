import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/restaurant_table.dart';
import '../../../models/staff_member.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../widgets/buttons.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../utils/tokens.dart';
import '../../../widgets/ds/ds_segment.dart';

class TableRowCard extends StatefulWidget {
  const TableRowCard({
    super.key,
    this.table,
    this.hallId,
    this.isCreating = false,
    this.index,
    this.onCancelCreate,
    this.onAssignWaiters,
  });

  final RestaurantTable? table;
  final String? hallId;
  final bool isCreating;

  /// Место в зале — за что тянуть. Без него стол не перетаскивается.
  final int? index;
  final VoidCallback? onCancelCreate;
  final ValueChanged<RestaurantTable>? onAssignWaiters;

  @override
  State<TableRowCard> createState() => _TableRowCardState();
}

class _TableRowCardState extends State<TableRowCard> {
  bool _isEditing = false;
  late final TextEditingController _nameController;
  late final TextEditingController _maxPeopleController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.isCreating;
    _nameController = TextEditingController(text: widget.table?.name ?? '');
    _maxPeopleController = TextEditingController(
      text: widget.table?.maxPeople.toString() ?? '4',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _maxPeopleController.dispose();
    super.dispose();
  }

  int get _maxPeople => int.tryParse(_maxPeopleController.text.trim()) ?? 4;

  /// Стол продаётся только часами — бильярд, приставка, караоке.
  ///
  /// Признак ставят руками, а не выводят из тарифа: тариф заводится на зал
  /// целиком, и правило «есть тариф — значит бильярд» оставило бы кафе без
  /// стола, куда пробить еду (Расул, 16 дек 2026).
  late bool _timeOnly = widget.table?.timeOnly ?? false;

  Future<void> _handleSave() async {
    if (_isSaving) return;

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).enterTableName)),
      );
      return;
    }

    setState(() => _isSaving = true);
    final bloc = context.read<TablesControlBloc>();

    if (widget.isCreating) {
      bloc.add(
        TablesControlCreateTable(
          hallId: widget.hallId!,
          name: name,
          maxPeople: _maxPeople,
          timeOnly: _timeOnly,
        ),
      );
    } else {
      bloc.add(
        TablesControlUpdateTable(
          tableId: widget.table!.id,
          name: name,
          maxPeople: _maxPeople,
          timeOnly: _timeOnly,
        ),
      );
    }

    await bloc.stream.firstWhere((state) => !state.isSaving);
    if (!mounted) return;

    setState(() {
      _isSaving = false;
      if (bloc.state.error == null) {
        _isEditing = false;
        widget.onCancelCreate?.call();
      }
    });
  }

  void _handleDelete() {
    final table = widget.table;
    if (table == null) return;

    showConfirmDialog(
      context: context,
      title: l10nOfRead(context).deleteTable,
      message: l10nOfRead(context).deleteTableConfirm(table.name),
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: l10nOfRead(context).delete,
      confirmIsDestructive: true,
      onConfirm: () {
        context.read<TablesControlBloc>().add(
          TablesControlDeleteTable(table.id),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isEditing) {
      return _buildEditRow();
    }
    return _buildCompactRow();
  }

  Widget _buildEditRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.borderDefault)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextField(
              controller: _nameController,
              decoration: InputDecoration(
                hintText: l10nOf(context).tableName,
                hintStyle: AppStyle.b2Medium.copyWith(
                  color: AppColors.textDisabled,
                ),
                fillColor: AppColors.backgroundSecondary,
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
          SizedBox(
            width: 120,
            child: TextField(
              controller: _maxPeopleController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                hintText: l10nOf(context).maxPeople,
                hintStyle: AppStyle.b2Medium.copyWith(
                  color: AppColors.textDisabled,
                ),
                fillColor: AppColors.backgroundSecondary,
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
          // Нажимается вся надпись, а не один рычажок: пальцем по кассе.
          InkWell(
            key: const ValueKey('table-time-only'),
            onTap: () => setState(() => _timeOnly = !_timeOnly),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DsSwitch(
                    value: _timeOnly,
                    onChanged: (on) => setState(() => _timeOnly = on),
                  ),
                  const SizedBox(width: 6),
                  Text(l10nOf(context).tableTimeOnly, style: AppStyle.b2Medium),
                ],
              ),
            ),
          ),
          const Spacer(),
          AppButton.primary(
            onPressed: _isSaving ? () {} : _handleSave,
            text: widget.isCreating
                ? l10nOf(context).addTable
                : l10nOf(context).save,
            style: AppStyle.b2Semibold,
            boxShadow: [],
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          ),
          const SizedBox(width: 12),
          AppButton(
            onPressed: () {
              if (widget.isCreating) {
                widget.onCancelCreate?.call();
              } else {
                setState(() {
                  _isEditing = false;
                  _nameController.text = widget.table?.name ?? '';
                  _maxPeopleController.text =
                      widget.table?.maxPeople.toString() ?? '4';
                  _timeOnly = widget.table?.timeOnly ?? false;
                });
              }
            },
            text: l10nOf(context).cancel,
            color: AppColors.backgroundDefault,
            style: AppStyle.b2Semibold,
            boxShadow: [],
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactRow() {
    final table = widget.table!;
    return BlocBuilder<TablesControlBloc, TablesControlState>(
      buildWhen: (previous, current) {
        final previousTable = previous.tables
            .where((item) => item.id == table.id)
            .firstOrNull;
        final currentTable = current.tables
            .where((item) => item.id == table.id)
            .firstOrNull;
        return previous.waiters != current.waiters ||
            previousTable?.assignedWaiterIds !=
                currentTable?.assignedWaiterIds ||
            previous.isSaving != current.isSaving;
      },
      builder: (context, state) {
        final currentTable = state.tables.firstWhere(
          (item) => item.id == table.id,
          orElse: () => table,
        );

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: const BoxDecoration(
            color: AppColors.white,
            border: Border(top: BorderSide(color: AppColors.borderDefault)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (widget.index != null) ...[
                ReorderableDragStartListener(
                  key: ValueKey('drag-table-${table.id}'),
                  index: widget.index!,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.drag_handle,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              SizedBox(
                width: 100,
                child: Text(currentTable.name, style: AppStyle.b1Semibold),
              ),
              const SizedBox(width: 12),
              Container(width: 1, height: 18, color: AppColors.borderDefault),
              const SizedBox(width: 12),
              SizedBox(
                width: 96,
                child: Text(
                  currentTable.timeOnly
                      ? l10nOf(context).tableTimeOnly
                      : '${l10nOf(context).maxPeople}: ${currentTable.maxPeople}',
                  style: AppStyle.b2Medium,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildWaiterSection(context, state, currentTable),
              ),
              AppButton.secondary(
                onPressed: () => setState(() => _isEditing = true),
                text: l10nOf(context).edit,
                style: AppStyle.b3Semibold,
                color: AppColors.backgroundDefault,
                boxShadow: [],
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
              ),
              const SizedBox(width: 8),
              AppButton(
                onPressed: _handleDelete,
                text: l10nOf(context).delete,
                style: AppStyle.b3Semibold.copyWith(color: AppColors.textError),
                color: AppColors.backgroundErrorSoft,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWaiterSection(
    BuildContext context,
    TablesControlState state,
    RestaurantTable table,
  ) {
    final assignedWaiters = table.assignedWaiterIds
        .map(state.waiterById)
        .whereType<StaffMember>()
        .toList();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '${l10nOf(context).waiters}:',
          style: AppStyle.b2Medium.copyWith(color: AppColors.textSecondary),
        ),
        for (final waiter in assignedWaiters)
          _WaiterChip(label: waiter.displayName),
        for (final waiterId in table.assignedWaiterIds)
          if (state.waiterById(waiterId) == null)
            _WaiterChip(label: waiterId.substring(0, 8)),
        InkWell(
          onTap: state.isSaving
              ? null
              : () => widget.onAssignWaiters?.call(table),
          borderRadius: BorderRadius.circular(AppRadius.r12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.backgroundDefault,
              borderRadius: BorderRadius.circular(AppRadius.r12),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.add, size: 16),
                const SizedBox(width: 4),
                Text(l10nOf(context).assignWaiter, style: AppStyle.b2Semibold),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _WaiterChip extends StatelessWidget {
  const _WaiterChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary50,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        border: Border.all(color: AppColors.primary200),
      ),
      child: Text(label, style: AppStyle.b2Semibold),
    );
  }
}

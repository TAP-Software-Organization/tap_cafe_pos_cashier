import 'package:flutter/material.dart';

import '../../../widgets/ds/ds.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/restaurant_table.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../utils/glass_layout.dart';
import '../../../widgets/glass_section_scaffold.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../utils/tokens.dart';
import 'hall_list_row.dart';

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

  /// Место в зале — за что тянуть: слева у строки появляется ручка. Null —
  /// стол не перетаскивается, ручки нет (вид макета `GlassHalls`).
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
    final l10n = l10nOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.hair)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.end,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                width: 200,
                child: DsField(
                  label: l10n.tableName,
                  controller: _nameController,
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 96,
                child: DsField(
                  label: l10n.maxPeople,
                  controller: _maxPeopleController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
            ],
          ),
          // Нажимается вся надпись, а не один рычажок: пальцем по кассе.
          InkWell(
            key: const ValueKey('table-time-only'),
            onTap: () => setState(() => _timeOnly = !_timeOnly),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DsSwitch(
                    value: _timeOnly,
                    onChanged: (on) => setState(() => _timeOnly = on),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.tableTimeOnly,
                    style: AppStyle.label.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassPill(
                label: l10n.cancel,
                tone: GlassPillTone.strong,
                height: AppLayout.control,
                blur: false,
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
              ),
              const SizedBox(width: 8),
              // Чёрная, не красная: красным на экране остаётся одна плитка
              // справа.
              GlassPill(
                label: widget.isCreating ? l10n.addTable : l10n.save,
                tone: GlassPillTone.selected,
                height: AppLayout.control,
                blur: false,
                onPressed: _isSaving ? null : _handleSave,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Что написать в зелёном квадрате строки: номер стола, если он есть в
  /// названии («Стол 12» → «12»), иначе первая буква.
  static String badgeOf(String name) {
    final digits = RegExp(r'\d+').firstMatch(name)?.group(0);
    if (digits != null) return digits;
    final trimmed = name.trim();
    return trimmed.isEmpty ? '' : trimmed.characters.first.toUpperCase();
  }

  /// Строка макета GlassHalls: номер в зелёном квадрате, название и серым —
  /// сколько мест, официанты серыми таблетками, справа «Официанты»,
  /// карандаш и корзина.
  Widget _buildCompactRow() {
    final table = widget.table!;
    final l10n = l10nOf(context);
    final narrow = GlassLayout.of(context).narrow;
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
        final assign = state.isSaving
            ? null
            : () => widget.onAssignWaiters?.call(currentTable);

        return Container(
          constraints: const BoxConstraints(minHeight: 62),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.hair)),
          ),
          child: Row(
            children: [
              // Место под ручку порядка — слева, перед номером стола.
              if (widget.index != null) ...[
                GlassDragHandle(
                  key: ValueKey('drag-table-${table.id}'),
                  index: widget.index!,
                ),
                const SizedBox(width: 4),
              ],
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: AppColors.okSoft,
                  borderRadius: BorderRadius.circular(AppRadius.inner),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    badgeOf(currentTable.name),
                    maxLines: 1,
                    style: AppStyle.sum.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ok,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: narrow ? 96 : 120,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      currentTable.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.body.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      currentTable.timeOnly
                          ? l10n.tableTimeOnly
                          : '${l10n.maxPeople}: ${currentTable.maxPeople}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildWaiterSection(context, state, currentTable),
              ),
              const SizedBox(width: 8),
              if (narrow)
                GlassIconButton(
                  icon: Icons.people_outline,
                  tooltip: l10n.waiters,
                  size: AppLayout.touchMin,
                  level: GlassLevel.strong,
                  blur: false,
                  onPressed: assign,
                )
              else
                GlassRowEditPill(
                  label: l10n.waiters,
                  icon: Icons.people_outline,
                  onPressed: assign,
                ),
              const SizedBox(width: 8),
              GlassIconButton(
                icon: Icons.edit_outlined,
                tooltip: l10n.edit,
                size: AppLayout.touchMin,
                level: GlassLevel.strong,
                blur: false,
                onPressed: () => setState(() => _isEditing = true),
              ),
              const SizedBox(width: 8),
              GlassIconButton(
                icon: Icons.delete_outline,
                tooltip: l10n.delete,
                size: AppLayout.touchMin,
                level: GlassLevel.strong,
                color: AppColors.tintInk,
                blur: false,
                onPressed: _handleDelete,
              ),
            ],
          ),
        );
      },
    );
  }

  /// Кто обслуживает стол — серыми таблетками в одну строку; никого —
  /// так и написано.
  Widget _buildWaiterSection(
    BuildContext context,
    TablesControlState state,
    RestaurantTable table,
  ) {
    final names = [
      for (final id in table.assignedWaiterIds)
        state.waiterById(id)?.displayName ?? id.substring(0, 8),
    ];
    if (names.isEmpty) {
      return Text(
        l10nOf(context).secGlassHallNoWaiter,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppStyle.caption.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.ink2,
        ),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (i, name) in names.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            GlassChip(label: name),
          ],
        ],
      ),
    );
  }
}

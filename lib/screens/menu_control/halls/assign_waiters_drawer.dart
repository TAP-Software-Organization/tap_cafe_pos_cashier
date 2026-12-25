import '../../../widgets/ds/ds.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/blocs.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/restaurant_table.dart';
import '../../../models/staff_member.dart';
import '../../../utils/colors.dart';
import '../../../utils/style.dart';
import '../../../widgets/buttons.dart';
import '../../../widgets/staff_name.dart';

class AssignWaitersDrawer extends StatefulWidget {
  const AssignWaitersDrawer({
    super.key,
    required this.table,
    required this.waiters,
    required this.onClose,
  });

  final RestaurantTable table;
  final List<StaffMember> waiters;
  final VoidCallback onClose;

  @override
  State<AssignWaitersDrawer> createState() => _AssignWaitersDrawerState();
}

class _AssignWaitersDrawerState extends State<AssignWaitersDrawer> {
  late final Set<String> _selectedIds;

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.table.assignedWaiterIds.toSet();
  }

  Future<void> _save() async {
    final bloc = context.read<TablesControlBloc>();
    if (bloc.state.isSaving) return;

    bloc.add(
      TablesControlSyncWaiters(
        tableId: widget.table.id,
        waiterIds: _selectedIds.toList(),
      ),
    );

    await bloc.stream.firstWhere((state) => !state.isSaving);
    if (!mounted) return;
    if (bloc.state.error == null) {
      widget.onClose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 16,
      child: Container(
        width: 420,
        color: AppColors.lightBackground,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10nOf(context).assignWaiter,
                          style: AppStyle.h3Semibold,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.table.name,
                          style: AppStyle.b2Regular.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onClose,
                    icon: const GlassGlyph.of(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: widget.waiters.isEmpty
                  ? Center(
                      child: Text(
                        l10nOf(context).noWaitersAvailable,
                        style: AppStyle.b1Regular.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      itemCount: widget.waiters.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final waiter = widget.waiters[index];
                        final isSelected = _selectedIds.contains(waiter.id);
                        return InkWell(
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedIds.remove(waiter.id);
                              } else {
                                _selectedIds.add(waiter.id);
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.borderSubtle,
                              ),
                            ),
                            child: Row(
                              children: [
                                Checkbox(
                                  value: isSelected,
                                  activeColor: AppColors.primary,
                                  onChanged: (value) {
                                    setState(() {
                                      if (value == true) {
                                        _selectedIds.add(waiter.id);
                                      } else {
                                        _selectedIds.remove(waiter.id);
                                      }
                                    });
                                  },
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      StaffNameText(
                                        name: waiter.displayName,
                                        roles: [
                                          if (waiter.roleName.isNotEmpty)
                                            waiter.roleName,
                                        ],
                                        style: AppStyle.b1Semibold,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        waiter.phone,
                                        style: AppStyle.b3Regular.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Row(
                children: [
                  Expanded(
                    child: AppButton.secondary(
                      onPressed: widget.onClose,
                      text: l10nOf(context).cancel,
                      style: AppStyle.b1Semibold,
                      color: AppColors.backgroundDefault,
                      boxShadow: [],
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: BlocBuilder<TablesControlBloc, TablesControlState>(
                      buildWhen: (previous, current) =>
                          previous.isSaving != current.isSaving,
                      builder: (context, state) {
                        return AppButton.primary(
                          onPressed: state.isSaving ? () {} : _save,
                          text: l10nOf(context).save,
                          style: AppStyle.b1Semibold,
                          boxShadow: [],
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

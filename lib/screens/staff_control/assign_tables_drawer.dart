import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../models/staff_member.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../widgets/buttons.dart';

class AssignTablesDrawer extends StatefulWidget {
  const AssignTablesDrawer({super.key});

  @override
  State<AssignTablesDrawer> createState() => _AssignTablesDrawerState();
}

class _AssignTablesDrawerState extends State<AssignTablesDrawer> {
  Set<String>? _selectedIds;
  String? _initializedForWaiterId;

  void _ensureSelection(StaffControlState state, StaffMember waiter) {
    if (_selectedIds != null && _initializedForWaiterId == waiter.id) {
      return;
    }
    _initializedForWaiterId = waiter.id;
    _selectedIds = state.assignedTableIdsForWaiter(waiter.id).toSet();
  }

  Future<void> _save(StaffMember waiter) async {
    final bloc = context.read<StaffControlBloc>();
    if (bloc.state.isSaving) return;

    bloc.add(
      StaffControlSyncTables(
        waiterId: waiter.id,
        tableIds: (_selectedIds ?? {}).toList(),
      ),
    );

    await bloc.stream.firstWhere((state) => !state.isSaving);
    if (!mounted) return;

    if (bloc.state.error == null && context.mounted) {
      context.read<TablesControlBloc>().add(const TablesControlFetchAll());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<StaffControlBloc, StaffControlState>(
      buildWhen: (previous, current) =>
          previous.assignTablesWaiterId != current.assignTablesWaiterId ||
          previous.halls != current.halls ||
          previous.tables != current.tables ||
          previous.isAssignTablesLoading != current.isAssignTablesLoading ||
          previous.isSaving != current.isSaving,
      builder: (context, state) {
        final waiter = state.assignTablesWaiter;
        if (waiter == null) return const SizedBox.shrink();

        if (!state.isAssignTablesLoading) {
          _ensureSelection(state, waiter);
        }

        final selectedIds = _selectedIds ?? {};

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
                              l10nOf(context).assignTables,
                              style: AppStyle.h3Semibold,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              waiter.displayName,
                              style: AppStyle.b2Regular.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => context.read<StaffControlBloc>().add(
                          const StaffControlCloseAssignTables(),
                        ),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: state.isAssignTablesLoading
                      ? const Center(child: CircularProgressIndicator())
                      : state.halls.isEmpty
                      ? Center(
                          child: Text(
                            l10nOf(context).noHallsYet,
                            style: AppStyle.b1Regular.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                          children: [
                            for (final hall in state.halls) ...[
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 8,
                                  bottom: 8,
                                ),
                                child: Text(
                                  hall.name,
                                  style: AppStyle.b1Semibold.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              for (final table
                                  in state.tablesForHall(hall.id))
                                _TableCheckboxRow(
                                  label: table.name,
                                  subtitle:
                                      '${l10nOf(context).maxPeople}: ${table.maxPeople}',
                                  isSelected: selectedIds.contains(table.id),
                                  onChanged: (value) {
                                    setState(() {
                                      final next = {...selectedIds};
                                      if (value) {
                                        next.add(table.id);
                                      } else {
                                        next.remove(table.id);
                                      }
                                      _selectedIds = next;
                                    });
                                  },
                                ),
                              if (state.tablesForHall(hall.id).isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    l10nOf(context).noTablesInHall,
                                    style: AppStyle.b2Regular.copyWith(
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: BistroButton.secondary(
                          onPressed: () =>
                              context.read<StaffControlBloc>().add(
                                const StaffControlCloseAssignTables(),
                              ),
                          text: l10nOf(context).cancel,
                          style: AppStyle.b1Semibold,
                          color: AppColors.backgroundDefault,
                          boxShadow: [],
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: BistroButton.primary(
                          onPressed: state.isSaving || state.isAssignTablesLoading
                              ? () {}
                              : () => _save(waiter),
                          text: l10nOf(context).save,
                          style: AppStyle.b1Semibold,
                          boxShadow: [],
                          padding: const EdgeInsets.symmetric(vertical: 12),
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
    );
  }
}

class _TableCheckboxRow extends StatelessWidget {
  const _TableCheckboxRow({
    required this.label,
    required this.subtitle,
    required this.isSelected,
    required this.onChanged,
  });

  final String label;
  final String subtitle;
  final bool isSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => onChanged(!isSelected),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.borderSubtle,
            ),
          ),
          child: Row(
            children: [
              Checkbox(
                value: isSelected,
                activeColor: AppColors.primary,
                onChanged: (value) => onChanged(value == true),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppStyle.b1Semibold),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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
      ),
    );
  }
}

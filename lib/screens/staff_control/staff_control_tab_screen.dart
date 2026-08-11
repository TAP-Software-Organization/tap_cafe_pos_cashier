import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../providers/auth_provider.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../widgets/buttons.dart';
import 'invite_staff_card.dart';
import 'assign_tables_drawer.dart';
import 'permission_overrides_drawer.dart';
import 'staff_role_filter.dart';
import 'staff_row.dart';

class StaffControlTabScreen extends StatefulWidget {
  const StaffControlTabScreen({super.key});

  @override
  State<StaffControlTabScreen> createState() => _StaffControlTabScreenState();
}

class _StaffControlTabScreenState extends State<StaffControlTabScreen> {
  String? _selectedRoleId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<StaffControlBloc>().add(const StaffControlFetchAll());
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthProvider>().user?.id;

    return BlocConsumer<StaffControlBloc, StaffControlState>(
      listener: (context, state) {
        if (state.error != null) {
          final message = state.error!.toLowerCase().contains('phone already')
              ? l10nOfRead(context).phoneAlreadyRegistered
              : state.error!;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
          );
        }
      },
      builder: (context, state) {
        return Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10nOf(context).staff,
                        style: AppStyle.h2Semibold,
                      ),
                      BistroButton.primary(
                        onPressed: () => context.read<StaffControlBloc>().add(
                          const StaffControlShowInviteForm(),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        boxShadow: [],
                        text: l10nOf(context).addStaff,
                        style: AppStyle.b1Semibold,
                      ),
                    ],
                  ),
                ),
                if (state.roles.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: StaffRoleFilter(
                      roles: state.roles,
                      selectedRoleId: _selectedRoleId,
                      onSelected: (roleId) =>
                          setState(() => _selectedRoleId = roleId),
                    ),
                  ),
                Expanded(child: _buildBody(context, state, currentUserId)),
              ],
            ),
            if (state.assignTablesWaiterId != null)
              Positioned.fill(
                child: Row(
                  children: [
                    const AssignTablesDrawer(),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => context.read<StaffControlBloc>().add(
                          const StaffControlCloseAssignTables(),
                        ),
                        child: Container(
                          color: AppColors.black.withAlpha(50),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (state.overridesStaffId != null)
              Positioned.fill(
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => context.read<StaffControlBloc>().add(
                          const StaffControlCloseOverrides(),
                        ),
                        child: Container(
                          color: AppColors.black.withAlpha(50),
                        ),
                      ),
                    ),
                    const PermissionOverridesDrawer(),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    StaffControlState state,
    String? currentUserId,
  ) {
    if (state.isLoading && state.staff.isEmpty && !state.isShowingInviteForm) {
      return const Center(child: CircularProgressIndicator());
    }

    final visibleStaff = _selectedRoleId == null
        ? state.staff
        : state.staff.where((member) => member.roleId == _selectedRoleId).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      children: [
        if (state.isShowingInviteForm) InviteStaffCard(roles: state.roles),
        if (state.staff.isEmpty && !state.isShowingInviteForm)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Center(
              child: Text(
                l10nOf(context).noStaffYet,
                style: AppStyle.h3Regular.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ),
          )
        else if (visibleStaff.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Center(
              child: Text(
                l10nOf(context).noStaffForRole,
                style: AppStyle.h3Regular.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ),
          )
        else
          for (final member in visibleStaff)
            StaffRowCard(
              key: ValueKey(member.id),
              member: member,
              isCurrentUser: member.id == currentUserId,
            ),
      ],
    );
  }
}

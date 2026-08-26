import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../widgets/section_switcher.dart';
import '../menu_control/halls/halls_tab.dart';
import '../menu_control/shared/menu_control_section.dart';
import '../../l10n/app_l10n.dart';
import '../../providers/auth_provider.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import 'invite_staff_card.dart';
import 'assign_tables_drawer.dart';
import 'permission_overrides_drawer.dart';
import 'staff_role_filter.dart';
import 'staff_row.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';

class StaffControlTabScreen extends StatefulWidget {
  const StaffControlTabScreen({super.key});

  @override
  State<StaffControlTabScreen> createState() => _StaffControlTabScreenState();
}

/// The Staff tab holds two things now: the people, and the floor they work.
/// Halls and tables used to sit under Settings next to categories and combos,
/// which put them with the menu — but a table is where a waiter is assigned,
/// not something the kitchen cooks.
enum _StaffSection { people, floor }

class _StaffControlTabScreenState extends State<StaffControlTabScreen> {
  _StaffSection _section = _StaffSection.people;
  String? _selectedRoleId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<StaffControlBloc>().add(const StaffControlFetchAll());
    });
  }

  static void _ignoreSection(MenuControlSection _) {}

  Widget _sectionSwitcher(BuildContext context) {
    const sections = _StaffSection.values;
    return SectionSwitcher(
      labels: [l10nOf(context).staff, l10nOf(context).hallsAndTables],
      selectedIndex: sections.indexOf(_section),
      onSelected: (index) {
        final section = sections[index];
        if (section == _section) return;
        setState(() => _section = section);
        if (section == _StaffSection.floor) {
          context.read<TablesControlBloc>().add(const TablesControlFetchAll());
        }
      },
    );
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
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(message)));
        }
      },
      builder: (context, state) {
        if (_section == _StaffSection.floor) {
          return Column(
            children: [
              // Same padded, left-pinned Row the people list uses — on its own
              // the switcher stretches and the chips drift to the middle.
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.s6,
                  AppSpace.s4,
                  AppSpace.s6,
                  AppSpace.s4,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [_sectionSwitcher(context)],
                ),
              ),
              const Expanded(
                child: HallsTab(
                  // Its own section bar belongs to Settings, where this used
                  // to live; here the switcher above does that job.
                  onSectionSelected: _ignoreSection,
                  visibleSections: [],
                ),
              ),
            ],
          );
        }

        return Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.s6,
                    AppSpace.s4,
                    AppSpace.s6,
                    AppSpace.s4,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _sectionSwitcher(context),
                      DsButton.primary(
                        label: l10nOf(context).addStaff,
                        icon: Icons.person_add_alt,
                        onPressed: () => context.read<StaffControlBloc>().add(
                          const StaffControlShowInviteForm(),
                        ),
                      ),
                    ],
                  ),
                ),
                if (state.roles.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.s6,
                      0,
                      AppSpace.s6,
                      AppSpace.s4,
                    ),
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
                        child: Container(color: AppColors.black.withAlpha(50)),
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
                        child: Container(color: AppColors.black.withAlpha(50)),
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
        : state.staff
              .where((member) => member.roleId == _selectedRoleId)
              .toList();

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

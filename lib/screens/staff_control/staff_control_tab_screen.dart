import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../widgets/section_switcher.dart';
import '../menu_control/halls/halls_tab.dart';
import '../menu_control/shared/menu_control_section.dart';
import '../../l10n/app_l10n.dart';
import '../../models/app_permissions.dart';
import '../../models/staff_member.dart';
import '../../providers/auth_provider.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import 'add_courier_card.dart';
import 'courier_row.dart';
import 'invite_staff_card.dart';
import 'on_shift_strip.dart';
import 'assign_tables_drawer.dart';
import 'permission_overrides_drawer.dart';
import 'staff_role_filter.dart';
import 'staff_edit_drawer.dart';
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
      // Couriers share this list, and they come from their own endpoint.
      if (context.read<AuthProvider>().user?.canAssignDeliveries ?? false) {
        context.read<CouriersBloc>().add(const CouriersFetchAll());
      }
    });
  }

  static void _ignoreSection(MenuControlSection _) {}

  /// Нужен ли чип «Курьеры». Курьеры — не роль IAM, и грузят их только при
  /// праве `canAssignDeliveries`; без права или без самих курьеров чип висел в
  /// полосе и нажимался в пустоту — у Алтына курьеров ноль.
  bool _showCourierChip(CouriersState couriers, bool canKeepRoster) {
    return canKeepRoster && couriers.couriers.isNotEmpty;
  }

  /// Фильтр, который сейчас действительно есть в полосе.
  ///
  /// Чип выбранной роли может исчезнуть под руками — последнего человека с
  /// этой ролью деактивировали, единственного курьера удалили. Тогда список
  /// остался бы пустым, а выбранного чипа на экране не было бы вовсе, так что
  /// считаем, что выбраны «Все».
  String? _activeFilter(
    StaffControlState state,
    CouriersState couriers,
    bool canKeepRoster,
  ) {
    final selected = _selectedRoleId;
    if (selected == null) return null;
    if (selected == kCourierFilterId) {
      return _showCourierChip(couriers, canKeepRoster) ? selected : null;
    }
    final roles = staffFilterRoles(state.roles, state.staff);
    return roles.any((role) => role.id == selected) ? selected : null;
  }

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
    final user = context.watch<AuthProvider>().user;
    final currentUserId = user?.id;
    // Право на доставку — оно же право держать курьеров: без него курьеров не
    // грузят (см. initState), а значит их нет и в этом списке.
    final canKeepRoster = user?.canAssignDeliveries ?? false;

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
            // Курьеры живут в этом же списке, но приходят из своего блока, и
            // от них зависит не только список, но и полоса фильтров с кнопкой
            // «Добавить» — поэтому читаем их на весь экран, а не в одном месте.
            BlocBuilder<CouriersBloc, CouriersState>(
              builder: (context, couriers) {
                final selectedRoleId = _activeFilter(
                  state,
                  couriers,
                  canKeepRoster,
                );
                final filterRoles = staffFilterRoles(state.roles, state.staff);
                final courierChip = _showCourierChip(couriers, canKeepRoster);

                return Column(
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
                          // Couriers and staff are taken on by different
                          // rules — a password against the cloud, a PIN at the
                          // till — so the button follows whichever list is on
                          // screen.
                          if (selectedRoleId == kCourierFilterId)
                            DsButton.primary(
                              label: l10nOf(context).addCourier,
                              icon: Icons.person_add_alt,
                              onPressed: () => context.read<CouriersBloc>().add(
                                const CouriersShowAddForm(),
                              ),
                            )
                          else
                            DsButton.primary(
                              label: l10nOf(context).addStaff,
                              icon: Icons.person_add_alt,
                              onPressed: () => context
                                  .read<StaffControlBloc>()
                                  .add(const StaffControlShowInviteForm()),
                            ),
                        ],
                      ),
                    ),
                    // Who the box sees at work right now (card #171).
                    const OnShiftStrip(),
                    if (shouldShowStaffFilter(
                      roles: filterRoles,
                      showCouriers: courierChip,
                    ))
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.s6,
                          0,
                          AppSpace.s6,
                          AppSpace.s4,
                        ),
                        child: StaffRoleFilter(
                          roles: filterRoles,
                          showCouriers: courierChip,
                          selectedRoleId: selectedRoleId,
                          onSelected: (roleId) =>
                              setState(() => _selectedRoleId = roleId),
                        ),
                      ),
                    Expanded(
                      child: _buildBody(
                        context,
                        state: state,
                        couriers: couriers,
                        selectedRoleId: selectedRoleId,
                        canKeepRoster: canKeepRoster,
                        currentUserId: currentUserId,
                      ),
                    ),
                  ],
                );
              },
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
            if (state.editStaff != null)
              Positioned.fill(
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => context.read<StaffControlBloc>().add(
                          const StaffControlCloseEdit(),
                        ),
                        child: Container(color: AppColors.black.withAlpha(50)),
                      ),
                    ),
                    StaffEditDrawer(
                      // Keyed by the person, so opening a second card after
                      // the first replaces the fields instead of keeping the
                      // previous one's name sitting in them.
                      key: ValueKey(state.editStaff!.id),
                      member: state.editStaff!,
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
    BuildContext context, {
    required StaffControlState state,
    required CouriersState couriers,
    required String? selectedRoleId,
    required bool canKeepRoster,
    required String? currentUserId,
  }) {
    if (state.isLoading && state.staff.isEmpty && !state.isShowingInviteForm) {
      return const Center(child: CircularProgressIndicator());
    }

    final onlyCouriers = selectedRoleId == kCourierFilterId;
    // Человек с двумя назначениями в филиале — всё равно один человек, и в
    // фильтр по роли он попадает по любой из своих ролей.
    final visibleStaff = selectedRoleId == null
        ? state.staff
        : onlyCouriers
        ? const <StaffMember>[]
        : state.staff
              .where((member) => member.hasRoleId(selectedRoleId))
              .toList();

    // Couriers live in this list too. They are not an IAM role — a courier is
    // an account with a courier record — so they come from their own bloc and
    // are appended rather than filtered out of the staff rows.
    final showCouriers = selectedRoleId == null || onlyCouriers;
    final courierRows = showCouriers ? couriers.couriers : const [];
    final nothingAtAll =
        state.staff.isEmpty &&
        courierRows.isEmpty &&
        !state.isShowingInviteForm &&
        !couriers.isShowingAddForm;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      children: [
        if (state.isShowingInviteForm) InviteStaffCard(roles: state.roles),
        if (couriers.isShowingAddForm) const AddCourierCard(),
        if (nothingAtAll)
          _emptyNote(context, l10nOf(context).noStaffYet)
        else if (visibleStaff.isEmpty && courierRows.isEmpty)
          _emptyNote(
            context,
            onlyCouriers
                ? l10nOf(context).noCouriersYet
                : l10nOf(context).noStaffForRole,
          )
        else ...[
          for (final member in visibleStaff)
            StaffRowCard(
              key: ValueKey(member.id),
              member: member,
              isCurrentUser: member.id == currentUserId,
            ),
          for (final courier in courierRows)
            CourierRow(
              key: ValueKey('courier-${courier.id}'),
              courier: courier,
              canManage: canKeepRoster,
            ),
        ],
      ],
    );
  }

  Widget _emptyNote(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Center(
        child: Text(
          text,
          style: AppStyle.h3Regular.copyWith(color: AppColors.textTertiary),
        ),
      ),
    );
  }
}

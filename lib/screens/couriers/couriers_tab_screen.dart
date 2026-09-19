import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../models/app_permissions.dart';
import '../../models/courier_delivery.dart';
import '../../providers/auth_provider.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/section_switcher.dart';
import 'add_courier_card.dart';
import 'assign_courier_drawer.dart';
import 'courier_row.dart';
import 'delivery_run_row.dart';

/// Two halves of the same job: the people who carry orders, and the runs
/// themselves.
enum _CouriersSection { people, runs }

class CouriersTabScreen extends StatefulWidget {
  const CouriersTabScreen({super.key});

  @override
  State<CouriersTabScreen> createState() => _CouriersTabScreenState();
}

class _CouriersTabScreenState extends State<CouriersTabScreen> {
  _CouriersSection _section = _CouriersSection.runs;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CouriersBloc>().add(const CouriersFetchAll());
    });
  }

  Future<void> _reload() async {
    final bloc = context.read<CouriersBloc>();
    bloc.add(const CouriersFetchAll());
    await bloc.stream.firstWhere((state) => !state.isLoading);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final canManage = user?.canManageStaff ?? false;
    final canUpdateStatus = user?.canUpdateDeliveryStatus ?? false;

    return BlocConsumer<CouriersBloc, CouriersState>(
      listener: (context, state) {
        if (state.error == null) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.error!)));
        context.read<CouriersBloc>().add(const CouriersClearError());
      },
      builder: (context, state) {
        // Only the very first read blanks the screen. A refresh after handing
        // an order over keeps the lists on screen while it reloads.
        if (state.isLoading && state.couriers.isEmpty && state.deliveries.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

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
                  SectionSwitcher(
                    labels: [
                      l10nOf(context).couriersTabRuns,
                      l10nOf(context).couriersTabPeople,
                    ],
                    selectedIndex: _section == _CouriersSection.runs ? 0 : 1,
                    onSelected: (index) => setState(() {
                      _section = index == 0
                          ? _CouriersSection.runs
                          : _CouriersSection.people;
                    }),
                  ),
                  if (_section == _CouriersSection.people && canManage)
                    DsButton.primary(
                      label: l10nOf(context).addCourier,
                      icon: Icons.person_add_alt,
                      onPressed: () => context.read<CouriersBloc>().add(
                        const CouriersShowAddForm(),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _reload,
                color: AppColors.backgroundBrand,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.s6,
                    0,
                    AppSpace.s6,
                    AppSpace.s6,
                  ),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: _section == _CouriersSection.people
                      ? _peopleSection(context, state, canManage)
                      : _runsSection(context, state, canUpdateStatus),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _peopleSection(
    BuildContext context,
    CouriersState state,
    bool canManage,
  ) {
    return [
      if (state.isShowingAddForm) const AddCourierCard(),
      if (state.couriers.isEmpty && !state.isShowingAddForm)
        _empty(context, l10nOf(context).noCouriersYet)
      else
        for (final courier in state.couriers)
          CourierRow(courier: courier, canManage: canManage),
    ];
  }

  List<Widget> _runsSection(
    BuildContext context,
    CouriersState state,
    bool canUpdateStatus,
  ) {
    final l10n = l10nOf(context);
    final inFlight = state.runsInFlight;
    final finished = state.runsFinished;

    return [
      _heading(context, l10n.waitingForCourier),
      if (state.waiting.isEmpty)
        _empty(context, l10n.nothingWaiting)
      else
        for (final order in state.waiting)
          _waitingRow(context, order, state),

      const SizedBox(height: AppSpace.s5),
      _heading(context, l10n.runsInFlight),
      if (inFlight.isEmpty)
        _empty(context, l10n.noRuns)
      else
        for (final run in inFlight)
          DeliveryRunRow(run: run, canUpdateStatus: canUpdateStatus),

      if (finished.isNotEmpty) ...[
        const SizedBox(height: AppSpace.s5),
        _heading(context, l10n.runsFinished),
        for (final run in finished)
          DeliveryRunRow(run: run, canUpdateStatus: false),
      ],
    ];
  }

  Widget _waitingRow(
    BuildContext context,
    DeliveryOrderBrief order,
    CouriersState state,
  ) {
    final l10n = l10nOf(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: DsRow(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.orderNumberShort(order.orderNumber),
                  style: AppStyle.b2Semibold,
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (order.address.isNotEmpty) order.address,
                    if (order.customerPhone.isNotEmpty) order.customerPhone,
                  ].join(' · '),
                  style: AppStyle.b3Medium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          DsButton.primary(
            label: l10n.assignCourier,
            size: DsButtonSize.sm,
            onPressed: () => _assign(context, order, state),
          ),
        ],
      ),
    );
  }

  Future<void> _assign(
    BuildContext context,
    DeliveryOrderBrief order,
    CouriersState state,
  ) async {
    final bloc = context.read<CouriersBloc>();
    final courierId = await showAssignCourierDrawer(
      context: context,
      couriers: state.assignable,
    );
    if (courierId == null) return;
    bloc.add(CouriersAssign(orderId: order.id, courierId: courierId));
  }

  Widget _heading(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s3),
      child: Text(text, style: AppStyle.h4Semibold),
    );
  }

  Widget _empty(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s5),
      child: Text(
        text,
        style: AppStyle.b2Medium.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../../blocs/blocs.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import 'categories/categories_tab.dart';
import 'combos/combos_tab.dart';
import 'delivery_tab.dart';
import 'extras/extras_tab.dart';
import 'opening_hours_tab.dart';
import 'ordering_tab.dart';
import 'service_charge_tab.dart';
import 'shared/menu_control_section.dart';

class MenuControlTabScreen extends StatefulWidget {
  const MenuControlTabScreen({super.key});

  @override
  State<MenuControlTabScreen> createState() => _MenuControlTabScreenState();
}

class _MenuControlTabScreenState extends State<MenuControlTabScreen> {
  MenuControlSection? _section;

  List<MenuControlSection> _visibleSections(AuthUser? user) {
    final canManage = user?.canManageMenu ?? false;
    final canSetActive = user?.canSetActive ?? false;
    return [
      if (canManage || canSetActive) MenuControlSection.categories,
      if (canManage) MenuControlSection.extras,
      if (canManage || canSetActive) MenuControlSection.combos,
      if (user?.canManageSettings ?? false) MenuControlSection.serviceCharge,
      if (user?.canManageSettings ?? false) MenuControlSection.delivery,
      if (user?.canManageSettings ?? false) MenuControlSection.openingHours,
      if (user?.canManageSettings ?? false) MenuControlSection.ordering,
    ];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<AuthProvider>().user;
      if ((user?.canManageMenu ?? false) || (user?.canSetActive ?? false)) {
        context.read<MenuControlBloc>().add(const MenuControlFetchCategories());
        context.read<MenuControlBloc>().add(const MenuControlFetchCombos());
      }
      if (user?.canManageMenu ?? false) {
        context.read<MenuControlBloc>().add(const MenuControlFetchExtras());
      }
      if (user?.canManageTables ?? false) {
        context.read<TablesControlBloc>().add(const TablesControlFetchAll());
      }
    });
  }

  void _onSectionSelected(MenuControlSection section) {
    setState(() => _section = section);
    if (section == MenuControlSection.halls) {
      context.read<TablesControlBloc>().add(const TablesControlFetchAll());
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final visible = _visibleSections(user);
    if (visible.isEmpty) {
      return const Center(child: Text('No settings available'));
    }

    final selected = (_section != null && visible.contains(_section))
        ? _section!
        : visible.first;

    if (_section != selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _section = selected);
      });
    }

    switch (selected) {
      case MenuControlSection.categories:
        return CategoriesTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case MenuControlSection.extras:
        return ExtrasTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case MenuControlSection.combos:
        return MenuControlCombosTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case MenuControlSection.halls:
        // Halls and tables moved under Staff — they are about who works where,
        // not about what the kitchen sells. Unreachable from here now.
        return const SizedBox.shrink();
      case MenuControlSection.serviceCharge:
        return ServiceChargeTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case MenuControlSection.delivery:
        return DeliveryTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case MenuControlSection.openingHours:
        return OpeningHoursTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case MenuControlSection.ordering:
        return OrderingTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
    }
  }
}

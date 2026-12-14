import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import 'delivery_tab.dart';
import 'menu_password_tab.dart';
import 'opening_hours_tab.dart';
import 'ordering_tab.dart';
import 'table_tariffs_tab.dart';
import 'printers_tab.dart';
import 'server_address_tab.dart';
import 'service_charge_tab.dart';
import 'shared/system_settings_section.dart';

/// The System settings tab: the hardware around the till, and the settings
/// the cafe keeps about itself.
///
/// The four branch settings came over from Manage, which had grown into two
/// unrelated halves — what the kitchen sells, and how the cafe runs. They are
/// the second half, and they sit next to the printers for the same reason the
/// printers do: somebody setting a till up works through this tab once and
/// does not come back.
class SystemSettingsTabScreen extends StatefulWidget {
  const SystemSettingsTabScreen({super.key});

  @override
  State<SystemSettingsTabScreen> createState() =>
      _SystemSettingsTabScreenState();
}

class _SystemSettingsTabScreenState extends State<SystemSettingsTabScreen> {
  SystemSettingsSection? _section;

  /// Printers are two permissions in one panel and the panel sorts that out
  /// itself; the four cafe settings are one, and without it there is nothing
  /// on them to see, let alone change.
  List<SystemSettingsSection> _visibleSections(AuthUser? user) {
    final canManageSettings = user?.canManageSettings ?? false;
    return [
      if ((user?.canViewMenu ?? false) || canManageSettings)
        SystemSettingsSection.printers,
      if (canManageSettings) SystemSettingsSection.serviceCharge,
      if (canManageSettings) SystemSettingsSection.delivery,
      if (canManageSettings) SystemSettingsSection.openingHours,
      if (canManageSettings) SystemSettingsSection.ordering,
      // Цена часа — такая же настройка кафе, как процент за обслуживание:
      // её заводят до того, как стол впервые продадут часами, и потом не
      // трогают неделями.
      if (canManageSettings) SystemSettingsSection.tableTariffs,
      // Both of these were on the printers page for everyone who could open
      // it, with the right deciding only whether they could be changed.
      SystemSettingsSection.menuPassword,
      SystemSettingsSection.serverAddress,
    ];
  }

  void _onSectionSelected(SystemSettingsSection section) {
    setState(() => _section = section);
  }

  /// The session belongs to the box that issued it, so a till pointed at a
  /// different one has to sign in again.
  Future<void> _afterServerMoved() async {
    await context.read<AuthProvider>().logout();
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

    switch (selected) {
      case SystemSettingsSection.printers:
        return PrintersControlTabScreen(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.serviceCharge:
        return ServiceChargeTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.delivery:
        return DeliveryTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.openingHours:
        return OpeningHoursTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.ordering:
        return OrderingTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.tableTariffs:
        return TableTariffsTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.menuPassword:
        return MenuPasswordTab(
          canManage: user?.canManageSettings ?? false,
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.serverAddress:
        return ServerAddressTab(
          canManage: user?.canManageSettings ?? false,
          onChanged: _afterServerMoved,
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
    }
  }
}

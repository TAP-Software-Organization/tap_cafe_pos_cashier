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
import '../../utils/glass_layout.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_section_scaffold.dart';
import 'shared/system_settings_section.dart';
import 'shared/system_settings_section_switcher.dart';

/// The System settings tab: the hardware around the till, and the settings
/// the cafe keeps about itself.
///
/// The four branch settings came over from Manage, which had grown into two
/// unrelated halves — what the kitchen sells, and how the cafe runs. They are
/// the second half, and they sit next to the printers for the same reason the
/// printers do: somebody setting a till up works through this tab once and
/// does not come back.
class SystemSettingsTabScreen extends StatefulWidget {
  const SystemSettingsTabScreen({
    super.key,
    this.sellsTableTime = false,
    this.tabBuilder,
  });

  /// Для тестов раскладки: вкладка с подставными сервисами вместо
  /// настоящей. Null (так везде в кассе) — вкладки как были.
  final Widget? Function(
    SystemSettingsSection section,
    ValueChanged<SystemSettingsSection> onSectionSelected,
    List<SystemSettingsSection> visibleSections,
  )?
  tabBuilder;

  /// Продаёт ли филиал время столов — решение платформы. Выключено значит,
  /// что цены часа в этом кафе не существует: вкладку не показываем, а бокс
  /// откажет 403 всякому, кто попробует завести правило в обход.
  final bool sellsTableTime;

  @override
  State<SystemSettingsTabScreen> createState() =>
      _SystemSettingsTabScreenState();
}

class _SystemSettingsTabScreenState extends State<SystemSettingsTabScreen> {
  SystemSettingsSection? _section;

  List<SystemSettingsSection> _visibleSections(AuthUser? user) =>
      visibleSystemSettingsSections(
        canViewMenu: user?.canViewMenu ?? false,
        canManageSettings: user?.canManageSettings ?? false,
        sellsTableTime: widget.sellsTableTime,
      );

  void _onSectionSelected(SystemSettingsSection section) {
    setState(() => _section = section);
  }

  /// The session belongs to the box that issued it, so a till pointed at a
  /// different one has to sign in again.
  Future<void> _afterServerMoved() async {
    await context.read<AuthProvider>().logout();
  }

  /// Ширина списка разделов слева: 252 px по макету `GlassSettings`, на
  /// экране уже 1200 — 196, чтобы карточке раздела осталось 600 px (справа
  /// от неё — колонка плиток 96 px).
  ///
  /// Считается от [GlassLayout.narrow] здесь, в одном месте: своего поля под
  /// неё в `GlassLayout` нет (это файл основы, его группа разделов не
  /// правит). Появится — заменить этой строкой.
  static double _masterWidth(GlassLayout g) => g.narrow ? 196 : 252;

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

    Widget tab;
    switch (selected) {
      case SystemSettingsSection.printers:
        tab = PrintersControlTabScreen(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.serviceCharge:
        tab = ServiceChargeTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.delivery:
        tab = DeliveryTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.openingHours:
        tab = OpeningHoursTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.ordering:
        tab = OrderingTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.tableTariffs:
        tab = TableTariffsTab(
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.menuPassword:
        tab = MenuPasswordTab(
          canManage: user?.canManageSettings ?? false,
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
      case SystemSettingsSection.serverAddress:
        tab = ServerAddressTab(
          canManage: user?.canManageSettings ?? false,
          onChanged: _afterServerMoved,
          onSectionSelected: _onSectionSelected,
          visibleSections: visible,
        );
    }

    tab = widget.tabBuilder?.call(selected, _onSectionSelected, visible) ?? tab;

    // Раскладка макета GlassSettings: разделы — списком слева, выбранный —
    // чёрный; содержимое раздела — в карточке справа, за ней — колонка
    // плиток. Свой переключатель вкладка внутри не рисует
    // (`SystemSettingsMasterScope`).
    final g = GlassLayout.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(g.screenPad, 0, g.screenPad, g.screenPad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: _masterWidth(g),
            child: GlassCard(
              padding: const EdgeInsets.all(AppSpace.g4),
              child: ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: visible.length,
                separatorBuilder: (_, _) => const SizedBox(height: 3),
                itemBuilder: (context, i) => GlassMasterRow(
                  label: systemSettingsSectionLabel(context, visible[i]),
                  selected: visible[i] == selected,
                  onTap: () => _onSectionSelected(visible[i]),
                ),
              ),
            ),
          ),
          SizedBox(width: g.screenPad),
          // Карточку раздела и плитки справа рисует сама вкладка
          // (`SettingsTabFrame`): плитки у каждого раздела свои.
          Expanded(child: SystemSettingsMasterScope(child: tab)),
        ],
      ),
    );
  }
}

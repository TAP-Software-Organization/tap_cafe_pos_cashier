import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/dashboard_tab.dart';
import '../providers/providers.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'zakazet_brand.dart';

/// Icon and copy for one console section.
///
/// The design gives every tab a subtitle as well as a label; the subtitle is
/// what the page header shows, so it lives here next to the icon rather than
/// being looked up separately.
class ConsoleTabInfo {
  const ConsoleTabInfo(this.icon);

  final IconData icon;

  static const Map<DashboardTab, ConsoleTabInfo> _byTab = {
    DashboardTab.summary: ConsoleTabInfo(Icons.insights_outlined),
    DashboardTab.reports: ConsoleTabInfo(Icons.bar_chart_outlined),
    DashboardTab.menu: ConsoleTabInfo(Icons.restaurant_outlined),
    DashboardTab.orders: ConsoleTabInfo(Icons.receipt_long_outlined),
    DashboardTab.guests: ConsoleTabInfo(Icons.person_pin_outlined),
    DashboardTab.tableTime: ConsoleTabInfo(Icons.timer_outlined),
    DashboardTab.settings: ConsoleTabInfo(Icons.storefront_outlined),
    DashboardTab.printers: ConsoleTabInfo(Icons.settings_outlined),
    DashboardTab.stock: ConsoleTabInfo(Icons.inventory_2_outlined),
    DashboardTab.staff: ConsoleTabInfo(Icons.groups_outlined),
    DashboardTab.promotions: ConsoleTabInfo(Icons.sell_outlined),
    DashboardTab.debts: ConsoleTabInfo(Icons.assignment_ind_outlined),
    DashboardTab.review: ConsoleTabInfo(Icons.fact_check_outlined),
    DashboardTab.accounting: ConsoleTabInfo(
      Icons.account_balance_wallet_outlined,
    ),
  };

  static IconData iconFor(DashboardTab tab) =>
      _byTab[tab]?.icon ?? Icons.circle_outlined;

  static String labelFor(BuildContext context, DashboardTab tab) {
    final l10n = l10nOf(context);
    switch (tab) {
      case DashboardTab.summary:
        return l10n.summary;
      case DashboardTab.reports:
        return l10n.rpTab;
      case DashboardTab.menu:
        return l10n.menu;
      case DashboardTab.orders:
        return l10n.orders;
      case DashboardTab.guests:
        return l10n.guestsTab;
      case DashboardTab.tableTime:
        return l10n.ttTab;
      case DashboardTab.settings:
        // The menu, the halls and the cafe's own money — not the hardware,
        // which is what "settings" had come to mean next door.
        return l10n.manageTab;
      case DashboardTab.printers:
        return l10n.systemSettings;
      case DashboardTab.stock:
        return l10n.stockTab;
      case DashboardTab.staff:
        return l10n.staff;
      case DashboardTab.promotions:
        return l10n.promotions;
      case DashboardTab.debts:
        return l10n.debtsTab;
      case DashboardTab.review:
        return l10n.rvTab;
      case DashboardTab.accounting:
        return l10n.accTab;
    }
  }

  static String subtitleFor(BuildContext context, DashboardTab tab) {
    final l10n = l10nOf(context);
    switch (tab) {
      case DashboardTab.summary:
        return l10n.navSubSummary;
      case DashboardTab.reports:
        return l10n.navSubReports;
      case DashboardTab.menu:
        return l10n.navSubMenu;
      case DashboardTab.orders:
        return l10n.navSubOrders;
      case DashboardTab.guests:
        return l10n.navSubGuests;
      case DashboardTab.tableTime:
        return l10n.navSubTableTime;
      case DashboardTab.settings:
        return l10n.navSubSettings;
      case DashboardTab.printers:
        return l10n.navSubSystem;
      case DashboardTab.stock:
        return l10n.navSubStock;
      case DashboardTab.staff:
        return l10n.navSubStaff;
      case DashboardTab.promotions:
        return l10n.navSubPromotions;
      case DashboardTab.debts:
        return l10n.navSubDebts;
      case DashboardTab.review:
        return l10n.navSubReview;
      case DashboardTab.accounting:
        return l10n.navSubAccounting;
    }
  }
}

/// The console's left navigation rail: brand, section list, signed-in user.
///
/// Replaces the pill of top tabs. On a 1280×800 tablet the vertical list fits
/// six sections without scrolling or truncating translated labels, which the
/// horizontal strip could not.
class ConsoleSidebar extends StatelessWidget {
  const ConsoleSidebar({
    super.key,
    required this.selectedTab,
    required this.visibleTabs,
    required this.onTabSelected,
    required this.expanded,
    required this.onToggleExpanded,
    this.ordersBadge = 0,
    this.onLogout,
  });

  final DashboardTab selectedTab;
  final List<DashboardTab> visibleTabs;
  final ValueChanged<DashboardTab> onTabSelected;

  /// Collapsed, the rail keeps the icons and drops every label, giving the
  /// content another ~200px — which the orders grid uses for another column.
  final bool expanded;
  final VoidCallback onToggleExpanded;

  final int ordersBadge;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final user = context.watch<AuthProvider>().user;

    // The content is laid out at its target width (244 expanded, 56 collapsed)
    // and the container clips it, so the rows never see the in-between widths
    // the animation passes through. Without this a nav item's icon and its
    // unread badge did not fit the narrowing rail for a frame or two, and the
    // overflow stripes flashed on every expand.
    final hPad = expanded ? AppSpace.s3 : AppSpace.s2;
    final contentWidth =
        (expanded ? AppLayout.sidebarWidth : AppLayout.sidebarRailWidth) -
        hPad * 2;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      width: expanded ? AppLayout.sidebarWidth : AppLayout.sidebarRailWidth,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(
        color: AppColors.backgroundTertiary,
        border: Border(right: BorderSide(color: AppColors.borderDefault)),
      ),
      padding: EdgeInsets.symmetric(
        // Collapsed, the 36px brand tile plus two 12px pads plus the right
        // border came to one pixel more than the rail.
        horizontal: hPad,
        vertical: AppSpace.s4,
      ),
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: contentWidth,
        maxWidth: contentWidth,
        child: SizedBox(
          width: contentWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SidebarBrand(expanded: expanded),
              const SizedBox(height: AppSpace.s5),
              if (expanded)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpace.s3, bottom: 6),
                  child: Text(
                    l10n.navSectionConsole.toUpperCase(),
                    style: AppStyle.sub2xs.copyWith(color: AppColors.textFaint),
                  ),
                ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final tab in visibleTabs)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: _NavItem(
                          icon: ConsoleTabInfo.iconFor(tab),
                          label: ConsoleTabInfo.labelFor(context, tab),
                          expanded: expanded,
                          selected: tab == selectedTab,
                          badge: tab == DashboardTab.orders && ordersBadge > 0
                              ? ordersBadge
                              : null,
                          onTap: () => onTabSelected(tab),
                        ),
                      ),
                  ],
                ),
              ),
              _NavItem(
                icon: expanded ? Icons.chevron_left : Icons.chevron_right,
                label: l10n.collapseMenu,
                expanded: expanded,
                selected: false,
                onTap: onToggleExpanded,
              ),
              const Divider(
                height: AppSpace.s5,
                color: AppColors.borderDefault,
              ),
              _SidebarUser(
                name: user?.username ?? '—',
                phone: user?.phone ?? '',
                expanded: expanded,
                onLogout: onLogout,
                logoutLabel: l10n.logout,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarBrand extends StatelessWidget {
  const _SidebarBrand({required this.expanded});

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    // The design puts the branch under the brand name; the session carries the
    // signed-in role, not a branch label, so that is what goes here.
    final role = context.watch<AuthProvider>().user?.roleName;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: expanded ? 6 : 0),
      child: Row(
        children: [
          const ZakazetAppIcon(size: 36, radius: AppRadius.r10),
          if (expanded) ...[
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Zakazet',
                    style: AppStyle.labelSm.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (role != null && role.isNotEmpty)
                    Text(
                      role,
                      style: AppStyle.b4Regular.copyWith(
                        color: AppColors.textTertiary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.expanded,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final bool expanded;
  final bool selected;
  final VoidCallback onTap;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.primary900 : AppColors.textSecondary;
    final item = Material(
      color: selected ? AppColors.backgroundBrandSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.r10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
          child: Row(
            mainAxisAlignment: expanded
                ? MainAxisAlignment.start
                : MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? AppColors.primary800 : AppColors.textFaint,
              ),
              if (expanded) ...[
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: Text(
                    label,
                    style: AppStyle.labelSm.copyWith(color: fg),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              // Collapsed, the count would not fit beside the icon; the badge
              // rides the icon's corner instead so an unread order still
              // shows.
              if (badge != null && expanded)
                Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.backgroundBrand
                        : AppColors.backgroundSecondary,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    badge! > 99 ? '99+' : '$badge',
                    style: AppStyle.b4Semibold.copyWith(
                      color: selected
                          ? AppColors.textOnBrand
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    // Collapsed, the label is the only thing telling the sections apart and
    // it is gone — so it moves into a tooltip.
    return expanded ? item : Tooltip(message: label, child: item);
  }
}

class _SidebarUser extends StatelessWidget {
  const _SidebarUser({
    required this.name,
    required this.phone,
    required this.expanded,
    required this.logoutLabel,
    this.onLogout,
  });

  final bool expanded;

  final String name;
  final String phone;
  final String logoutLabel;
  final VoidCallback? onLogout;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '—';
    return parts.take(2).map((p) => p.characters.first.toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: expanded
                ? MainAxisAlignment.start
                : MainAxisAlignment.center,
            children: [
              Tooltip(
                message: name,
                child: DsAvatar(initials: _initials, size: 36),
              ),
              if (expanded) ...[
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        style: AppStyle.labelSm.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (phone.isNotEmpty)
                        Text(
                          phone,
                          style: AppStyle.b4Regular.copyWith(
                            color: AppColors.textTertiary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s3),
        _NavItem(
          icon: Icons.logout,
          label: logoutLabel,
          expanded: expanded,
          selected: false,
          onTap: onLogout ?? () {},
        ),
      ],
    );
  }
}

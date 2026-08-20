import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/models/dashboard_tab.dart';
import 'package:baytown_admin/providers/language_provider.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import 'logout_button.dart';
import 'shift_status_chip.dart';

class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.selectedTab,
    required this.visibleTabs,
    required this.onTabSelected,
    this.onLanguageChanged,
    this.ordersBadge = 0,
  });

  final DashboardTab selectedTab;
  final List<DashboardTab> visibleTabs;
  final ValueChanged<DashboardTab> onTabSelected;
  final VoidCallback? onLanguageChanged;
  final int ordersBadge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(40),
            ),
            // Placeholder until there is real branding.
            child: Text(
              'Лого',
              style: AppStyle.b1Semibold.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          if (visibleTabs.isNotEmpty) ...[
            const SizedBox(width: 20),
            Flexible(flex: 5, child: _buildTabNavigation(context)),
          ],
          const Spacer(),
          const ShiftStatusChip(),
          const SizedBox(width: 12),
          const LogoutButton(),
          const SizedBox(width: 12),
          Consumer<LanguageProvider>(
            builder: (context, langProvider, _) {
              return GestureDetector(
                onTap: () {
                  langProvider.cycleLanguage();
                  onLanguageChanged?.call();
                },
                child: Container(
                  width: 81,
                  padding: const EdgeInsets.fromLTRB(16, 12, 0, 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/Globe.svg',
                        width: 24,
                        height: 24,
                        colorFilter: const ColorFilter.mode(
                          AppColors.grayscale500,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        langProvider.displayLabel,
                        style: AppStyle.b2Semibold,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTabNavigation(BuildContext context) {
    final tabPadding = visibleTabs.length >= 6
        ? const EdgeInsets.symmetric(vertical: 6, horizontal: 12)
        : visibleTabs.length >= 5
        ? const EdgeInsets.symmetric(vertical: 6, horizontal: 20)
        : const EdgeInsets.symmetric(vertical: 6, horizontal: 36);

    return Container(
      height: 44,
      padding: const EdgeInsets.fromLTRB(4, 5, 4, 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
      ),
      // Scrolls horizontally instead of overflowing when the tabs (and the
      // fixed right-hand controls) don't fit the window width.
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final tab in visibleTabs)
              _buildTabButton(
                context,
                tab,
                _labelFor(context, tab),
                tabPadding,
              ),
          ],
        ),
      ),
    );
  }

  String _labelFor(BuildContext context, DashboardTab tab) {
    final l10n = l10nOf(context);
    switch (tab) {
      case DashboardTab.menu:
        return l10n.menu;
      case DashboardTab.orders:
        return l10n.orders;
      case DashboardTab.settings:
        return l10n.settings;
      case DashboardTab.printers:
        return l10n.printers;
      case DashboardTab.staff:
        return l10n.staff;
      case DashboardTab.promotions:
        return l10n.promotions;
    }
  }

  Widget _buildTabButton(
    BuildContext context,
    DashboardTab tab,
    String label,
    EdgeInsets padding,
  ) {
    final isSelected = selectedTab == tab;
    final showBadge =
        tab == DashboardTab.orders && ordersBadge > 0 && !isSelected;
    return GestureDetector(
      onTap: () => onTabSelected(tab),
      child: AnimatedContainer(
        height: 34,
        duration: const Duration(milliseconds: 100),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(40),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryShadow,
                    blurRadius: 0,
                    offset: Offset(0, 3),
                  ),
                ]
              : null,
        ),
        padding: padding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: AppStyle.b2Semibold),
            if (showBadge) ...[
              const SizedBox(width: 8),
              Container(
                constraints: const BoxConstraints(minWidth: 18),
                height: 18,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.textError,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  ordersBadge > 9 ? '9+' : '$ordersBadge',
                  style: AppStyle.b3Semibold.copyWith(
                    color: Colors.white,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

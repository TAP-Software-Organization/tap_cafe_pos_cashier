import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/providers/language_provider.dart';
import 'package:baytown_admin/providers/app_mode_provider.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';

class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.selectedTab,
    required this.onTabSelected,
    this.onLanguageChanged,
    this.onLogoTapResult,
  });

  final int selectedTab;
  final Function(int) onTabSelected;
  final VoidCallback? onLanguageChanged;
  /// Called when 10 logo taps would switch to admin; show password dialog.
  final void Function(LogoTapResult)? onLogoTapResult;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        children: [
          // Logo (left)
          GestureDetector(
            onTap: () {
              final result = context.read<AppModeProvider>().handleLogoTap();
              if (result == LogoTapResult.requestAdminAccess) {
                onLogoTapResult?.call(result);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(40),
              ),
              child: Image.asset('assets/logo.png', width: 69, height: 20),
            ),
          ),
          SizedBox(width: 20),
          _buildTabNavigation(context),
          Spacer(),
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
                        color: AppColors.grayscale500,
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
    return Container(
      height: 44,
      padding: const EdgeInsets.fromLTRB(4, 5, 4, 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTabButton(context, 0, l10nOf(context).menu),
          _buildTabButton(context, 1, l10nOf(context).orders),
          _buildTabButton(context, 2, l10nOf(context).settings),
          _buildTabButton(context, 3, l10nOf(context).printers),
        ],
      ),
    );
  }

  Widget _buildTabButton(BuildContext context, int index, String label) {
    final isSelected = selectedTab == index;
    return GestureDetector(
      onTap: () => onTabSelected(index),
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
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 36),
        child: Text(label, style: AppStyle.b2Semibold),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/dashboard_tab.dart';
import '../providers/language_provider.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'console_sidebar.dart';
import 'ds/ds.dart';
import 'shift_status_chip.dart';
import 'sync_status_chip.dart';
import '../config/api_config.dart';
import '../config/app_env.dart';
import '../dev/dev_server_panel.dart';

/// The console's page header: which section you are in, the shift state, the
/// interface language and the basket.
///
/// This is what the old top bar becomes once navigation moves to the sidebar.
class ConsoleHeader extends StatelessWidget {
  const ConsoleHeader({
    super.key,
    required this.tab,
    this.onLanguageChanged,
    this.basketCount,
    this.onBasketPressed,
  });

  final DashboardTab tab;
  final VoidCallback? onLanguageChanged;

  /// Null hides the basket button entirely — cashiers who cannot create orders
  /// have nothing to put in it.
  final int? basketCount;
  final VoidCallback? onBasketPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppLayout.headerHeight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6),
      decoration: const BoxDecoration(
        color: AppColors.backgroundTertiary,
        border: Border(bottom: BorderSide(color: AppColors.borderDefault)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ConsoleTabInfo.labelFor(context, tab),
                  style: AppStyle.h4Semibold.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  ConsoleTabInfo.subtitleFor(context, tab),
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Whether the box is still talking to the server it syncs to.
          // A box keeps taking orders with the link down, so nothing on the
          // till ever looked wrong and a cafe could run all evening while
          // the website heard about none of it.
          const SizedBox(width: AppSpace.s3),
          const SyncStatusChip(),
          // Which backend the console is talking to, and a way to point it
          // at another one. On a shipped build too: the address is the first
          // thing to check when a till stops answering, and whoever is doing
          // the checking has the build the cafe runs, not a development one.
          ...[
            const SizedBox(width: AppSpace.s3),
            ValueListenableBuilder<String>(
              valueListenable: ApiConfig.changes,
              builder: (context, host, _) => DevServerChip(
                host: host,
                onTap: () => showDevServerPanel(
                  context,
                  current: host,
                  source: ApiConfig.source,
                  onSave: ApiConfig.setBaseUrl,
                ),
              ),
            ),
          ],
          const SizedBox(width: AppSpace.s4),
          const ShiftStatusChip(),
          const SizedBox(width: AppSpace.s3),
          _LanguageButton(onChanged: onLanguageChanged),
          if (basketCount != null) ...[
            const SizedBox(width: AppSpace.s2),
            DsIconButton(
              icon: Icons.shopping_basket_outlined,
              onPressed: onBasketPressed,
              badgeCount: basketCount,
            ),
          ],
        ],
      ),
    );
  }
}

/// One button that says which language the console is in, and steps to the
/// next one when pressed: TK → RU → EN → TK.
///
/// It was a three-way segment. Three fixed targets cost the width of two
/// labels that are never the answer, and the segment's Turkmen item sent a
/// code the provider does not use — pressing TK did nothing at all.
class _LanguageButton extends StatelessWidget {
  const _LanguageButton({this.onChanged});

  final VoidCallback? onChanged;

  /// The provider speaks `tm`; every locale file and every other app says
  /// `TK`, so that is what the button shows.
  static String _label(String lang) => lang == 'tm' ? 'TK' : lang.toUpperCase();

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, provider, _) {
        return DsButton(
          label: _label(provider.lang),
          icon: Icons.language,
          // The same height as the shift button it stands next to. At the
          // default it was 44 against that one's 36, which read as two rows
          // of controls in a header that has one.
          size: DsButtonSize.sm,
          onPressed: () {
            provider.cycleLanguage();
            onChanged?.call();
          },
        );
      },
    );
  }
}

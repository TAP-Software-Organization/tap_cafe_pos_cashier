import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../providers/setup_provider.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Hand this till to another branch, from inside a signed-in session.
///
/// A box that is already bound asks for a user with `settings.manage`, so the
/// way to do it has to be somewhere a token exists. The button under the login
/// has none and only works on a box that has stopped syncing.
class HandOverTillPanel extends StatelessWidget {
  const HandOverTillPanel({super.key, required this.canManage});

  /// `settings.manage`. Nobody else would get past the box, so nobody else
  /// sees the button.
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    if (!canManage) return const SizedBox.shrink();
    final l10n = l10nOf(context);
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.loginOtherTenant,
                  style: AppStyle.body.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.setupHandoverSubtitle,
                  style: AppStyle.caption.copyWith(
                    color: AppColors.ink2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.g5),
          GlassPill(
            label: l10n.loginOtherTenant,
            icon: Icons.swap_horiz,
            tone: GlassPillTone.strong,
            onPressed: () => context.read<SetupProvider>().openSetup(),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../services/licence_api_service.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';

/// Tells the cashier the licence is running out, while there is still time.
///
/// The cafe finds out here first: a till that stops taking new orders with no
/// warning is the worst way to hear the subscription lapsed. Says nothing on a
/// box with no licence, an older box, or one that cannot be reached.
class LicenceBanner extends StatefulWidget {
  const LicenceBanner({
    super.key,
    this.api,
    this.every = const Duration(minutes: 5),
  });

  /// Injectable so the banner can be tested without a server.
  final LicenceApiService? api;
  final Duration every;

  @override
  State<LicenceBanner> createState() => _LicenceBannerState();
}

class _LicenceBannerState extends State<LicenceBanner> {
  late final LicenceApiService _api = widget.api ?? LicenceApiService();
  Timer? _timer;
  LicenceStatus? _status;

  @override
  void initState() {
    super.initState();
    unawaited(_poll());
    _timer = Timer.periodic(widget.every, (_) => unawaited(_poll()));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    final status = await _api.fetchStatus();
    if (!mounted) return;
    setState(() => _status = status);
  }

  /// Null for everything that is not a step of the ladder, including any
  /// state a later box may add.
  String? _text(AppLocalizations l10n, LicenceStatus? status) {
    final days = status?.daysLeft ?? 0;
    switch (status?.state) {
      case 'WARNING':
        return l10n.licenceBannerWarning(days);
      case 'GRACE':
        return l10n.licenceBannerGrace(days);
      case 'LIMITED':
        return l10n.licenceBannerLimited(days);
      case 'BLOCKED':
        return l10n.licenceBannerBlocked;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final text = _text(l10nOf(context), status);
    if (text == null) return const SizedBox.shrink();

    final blocked = status?.state == 'BLOCKED';
    final colour = blocked ? AppColors.textError : AppColors.textWarning;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: blocked
            ? AppColors.backgroundErrorSoft
            : AppColors.backgroundWarningSoft,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        border: Border.all(
          color: blocked ? AppColors.borderError : AppColors.warning200,
        ),
      ),
      child: Row(
        children: [
          Icon(
            blocked ? Icons.block_outlined : Icons.info_outline,
            size: 20,
            color: colour,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: AppStyle.labelSm.copyWith(color: colour)),
          ),
        ],
      ),
    );
  }
}

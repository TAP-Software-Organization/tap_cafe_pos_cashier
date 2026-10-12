import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../services/sync_api_service.dart';
import '../utils/colors.dart';
import '../utils/style.dart';

/// Whether the box is still talking to the server.
///
/// A box keeps taking orders with the link down — that is what it is for —
/// so nothing on the till ever looked wrong. A cafe could run all evening
/// while the website heard about none of it, and find out the next morning.
/// This says it out loud, and says how much is waiting to go.
class SyncStatusChip extends StatefulWidget {
  const SyncStatusChip({
    super.key,
    this.api,
    this.every = const Duration(seconds: 20),
  });

  /// Injectable so the chip can be tested without a server.
  final SyncApiService? api;
  final Duration every;

  @override
  State<SyncStatusChip> createState() => _SyncStatusChipState();
}

class _SyncStatusChipState extends State<SyncStatusChip> {
  late final SyncApiService _api = widget.api ?? SyncApiService();
  Timer? _timer;
  SyncStatus? _status;
  bool _asked = false;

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
    setState(() {
      _status = status;
      _asked = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final status = _status;

    // Before the first answer the chip says nothing rather than guessing.
    if (!_asked) return const SizedBox.shrink();
    // A box nobody pointed at a server is not a box with a broken link.
    if (status != null && !status.enabled) return const SizedBox.shrink();

    final online = status?.online ?? false;
    final pending = status?.pending ?? 0;
    final colour = status == null
        ? AppColors.textTertiary
        : online
        ? AppColors.textSuccess
        : AppColors.textError;
    final label = status == null
        ? l10n.syncUnknown
        : !online
        ? l10n.syncOffline
        : pending > 0
        ? l10n.syncPending(pending)
        : l10n.syncOnline;

    return Tooltip(
      message: status?.lastError ?? label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.backgroundSecondary,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: colour, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(label, style: AppStyle.paraXs.copyWith(color: colour)),
          ],
        ),
      ),
    );
  }
}

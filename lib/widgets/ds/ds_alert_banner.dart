import 'dart:async';

import 'package:flutter/material.dart';
import 'glass_icons.dart';

import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import 'ds_badge.dart';

/// A banner that drops in over the top of the console and goes away by itself.
///
/// The console is a wall-mounted screen nobody is staring at, so a snackbar at
/// the bottom of a 1280px panel is missed — and a refusal waiting on the
/// cashier is a decision, not a status change. This lands where a phone puts
/// its notifications: top centre, over whatever is on screen, tappable, and
/// out of the way again in a few seconds.
///
/// Show it with [DsAlertBanner.show]; it stacks newest-on-top and each one
/// keeps its own timer.
class DsAlertBanner extends StatefulWidget {
  const DsAlertBanner({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.notifications_active_outlined,
    this.tone = DsTone.brand,
    this.onTap,
    required this.onDismissed,
    this.duration = const Duration(seconds: 6),
  });

  final String title;
  final String? message;
  final IconData icon;
  final DsTone tone;

  /// Called when the banner itself is tapped, after it closes.
  final VoidCallback? onTap;

  final VoidCallback onDismissed;

  /// How long it stays before leaving on its own. A refusal gets longer than
  /// a snackbar: whoever it is for may be at the till with their back turned.
  ///
  /// [Duration.zero] means it stays until it is dismissed. Some refusals are
  /// the only explanation anyone will get — the handover's "a manager has to
  /// sign in" ran out after six seconds and left a button that looked dead.
  final Duration duration;

  @override
  State<DsAlertBanner> createState() => _DsAlertBannerState();

  /// Drops a banner in over the current route. Returns immediately.
  static void show(
    BuildContext context, {
    required String title,
    String? message,
    IconData icon = Icons.notifications_active_outlined,
    DsTone tone = DsTone.brand,
    VoidCallback? onTap,
    Duration duration = const Duration(seconds: 6),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    late final OverlayEntry entry;
    var removed = false;
    void remove() {
      if (removed) return;
      removed = true;
      entry.remove();
    }

    entry = OverlayEntry(
      builder: (_) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: DsAlertBanner(
          title: title,
          message: message,
          icon: icon,
          tone: tone,
          onTap: onTap,
          onDismissed: remove,
          duration: duration,
        ),
      ),
    );
    overlay.insert(entry);
  }
}

class _DsAlertBannerState extends State<DsAlertBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    reverseDuration: const Duration(milliseconds: 200),
  );

  Timer? _timer;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    if (widget.duration > Duration.zero) {
      _timer = Timer(widget.duration, _close);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _close({VoidCallback? then}) async {
    if (_leaving) return;
    _leaving = true;
    _timer?.cancel();
    // The banner is in an overlay above everything, so it has to be taken out
    // before the tap handler runs — otherwise a dialog it opens comes up
    // underneath it.
    await _controller.reverse();
    if (!mounted) return;
    widget.onDismissed();
    // After the frame that actually takes the entry out, not just after
    // asking for it: `remove()` only marks the overlay dirty, so running the
    // action here would still open a dialog underneath a banner on screen.
    if (then != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => then());
    }
  }

  void _handleTap() {
    final onTap = widget.onTap;
    if (onTap == null) {
      _close();
      return;
    }
    _close(then: onTap);
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return SafeArea(
      bottom: false,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -1.2),
          end: Offset.zero,
        ).animate(curve),
        child: FadeTransition(
          opacity: curve,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s4,
              AppSpace.s3,
              AppSpace.s4,
              0,
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                // Wide enough for a dish name and a table, narrow enough to
                // read as a notification rather than a page header.
                constraints: const BoxConstraints(maxWidth: 520),
                child: Material(
                  color: Colors.transparent,
                  child: Dismissible(
                    key: const ValueKey('ds-alert-banner'),
                    direction: DismissDirection.up,
                    onDismissed: (_) {
                      _timer?.cancel();
                      _leaving = true;
                      widget.onDismissed();
                    },
                    child: InkWell(
                      onTap: _handleTap,
                      borderRadius: BorderRadius.circular(AppRadius.r14),
                      child: Container(
                        padding: const EdgeInsets.all(AppSpace.s3),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundTertiary,
                          borderRadius: BorderRadius.circular(AppRadius.r14),
                          border: Border.all(color: AppColors.borderDefault),
                          boxShadow: AppShadow.card,
                        ),
                        child: Row(
                          children: [
                            DsIconTile(
                              icon: widget.icon,
                              tone: widget.tone,
                              size: 40,
                            ),
                            const SizedBox(width: AppSpace.s3),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.title,
                                    style: AppStyle.labelSm.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (widget.message?.trim().isNotEmpty ??
                                      false) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      widget.message!,
                                      style: AppStyle.paraXs.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpace.s2),
                            IconButton(
                              onPressed: _close,
                              icon: const GlassGlyph.of(Icons.close, size: 18),
                              color: AppColors.textTertiary,
                              splashRadius: 18,
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).closeButtonTooltip,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

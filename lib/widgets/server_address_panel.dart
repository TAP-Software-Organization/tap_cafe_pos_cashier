import 'dart:io';

import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../dev/dev_server_panel.dart' show normalizeBaseUrl;
import '../l10n/app_l10n.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Where this till looks for the box, and a way to move it.
///
/// It used to be a developer's badge, shown only in a development build, on
/// the reasoning that a till's address is settled when it is installed. Then
/// the cafe's machine changed IP and every device on the floor went dead with
/// no way back except a rebuild and a reinstall on each one. So it lives here
/// now, in plain sight, for whoever holds `settings.manage`.
class ServerAddressPanel extends StatefulWidget {
  const ServerAddressPanel({
    super.key,
    required this.canManage,
    required this.onChanged,
  });

  /// `settings.manage`. Everyone else sees the address and cannot move it —
  /// worth seeing either way, because "which box is this till on" is the
  /// first question when one of them is behaving differently.
  final bool canManage;

  /// Called after the address actually moved. The session belongs to the
  /// machine that issued it, so the screen above signs the till out.
  final Future<void> Function() onChanged;

  @override
  State<ServerAddressPanel> createState() => _ServerAddressPanelState();
}

class _ServerAddressPanelState extends State<ServerAddressPanel> {
  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return DsPanel(
      title: l10n.serverAddress,
      subtitle: l10n.serverAddressSub,
      child: ValueListenableBuilder<String>(
        valueListenable: ApiConfig.changes,
        builder: (context, address, _) => DsRow(
          children: [
            const DsIconTile(icon: Icons.dns_outlined),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    address,
                    style: AppStyle.labelSm.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    ApiConfig.source,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            if (widget.canManage) ...[
              const SizedBox(width: AppSpace.s3),
              DsButton(
                label: l10n.serverAddressChange,
                onPressed: () => _edit(context, address),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, String current) async {
    final moved = await showDsDrawer<bool>(
      context: context,
      builder: (sheetContext) => _ServerAddressSheet(current: current),
    );
    if (moved == true) await widget.onChanged();
  }
}

class _ServerAddressSheet extends StatefulWidget {
  const _ServerAddressSheet({required this.current});

  final String current;

  @override
  State<_ServerAddressSheet> createState() => _ServerAddressSheetState();
}

class _ServerAddressSheetState extends State<_ServerAddressSheet> {
  late final TextEditingController _field = TextEditingController(
    text: widget.current,
  );
  bool _busy = false;
  String? _message;
  bool _reachable = false;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  /// Opens a socket to the address before it is saved. A typo here takes the
  /// whole till off the air, and the person who made it is standing at the
  /// counter with guests waiting — far better to find out now.
  Future<void> _check() async {
    final l10n = l10nOfRead(context);
    final uri = Uri.tryParse(normalizeBaseUrl(_field.text));
    if (uri == null || uri.host.isEmpty) {
      setState(() {
        _reachable = false;
        _message = l10n.invalidIpAddress;
      });
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });
    var ok = false;
    try {
      final socket = await Socket.connect(
        uri.host,
        uri.hasPort ? uri.port : 80,
        timeout: const Duration(seconds: 3),
      );
      socket.destroy();
      ok = true;
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _reachable = ok;
      _message = ok
          ? l10n.serverAddressReachable
          : l10n.serverAddressUnreachable;
    });
  }

  Future<void> _save(String? value) async {
    setState(() => _busy = true);
    await ApiConfig.setBaseUrl(value);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return DsDrawerSheet(
      title: l10n.serverAddress,
      onClose: () => Navigator.of(context).pop(false),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DsField(
            label: l10n.serverAddress,
            controller: _field,
            hintText: l10n.serverAddressHint,
            keyboardType: TextInputType.url,
            enabled: !_busy,
          ),
          if (_message != null) ...[
            const SizedBox(height: AppSpace.s2),
            Text(
              _message!,
              style: AppStyle.paraXs.copyWith(
                color: _reachable ? AppColors.textSuccess : AppColors.textError,
              ),
            ),
          ],
          const SizedBox(height: AppSpace.s3),
          Text(
            l10n.serverAddressWarning,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: AppSpace.s4),
          DsButton(
            label: l10n.serverAddressCheck,
            expand: true,
            busy: _busy,
            onPressed: _busy ? null : _check,
          ),
          const SizedBox(height: AppSpace.s2),
          DsButton.primary(
            label: l10n.save,
            expand: true,
            onPressed: _busy ? null : () => _save(_field.text),
          ),
          const SizedBox(height: AppSpace.s2),
          DsButton(
            label: l10n.serverAddressReset,
            variant: DsButtonVariant.ghost,
            expand: true,
            onPressed: _busy ? null : () => _save(null),
          ),
        ],
      ),
    );
  }
}

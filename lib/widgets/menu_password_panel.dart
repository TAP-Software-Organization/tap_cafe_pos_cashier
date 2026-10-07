import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../services/settings_api_service.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// The password the menu tablets ask for before they let anyone at the
/// controls a guest must not touch.
///
/// One for the whole cafe, kept on the server as a fingerprint. It is never
/// read back here — not even as a hash, because a hash on this screen is a
/// hash on the wire, and the tablets it guards are handed to guests.
class MenuPasswordPanel extends StatefulWidget {
  const MenuPasswordPanel({
    super.key,
    required this.canManage,
    this.api,
  });

  final bool canManage;
  final SettingsApiService? api;

  @override
  State<MenuPasswordPanel> createState() => _MenuPasswordPanelState();
}

class _MenuPasswordPanelState extends State<MenuPasswordPanel> {
  late final SettingsApiService _api = widget.api ?? SettingsApiService();

  bool _loading = true;
  bool _isSet = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await _api.fetch();
      if (!mounted) return;
      setState(() {
        _isSet = settings.menuPasswordSet;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  Future<void> _save(String? password) async {
    setState(() => _error = null);
    try {
      final saved = await _api.update(
        setMenuPassword: true,
        menuPassword: password,
      );
      if (!mounted) return;
      setState(() => _isSet = saved.menuPasswordSet);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).menuPasswordSaved)),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return DsPanel(
      title: l10n.menuPassword,
      subtitle: l10n.menuPasswordSub,
      child: _loading
          ? const Padding(
              padding: EdgeInsets.all(AppSpace.s6),
              child: Center(child: CircularProgressIndicator()),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DsRow(
                  children: [
                    DsIconTile(
                      icon: _isSet ? Icons.lock_outline : Icons.lock_open,
                    ),
                    const SizedBox(width: AppSpace.s3),
                    Expanded(
                      child: Text(
                        _isSet ? l10n.menuPasswordSet : l10n.menuPasswordUnset,
                        style: AppStyle.labelSm.copyWith(
                          color: _isSet
                              ? AppColors.textPrimary
                              : AppColors.textError,
                        ),
                      ),
                    ),
                    if (widget.canManage) ...[
                      const SizedBox(width: AppSpace.s3),
                      DsButton(
                        label: l10n.menuPasswordChange,
                        onPressed: _edit,
                      ),
                    ],
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    _error!,
                    style: AppStyle.paraXs.copyWith(color: AppColors.textError),
                  ),
                ],
              ],
            ),
    );
  }

  Future<void> _edit() async {
    final result = await showDsDrawer<_PasswordChoice>(
      context: context,
      builder: (sheetContext) => _MenuPasswordSheet(isSet: _isSet),
    );
    if (result == null) return;
    await _save(result.clear ? null : result.password);
  }
}

/// What the sheet hands back: a new password, or the decision to take the old
/// one off. A bare nullable string could not tell the two apart from "the
/// waiter changed their mind".
class _PasswordChoice {
  const _PasswordChoice.set(this.password) : clear = false;
  const _PasswordChoice.clear() : password = null, clear = true;

  final String? password;
  final bool clear;
}

class _MenuPasswordSheet extends StatefulWidget {
  const _MenuPasswordSheet({required this.isSet});

  final bool isSet;

  @override
  State<_MenuPasswordSheet> createState() => _MenuPasswordSheetState();
}

class _MenuPasswordSheetState extends State<_MenuPasswordSheet> {
  final TextEditingController _field = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _field.text.trim();
    if (value.length < 4) {
      setState(() => _error = l10nOfRead(context).menuPasswordTooShort);
      return;
    }
    Navigator.of(context).pop(_PasswordChoice.set(value));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return DsDrawerSheet(
      title: l10n.menuPassword,
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DsField(
            label: l10n.menuPasswordField,
            controller: _field,
            errorText: _error,
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: AppSpace.s3),
          Text(
            l10n.menuPasswordNote,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: AppSpace.s4),
          DsButton.primary(
            label: l10n.save,
            expand: true,
            onPressed: _submit,
          ),
          if (widget.isSet) ...[
            const SizedBox(height: AppSpace.s2),
            DsButton(
              label: l10n.menuPasswordClear,
              variant: DsButtonVariant.ghost,
              expand: true,
              onPressed: () =>
                  Navigator.of(context).pop(const _PasswordChoice.clear()),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_l10n.dart';
import '../screens/system_settings/shared/settings_card.dart';
import '../l10n/app_localizations.dart';
import '../services/licence_api_service.dart';
import '../utils/tokens.dart';

/// Loads a licence by hand, for a cafe that has been offline too long for the
/// box to fetch one. Zakazet sends the text, the manager pastes it here, and
/// the box checks it: nothing on this screen decides whether it is good.
///
/// Takes up no room on a box where licences are not in play.
class LicenceImportPanel extends StatefulWidget {
  const LicenceImportPanel({super.key, this.api});

  /// Injectable so the panel can be tested without a server.
  final LicenceApiService? api;

  @override
  State<LicenceImportPanel> createState() => _LicenceImportPanelState();
}

class _LicenceImportPanelState extends State<LicenceImportPanel> {
  late final LicenceApiService _api = widget.api ?? LicenceApiService();
  final TextEditingController _text = TextEditingController();

  bool _available = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final status = await _api.fetchStatus();
    if (!mounted) return;
    setState(() => _available = status != null && status.state != 'OFF');
  }

  Future<void> _paste() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || clip?.text == null) return;
    setState(() {
      _text.text = clip!.text!;
      _error = null;
    });
  }

  String _refusal(AppLocalizations l10n, String? code) {
    switch (code) {
      case 'LICENCE_INVALID':
        return l10n.licenceImportInvalid;
      case 'LICENCE_SHORTER':
        return l10n.licenceImportShorter;
      case 'LICENCE_OFF':
        return l10n.licenceImportOff;
      default:
        return l10n.licenceImportFailed;
    }
  }

  Future<void> _load() async {
    final l10n = l10nOfRead(context);
    final licence = parseLicenceText(_text.text);
    if (licence == null) {
      setState(() => _error = l10n.licenceImportNotJson);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _api.importLicence(
        payload: licence.payload,
        signature: licence.signature,
      );
      if (!mounted) return;
      _text.clear();
      messenger.showSnackBar(SnackBar(content: Text(l10n.licenceImportDone)));
    } on LicenceImportRefused catch (refused) {
      if (!mounted) return;
      setState(() => _error = _refusal(l10n, refused.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_available) return const SizedBox.shrink();
    final l10n = l10nOf(context);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s5),
      child: SettingsPanel(
        title: l10n.licenceImportTitle,
        subtitle: l10n.licenceImportSubtitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SettingsTextField(
              label: l10n.licenceImportField,
              controller: _text,
              errorText: _error,
              enabled: !_busy,
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: AppSpace.s3),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SettingsButton(
                  label: l10n.licenceImportPaste,
                  onPressed: _busy ? null : _paste,
                ),
                const SizedBox(width: AppSpace.s2),
                // Чёрная, не красная: красное на экране — одно.
                SettingsButton(
                  label: l10n.licenceImportAction,
                  primary: true,
                  onPressed: _busy ? null : _load,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

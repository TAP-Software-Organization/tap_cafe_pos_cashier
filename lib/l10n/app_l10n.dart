import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import 'app_localizations.dart';

/// Language-aware localization lookup. Use instead of [AppLocalizations.of] when
/// the app uses [LanguageProvider] (e.g. when locale 'tk' is mapped to 'en' for
/// built-in delegates that don't support Turkmen).
/// Calling this in build() registers the widget as a listener to [LanguageProvider],
/// so it will rebuild when the language changes.
AppLocalizations l10nOf(BuildContext context) {
  context.watch<LanguageProvider>();
  final lang = LanguageProvider.instance.lang;
  final locale = lang == 'tm' ? const Locale('tk') : Locale(lang);
  return lookupAppLocalizations(locale);
}

/// Same as [l10nOf] but does not register a listener. Use in event handlers
/// (onPressed, etc.) to avoid "listened from outside widget tree" errors.
AppLocalizations l10nOfRead(BuildContext context) {
  context.read<LanguageProvider>();
  final lang = LanguageProvider.instance.lang;
  final locale = lang == 'tm' ? const Locale('tk') : Locale(lang);
  return lookupAppLocalizations(locale);
}

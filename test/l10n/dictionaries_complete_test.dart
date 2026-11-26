import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every line the cashier can see must exist in all three languages.
///
/// A missing line is not an error anywhere: Flutter falls back to English and
/// the build prints «13 untranslated message(s)» among a hundred other lines,
/// which is how «Delivery price» stood in the Russian cart for weeks. The
/// build will not fail over it, so the suite does.
void main() {
  Map<String, dynamic> dictionary(String locale) =>
      jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
          as Map<String, dynamic>;

  final english = dictionary('en');
  // Keys starting with @ carry notes about a line, not a line.
  final lines = english.keys.where((k) => !k.startsWith('@')).toList();

  for (final locale in ['ru', 'tk']) {
    test('$locale says everything English says', () {
      final theirs = dictionary(locale);
      final missing = lines.where((k) => !theirs.containsKey(k)).toList();

      expect(
        missing,
        isEmpty,
        reason:
            'untranslated in $locale: ${missing.join(', ')}\n'
            'Add them to lib/l10n/app_$locale.arb and run flutter gen-l10n.',
      );
    });

    test('$locale carries nothing English dropped', () {
      // A line deleted from the template keeps living in the other two and
      // comes back as a puzzle the next time someone greps for it.
      final theirs = dictionary(locale).keys.where((k) => !k.startsWith('@'));
      final extra = theirs.where((k) => !english.containsKey(k)).toList();

      expect(
        extra,
        isEmpty,
        reason: 'left over in $locale: ${extra.join(', ')}',
      );
    });
  }
}

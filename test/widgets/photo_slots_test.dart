import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every photo in the till comes off the box, and the box hands back a path —
/// `/images/combos/<id>.jpg` — not an address.
///
/// The combo editor passed one of those straight to `Image.network`, which
/// resolved it against nothing and threw: every combo that had a photo showed
/// a broken-image icon in its editor, and had since September. Nothing failed
/// loudly, because a widget test never looks at that screen.
///
/// So the rule is checked over the source instead: a photo slot goes through
/// CachedNetworkImage with the server in front of it.
void main() {
  final dart = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'));

  test('no photo slot builds a bare Image.network', () {
    final offenders = [
      for (final f in dart)
        if (f.readAsStringSync().contains('Image.network(')) f.path,
    ];

    expect(
      offenders,
      isEmpty,
      reason:
          'Image.network takes a full address; the box gives a path. Use '
          'CachedNetworkImage with \'\${ApiConfig.baseUrl}\$url\', and a '
          'ZakazetMark for placeholder and errorWidget.',
    );
  });

  test('every photo slot puts the server in front of the path', () {
    // The call is written over several lines, so the check is per occurrence
    // of the widget, looking at the imageUrl argument that follows it.
    final bad = <String>[];
    for (final f in dart) {
      final src = f.readAsStringSync();
      for (final m in RegExp(
        r'CachedNetworkImage\(\s*imageUrl:\s*([^,]+),',
        multiLine: true,
      ).allMatches(src)) {
        final arg = m.group(1)!.replaceAll(RegExp(r'\s+'), ' ');
        if (!arg.contains('ApiConfig.baseUrl') &&
            !arg.contains('ApiConfig.host') &&
            // The extras picker is handed a full address already.
            !arg.contains('productImageUrl')) {
          bad.add('${f.path}: $arg');
        }
      }
    }

    expect(bad, isEmpty, reason: bad.join('\n'));
  });
}

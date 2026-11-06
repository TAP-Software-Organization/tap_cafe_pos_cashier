import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/licence_api_service.dart';
import 'package:tap_console/widgets/licence_import_panel.dart';

/// A licence typed in by hand. The till decides nothing about it: what matters
/// here is that it reaches the box whole and that a refusal is said plainly.
class _FakeLicence extends LicenceApiService {
  _FakeLicence({
    this.status = const LicenceStatus(state: 'NONE'),
    this.refusal,
  });

  final LicenceStatus? status;
  final String? refusal;
  ({String payload, String signature})? sent;

  @override
  Future<LicenceStatus?> fetchStatus() async => status;

  @override
  Future<void> importLicence({
    required String payload,
    required String signature,
  }) async {
    if (refusal != null) throw LicenceImportRefused(refusal);
    sent = (payload: payload, signature: signature);
  }
}

Future<void> _pump(WidgetTester tester, _FakeLicence api) async {
  LanguageProvider.instance.setLanguage('ru');
  await tester.pumpWidget(
    ChangeNotifierProvider<LanguageProvider>.value(
      value: LanguageProvider.instance,
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(child: LicenceImportPanel(api: api)),
        ),
      ),
    ),
  );
  await tester.pump();
}

final _licence = jsonEncode({'payload': '{"v":1}', 'signature': 'c2ln'});

Future<void> _load(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.text('Загрузить лицензию'));
  await tester.pump();
}

void main() {
  tearDown(() => LanguageProvider.instance.setLanguage('en'));

  testWidgets('sends the two fields to the box as they were', (tester) async {
    final api = _FakeLicence();
    await _pump(tester, api);

    await _load(tester, '  $_licence\n');

    expect(api.sent?.payload, '{"v":1}');
    expect(api.sent?.signature, 'c2ln');
    expect(find.text('Лицензия загружена'), findsOneWidget);
  });

  testWidgets('leaves out anything else that came with them', (tester) async {
    final api = _FakeLicence();
    await _pump(tester, api);

    await _load(
      tester,
      jsonEncode({'payload': 'p', 'signature': 's', 'branch': 'Mado'}),
    );

    expect(api.sent, (payload: 'p', signature: 's'));
  });

  testWidgets('takes the text from the clipboard', (tester) async {
    final api = _FakeLicence();
    await _pump(tester, api);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async =>
          call.method == 'Clipboard.getData' ? {'text': _licence} : null,
    );

    await tester.tap(find.text('Вставить'));
    await tester.pump();
    await tester.pump();

    expect(find.text(_licence), findsOneWidget);
  });

  for (final text in ['', 'не лицензия', '[1, 2]', '{"payload": "p"}']) {
    testWidgets('says "$text" is not a licence, and asks nothing of the box', (
      tester,
    ) async {
      final api = _FakeLicence();
      await _pump(tester, api);

      await _load(tester, text);

      expect(api.sent, isNull);
      expect(find.textContaining('Это не лицензия'), findsOneWidget);
    });
  }

  for (final (code, words) in [
    ('LICENCE_INVALID', 'не подходит для этого кафе'),
    ('LICENCE_SHORTER', 'с большим сроком'),
    ('LICENCE_OFF', 'лицензии не включены'),
    (null, 'не загрузилась'),
  ]) {
    testWidgets('a box answering $code is put into words', (tester) async {
      await _pump(tester, _FakeLicence(refusal: code ?? 'X'));

      await _load(tester, _licence);

      expect(find.textContaining(words), findsOneWidget);
    });
  }

  group('takes up no room', () {
    testWidgets('on a box with licences off', (tester) async {
      await _pump(
        tester,
        _FakeLicence(status: const LicenceStatus(state: 'OFF')),
      );

      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('on an older box with no such route', (tester) async {
      await _pump(tester, _FakeLicence(status: null));

      expect(find.byType(TextField), findsNothing);
    });
  });
}

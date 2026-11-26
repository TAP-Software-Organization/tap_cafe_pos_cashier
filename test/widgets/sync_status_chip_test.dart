import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/sync_api_service.dart';
import 'package:tap_console/widgets/sync_status_chip.dart';

/// Whether the box is still talking to the server it syncs to.
///
/// A box keeps taking orders with the link down — that is what it is for —
/// so nothing on the till ever looked wrong, and a cafe could run all
/// evening while the website heard about none of it.
class _FakeSync extends SyncApiService {
  _FakeSync(this.answer);

  SyncStatus? answer;
  int calls = 0;

  @override
  Future<SyncStatus?> fetchStatus() async {
    calls++;
    return answer;
  }
}

Future<void> _pump(WidgetTester tester, _FakeSync api) async {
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
          body: Center(child: SyncStatusChip(api: api)),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

SyncStatus _status({
  bool enabled = true,
  bool online = true,
  int pending = 0,
  String? lastError,
}) => SyncStatus(
  enabled: enabled,
  online: online,
  pending: pending,
  lastError: lastError,
);

void main() {
  testWidgets('says so while the link is up', (tester) async {
    await _pump(tester, _FakeSync(_status()));

    expect(find.text('Синхронизация'), findsOneWidget);
  });

  testWidgets('says so plainly when the link is down', (tester) async {
    await _pump(tester, _FakeSync(_status(online: false)));

    expect(find.text('Нет связи с сервером'), findsOneWidget);
  });

  testWidgets('counts what is still waiting to go', (tester) async {
    await _pump(tester, _FakeSync(_status(pending: 12)));

    expect(find.text('Ждут отправки: 12'), findsOneWidget);
  });

  testWidgets('says nothing on a box that syncs with nobody', (tester) async {
    // Not the same as a broken link, and a red light on a standalone till
    // is a fault report about nothing.
    await _pump(tester, _FakeSync(_status(enabled: false)));

    expect(find.byType(Container), findsNothing);
  });

  testWidgets('owns up when it cannot ask the box at all', (tester) async {
    await _pump(tester, _FakeSync(null));

    expect(find.text('Связь не проверена'), findsOneWidget);
  });

  testWidgets('keeps asking rather than answering once', (tester) async {
    final api = _FakeSync(_status());
    await _pump(tester, api);
    final first = api.calls;

    api.answer = _status(online: false);
    await tester.pump(const Duration(seconds: 21));
    await tester.pumpAndSettle();

    expect(api.calls, greaterThan(first));
    expect(find.text('Нет связи с сервером'), findsOneWidget);
  });
}

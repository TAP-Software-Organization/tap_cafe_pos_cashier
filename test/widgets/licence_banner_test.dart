import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/licence_api_service.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/widgets/licence_banner.dart';

class _FakeLicence extends LicenceApiService {
  _FakeLicence(this.answer);

  LicenceStatus? answer;
  int calls = 0;

  @override
  Future<LicenceStatus?> fetchStatus() async {
    calls++;
    return answer;
  }
}

Future<void> _pump(
  WidgetTester tester,
  _FakeLicence api, {
  String lang = 'ru',
  Duration every = const Duration(minutes: 5),
}) async {
  LanguageProvider.instance.setLanguage(lang);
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
          body: LicenceBanner(api: api, every: every),
        ),
      ),
    ),
  );
  await tester.pump();
}

LicenceStatus _at(String state, [int? daysLeft]) =>
    LicenceStatus(state: state, daysLeft: daysLeft);

void main() {
  tearDown(() => LanguageProvider.instance.setLanguage('en'));

  group('says how long is left, and who to call', () {
    for (final (state, days, words) in [
      ('WARNING', 5, 'Осталось дней: 5'),
      ('GRACE', 3, 'Осталось дней: 3'),
      ('LIMITED', 10, 'Дней до закрытия новых заказов: 10'),
    ]) {
      testWidgets(state, (tester) async {
        await _pump(tester, _FakeLicence(_at(state, days)));

        expect(find.textContaining(words), findsOneWidget);
        expect(find.textContaining('Свяжитесь с Zakazet'), findsOneWidget);
      });
    }

    testWidgets('BLOCKED', (tester) async {
      await _pump(tester, _FakeLicence(_at('BLOCKED', 0)));

      expect(find.textContaining('со следующей смены'), findsOneWidget);
      expect(find.textContaining('Проверьте дату на кассе'), findsOneWidget);
      expect(find.textContaining('Свяжитесь с Zakazet'), findsOneWidget);
    });
  });

  group('says nothing', () {
    for (final state in [
      'OK',
      'OFF',
      'NONE',
      'NOT_ENFORCED',
      'SOMETHING_NEW',
    ]) {
      testWidgets('at $state', (tester) async {
        await _pump(tester, _FakeLicence(_at(state, 30)));

        expect(find.byType(Text), findsNothing);
      });
    }

    testWidgets('on an older box with no such route', (tester) async {
      await _pump(tester, _FakeLicence(null));

      expect(find.byType(Text), findsNothing);
    });
  });

  testWidgets('a warning is amber', (tester) async {
    await _pump(tester, _FakeLicence(_at('WARNING', 5)));

    expect(
      tester.widget<Text>(find.byType(Text)).style?.color,
      AppColors.textWarning,
    );
  });

  testWidgets('BLOCKED is red', (tester) async {
    await _pump(tester, _FakeLicence(_at('BLOCKED', 0)));

    expect(
      tester.widget<Text>(find.byType(Text)).style?.color,
      AppColors.textError,
    );
  });

  testWidgets('comes in Turkmen too', (tester) async {
    await _pump(tester, _FakeLicence(_at('GRACE', 3)), lang: 'tm');

    expect(find.textContaining('Galan günler: 3'), findsOneWidget);
  });

  testWidgets('picks up a licence renewed while the till runs', (tester) async {
    final api = _FakeLicence(_at('GRACE', 3));
    await _pump(tester, api, every: const Duration(minutes: 1));
    expect(find.byType(Text), findsOneWidget);

    api.answer = _at('OK', 30);
    await tester.pump(const Duration(minutes: 1));
    await tester.pump();

    expect(api.calls, 2);
    expect(find.byType(Text), findsNothing);

    // The widget has to go before its timer does.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  group('the Turkish wording exists for when the till can speak it', () {
    test('every banner', () {
      final tr = lookupAppLocalizations(const Locale('tr'));

      expect(tr.licenceBannerWarning(2), contains('Kalan gün: 2'));
      expect(tr.licenceBannerGrace(2), contains('Kalan gün: 2'));
      expect(tr.licenceBannerLimited(2), contains('kalan gün: 2'));
      expect(tr.licenceBannerBlocked, contains('Zakazet ile'));
      expect(tr.licenceOrderRefused, contains('Zakazet ile'));
    });
  });
}

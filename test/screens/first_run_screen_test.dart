import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/setup_status.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/setup_provider.dart';
import 'package:tap_console/screens/first_run_screen.dart';
import 'package:tap_console/services/setup_api_service.dart';
import 'package:tap_console/widgets/hand_over_till_panel.dart';

class _RecordingAuth extends AuthProvider {
  int logouts = 0;

  @override
  Future<void> logout() async => logouts++;
}

class _StubApi extends SetupApiService {
  _StubApi({this.failure});

  final SetupFailure? failure;

  /// Что экран на самом деле отправил. Поле держит номер без кода страны —
  /// его ставит маска, — а сервер ищет владельца по полному.
  String? sentUsername;

  @override
  Future<ProvisionResult> provision({
    required String username,
    required String password,
    String? branchId,
  }) async {
    sentUsername = username;
    if (failure != null) throw failure!;
    return const ProvisionResult(needsBranch: false, branchName: 'Mado');
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required SetupProvider setup,
  AuthProvider? auth,
}) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  LanguageProvider.instance.setLanguage('ru');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(
          value: auth ?? _RecordingAuth(),
        ),
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<SetupProvider>.value(value: setup),
      ],
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'someone without the right is told to ask, not that they failed',
    (tester) async {
      final setup = SetupProvider(
        api: _StubApi(
          failure: const SetupFailure(
            message: 'Missing permission: settings.manage',
            wrongCredentials: false,
            needsManager: true,
          ),
        ),
      );
      await setup.provision(username: 'o', password: 'p');

      await _pump(tester, const FirstRunScreen(), setup: setup);

      // Not just who, but where. Being told to "do it in the settings" sent
      // people hunting: the handover is at the bottom of the printers page, and
      // nothing on this screen said so.
      expect(find.textContaining('только управляющий'), findsOneWidget);
      expect(
        find.textContaining('«Настройки системы» → «Принтеры»'),
        findsOneWidget,
      );
      expect(find.textContaining('settings.manage'), findsNothing);
    },
  );

  testWidgets('a refusal stays on screen until it is dismissed', (
    tester,
  ) async {
    // It used to leave after six seconds. That banner was the only account of
    // why the bind did not happen, and whoever it was for was usually looking
    // at the till rather than at the screen.
    final setup = SetupProvider(
      api: _StubApi(
        failure: const SetupFailure(
          message: 'Missing permission: settings.manage',
          wrongCredentials: false,
          needsManager: true,
        ),
      ),
    );
    await setup.provision(username: 'o', password: 'p');

    await _pump(tester, const FirstRunScreen(), setup: setup);
    await tester.pump(const Duration(seconds: 30));

    expect(find.textContaining('только управляющий'), findsOneWidget);
  });

  testWidgets('a lost session is told to sign in, not to ask the manager', (
    tester,
  ) async {
    final setup = SetupProvider(
      api: _StubApi(
        failure: const SetupFailure(
          message: 'already bound',
          wrongCredentials: false,
          needsLogin: true,
        ),
      ),
    );
    await setup.provision(username: 'o', password: 'p');

    await _pump(tester, const FirstRunScreen(), setup: setup);

    expect(find.textContaining('Войдите снова'), findsOneWidget);
    expect(find.textContaining('владелец или управляющий'), findsNothing);
  });

  testWidgets('says plainly that unsent orders go too', (tester) async {
    await _pump(
      tester,
      const FirstRunScreen(),
      setup: SetupProvider(api: _StubApi()),
    );

    expect(find.textContaining('будут потеряны безвозвратно'), findsOneWidget);
    expect(
      find.textContaining('неотправленные заказы потеряны'),
      findsOneWidget,
    );
  });

  testWidgets('shows how much is unsent', (tester) async {
    final setup = SetupProvider(api: _StubApi())..pendingOutbox = 12;

    await _pump(tester, const FirstRunScreen(), setup: setup);

    expect(find.textContaining('записей: 12'), findsOneWidget);
  });

  testWidgets('shows no count when nothing is unsent or nobody knows', (
    tester,
  ) async {
    final setup = SetupProvider(api: _StubApi())..pendingOutbox = 0;

    await _pump(tester, const FirstRunScreen(), setup: setup);

    expect(find.textContaining('записей:'), findsNothing);
  });

  testWidgets('finishing a bind signs out the session it ended', (
    tester,
  ) async {
    // Binding ends every session on the box. Staying signed in would bring the
    // dashboard back on a dead token.
    final auth = _RecordingAuth();
    final setup = SetupProvider(api: _StubApi());
    await setup.provision(username: 'o', password: 'p');

    await _pump(tester, const FirstRunScreen(), setup: setup, auth: auth);
    await tester.tap(find.text('К входу'));
    await tester.pumpAndSettle();

    expect(auth.logouts, 1);
    expect(setup.stage, SetupStage.ready);
  });

  testWidgets('settings offer the handover to someone who may do it', (
    tester,
  ) async {
    final setup = SetupProvider(api: _StubApi());
    await _pump(tester, const HandOverTillPanel(canManage: true), setup: setup);

    await tester.tap(find.text('Передать кассу другому филиалу').last);
    await tester.pumpAndSettle();

    expect(setup.stage, SetupStage.needsOwner);
    expect(setup.canCancel, isTrue);
  });

  testWidgets('and to nobody else', (tester) async {
    final setup = SetupProvider(api: _StubApi());
    await _pump(
      tester,
      const HandOverTillPanel(canManage: false),
      setup: setup,
    );

    expect(find.textContaining('Передать кассу'), findsNothing);
  });

  testWidgets('номер владельца уходит с кодом страны', (tester) async {
    // Поле держит только местные цифры: код страны стоит неподвижной частью
    // слева, как на экране входа. Отправить набранное как есть значило бы
    // искать владельца по восьмизначному номеру, которого на сервере нет.
    final api = _StubApi();
    final setup = SetupProvider(api: api);
    await _pump(tester, const FirstRunScreen(), setup: setup);

    await tester.enterText(find.byType(TextField).first, '65938967');
    await tester.enterText(find.byType(TextField).last, 'LoungebarPass26!');
    await tester.tap(find.byKey(const ValueKey('setup-understood')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Привязать к филиалу'));
    await tester.pumpAndSettle();

    expect(api.sentUsername, '+99365938967');
  });

  testWidgets('неполный номер не отправляется вовсе', (tester) async {
    // Кнопка остаётся мёртвой, пока цифр меньше восьми: иначе отправка
    // упала бы исключением формата уже после нажатия.
    final api = _StubApi();
    await _pump(tester, const FirstRunScreen(), setup: SetupProvider(api: api));

    await tester.enterText(find.byType(TextField).first, '659');
    await tester.enterText(find.byType(TextField).last, 'LoungebarPass26!');
    await tester.tap(find.byKey(const ValueKey('setup-understood')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Привязать к филиалу'));
    await tester.pumpAndSettle();

    expect(api.sentUsername, isNull);
  });
}

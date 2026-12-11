import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/cash_movements_api_service.dart';
import 'package:tap_console/widgets/shift_dialogs.dart';
import 'package:tap_console/widgets/till_cash_sheet.dart';

/// «Бухгалтерия», фаза 2 на кассе: «Расход из кассы» и «Аванс сотруднику»
/// только с accounting.till_cash, и ожидаемые наличные при закрытии смены.
class _Shift extends ShiftBloc {
  _Shift(this._seed);

  final ShiftState _seed;

  @override
  ShiftState get state => _seed;
}

class _Auth extends AuthProvider {
  _Auth(this.permissions);

  final List<String> permissions;

  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000001',
    username: 'admin',
    roleId: 'r1',
    roleName: 'BRANCH_ADMIN',
    branchId: 'b1',
    mustChangePin: false,
    permissions: permissions,
  );
}

class _FakeApi extends CashMovementsApiService {
  _FakeApi() : super(authService: null);

  final List<Map<String, dynamic>> sent = [];

  @override
  Future<List<CashCategory>> categories() async => const [
    CashCategory(id: 'c1', name: 'Продукты'),
  ];

  @override
  Future<CashDesks> desks() async => CashDesks.none;

  @override
  Future<List<CashStaff>> staff() async => const [
    CashStaff(id: 'u2', name: 'Merdan'),
  ];

  @override
  Future<CashMovement> create({
    required String id,
    required String type,
    required double amount,
    required String comment,
    String? categoryId,
    String? staffId,
    String? cashDeskId,
  }) async {
    sent.add(
      CashMovementsApiService.buildCreateBody(
        id: id,
        type: type,
        amount: amount,
        comment: comment,
        categoryId: categoryId,
        staffId: staffId,
        cashDeskId: cashDeskId,
      ),
    );
    return CashMovement(id: id, type: type, amount: amount, comment: comment);
  }
}

Shift _shift({bool open = true, Map<String, dynamic>? extra}) =>
    Shift.fromJson({
      'id': 's1',
      'branchId': 'b1',
      'openedBy': 'u1',
      'openedAt': '2026-12-08T05:00:00.000Z',
      'openingCash': '200',
      'status': open ? 'OPEN' : 'CLOSED',
      ...?extra,
    });

Widget _app(
  Widget child, {
  List<String> permissions = const [],
  bool open = true,
}) {
  LanguageProvider.instance.setLanguage('ru');
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<LanguageProvider>.value(
        value: LanguageProvider.instance,
      ),
      ChangeNotifierProvider<AuthProvider>(create: (_) => _Auth(permissions)),
      BlocProvider<ShiftBloc>(
        create: (_) => _Shift(ShiftState(currentShift: _shift(open: open))),
      ),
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
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('кнопка «Касса»', () {
    testWidgets('кассиру без accounting.till_cash её нет', (tester) async {
      await tester.pumpWidget(
        _app(const TillCashButton(), permissions: [AppPermissions.shiftsClose]),
      );
      expect(find.text('Касса'), findsNothing);
    });

    testWidgets('с правом и открытой сменой — расход и аванс', (tester) async {
      await tester.pumpWidget(
        _app(
          const TillCashButton(),
          permissions: [AppPermissions.accountingTillCash],
        ),
      );
      expect(find.text('Касса'), findsOneWidget);
      await tester.tap(find.text('Касса'));
      await tester.pumpAndSettle();
      expect(find.text('Расход из кассы'), findsOneWidget);
      expect(find.text('Аванс сотруднику'), findsOneWidget);
    });

    testWidgets('при закрытой смене её нет даже с правом', (tester) async {
      await tester.pumpWidget(
        _app(
          const TillCashButton(),
          permissions: [AppPermissions.accountingTillCash],
          open: false,
        ),
      );
      expect(find.text('Касса'), findsNothing);
    });
  });

  group('лист расхода', () {
    testWidgets('без комментария выдать нельзя; статья — из списка бокса', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1600, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = _FakeApi();
      await tester.pumpWidget(
        _app(TillCashSheet(type: CashMovementType.expense, api: api)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Статья расхода'), findsOneWidget);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '12.5');
      await tester.pump();
      await tester.tap(find.text('Выдать 12.50 m из кассы'));
      await tester.pump();
      expect(api.sent, isEmpty);

      await tester.enterText(fields.at(1), 'хлеб');
      await tester.pump();
      await tester.tap(find.text('Выдать 12.50 m из кассы'));
      await tester.pumpAndSettle();
      expect(api.sent, hasLength(1));
      expect(api.sent.single, containsPair('type', 'EXPENSE'));
      expect(api.sent.single, containsPair('comment', 'хлеб'));
      expect(api.sent.single['id'], isA<String>());
    });

    testWidgets('аванс без сотрудника не выдать', (tester) async {
      tester.view.physicalSize = const Size(1600, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = _FakeApi();
      await tester.pumpWidget(
        _app(TillCashSheet(type: CashMovementType.salaryAdvance, api: api)),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '100');
      await tester.enterText(fields.at(1), 'аванс');
      await tester.pump();
      await tester.tap(find.text('Выдать 100.00 m из кассы'));
      await tester.pump();
      expect(api.sent, isEmpty);
      expect(find.text('Кому выдать аванс'), findsOneWidget);
    });
  });

  group('ожидаемые наличные при закрытии', () {
    final drawer = {
      'openingCash': '200.00',
      'cashPayments': '310.50',
      'cashRefunds': '10.25',
      'debtRepaidCash': '0.00',
      'cashIn': '100.00',
      'expenses': '30.00',
      'salaryAdvances': '50.00',
      'cashOut': '0.00',
      'expectedCash': '520.25',
    };

    testWidgets('показывает ожидаемое и разницу по мере ввода', (tester) async {
      final cash = TextEditingController();
      await tester.pumpWidget(
        _app(
          ExpectedCashPanel(
            cashController: cash,
            initial: _shift(
              extra: {'expectedCash': '520.25', 'drawer': drawer},
            ),
          ),
        ),
      );
      expect(find.text('Ожидается в кассе'), findsOneWidget);
      expect(find.text('520.25 m'), findsOneWidget);

      cash.text = '515.25';
      await tester.pump();
      expect(find.text('Недостача -5.00 m'), findsOneWidget);

      cash.text = '520.25';
      await tester.pump();
      expect(find.text('Сходится'), findsOneWidget);

      cash.text = '521';
      await tester.pump();
      expect(find.text('Излишек +0.75 m'), findsOneWidget);

      // The breakdown opens on a tap, listing only the parts that moved.
      await tester.tap(find.text('Ожидается в кассе'));
      await tester.pump();
      expect(find.text('Расходы из кассы'), findsOneWidget);
      expect(find.text('Авансы'), findsOneWidget);
      expect(find.text('Изъятия'), findsNothing);
    });

    testWidgets('от старого бокса ничего не показывает', (tester) async {
      await tester.pumpWidget(
        _app(
          ExpectedCashPanel(
            cashController: TextEditingController(),
            initial: _shift(),
          ),
        ),
      );
      expect(find.text('Ожидается в кассе'), findsNothing);
    });

    testWidgets(
      'бокс 1.1.20 спрашивает итог терминала и считает разницу по карте',
      (tester) async {
        final cash = TextEditingController(text: '520.25');
        final card = TextEditingController();
        await tester.pumpWidget(
          _app(
            SingleChildScrollView(
              child: ExpectedCashPanel(
                cashController: cash,
                cardController: card,
                initial: _shift(
                  extra: {
                    'expectedCash': '520.25',
                    'expectedCard': '400.00',
                    'drawer': {...drawer, 'cardPayments': '400.00'},
                  },
                ),
              ),
            ),
          ),
        );
        expect(find.text('Ожидается по терминалу'), findsOneWidget);
        expect(find.byKey(const ValueKey('counted-card')), findsOneWidget);
        expect(find.byKey(const ValueKey('card-difference')), findsNothing);

        await tester.enterText(
          find.byKey(const ValueKey('counted-card')),
          '390',
        );
        await tester.pump();
        expect(find.text('Недостача -10.00 m'), findsOneWidget);
      },
    );

    testWidgets(
      'без оплат картой и от старого бокса терминал не спрашивается',
      (tester) async {
        for (final extra in [
          {'expectedCash': '520.25', 'expectedCard': '0.00', 'drawer': drawer},
          {'expectedCash': '520.25', 'drawer': drawer},
        ]) {
          await tester.pumpWidget(
            _app(
              ExpectedCashPanel(
                key: UniqueKey(),
                cashController: TextEditingController(),
                cardController: TextEditingController(),
                initial: _shift(extra: extra),
              ),
            ),
          );
          expect(find.byKey(const ValueKey('counted-card')), findsNothing);
        }
      },
    );
  });

  group('модели', () {
    test('смена старого бокса читается без новых полей', () {
      final s = _shift();
      expect(s.expectedCash, isNull);
      expect(s.drawer, isNull);
      expect(s.cashDifference, isNull);
    });

    test('ответ на закрытие несёт разницу', () {
      final s = _shift(
        open: false,
        extra: {'expectedCash': '100.00', 'cashDifference': '-5.00'},
      );
      expect(s.expectedCash, 100);
      expect(s.cashDifference, -5);
      expect(s.expectedCard, isNull);
      expect(s.cardDifference, isNull);
    });

    test('сверка по карте с бокса 1.1.20', () {
      final s = _shift(
        open: false,
        extra: {
          'expectedCard': '400.00',
          'cardDifference': '3.00',
          'drawer': {'cardPayments': '400.00', 'expectedCard': '400.00'},
        },
      );
      expect(s.expectedCard, 400);
      expect(s.cardDifference, 3);
      expect(s.drawer!.cardPayments, 400);
      expect(s.drawer!.expectedCard, 400);
      expect(
        _shift(extra: {'drawer': <String, dynamic>{}}).drawer!.expectedCard,
        isNull,
      );
    });

    test('тело запроса: только известные боксу ключи', () {
      final expense = CashMovementsApiService.buildCreateBody(
        id: 'x',
        type: CashMovementType.expense,
        amount: 12.499,
        comment: '  хлеб ',
        categoryId: 'c1',
      );
      expect(expense, {
        'id': 'x',
        'type': 'EXPENSE',
        'amount': 12.5,
        'comment': 'хлеб',
        'categoryId': 'c1',
      });
      final advance = CashMovementsApiService.buildCreateBody(
        id: 'y',
        type: CashMovementType.salaryAdvance,
        amount: 100,
        comment: 'аванс',
        categoryId: 'c1',
        staffId: 'u2',
      );
      expect(advance.containsKey('categoryId'), isFalse);
      expect(advance['staffId'], 'u2');
    });

    test('id движения — uuid v4', () {
      final id = newMovementId(Random(1));
      expect(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ).hasMatch(id),
        isTrue,
      );
      expect(newMovementId(), isNot(newMovementId()));
    });

    test('статья расхода по языку, с запасным именем', () {
      final c = CashCategory.fromJson({
        'id': 'c1',
        'name': 'Продукты',
        'nameTk': 'Önümler',
      });
      expect(c.nameFor('tk'), 'Önümler');
      expect(c.nameFor('en'), 'Продукты');
    });
  });
}

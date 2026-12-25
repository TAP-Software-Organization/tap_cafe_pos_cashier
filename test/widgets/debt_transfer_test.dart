import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/debts_tab_screen.dart';
import 'package:tap_console/services/debts_api_service.dart';
import 'package:tap_console/widgets/debt_close_sheet.dart';

/// «Перенести» и «Отвязать» долг на кассе (бокс 1.1.27). Расул, 9 дек 2026:
/// «добавь возможность переносить долг из одного человека в другого или
/// вообще отмена привязки долга».

Map<String, dynamic> _json({
  String id = 'd1',
  String? debtorId = 'u9',
  bool? linked,
  String name = 'Waiter',
  String kind = 'STAFF',
  List<Map<String, dynamic>> history = const [],
}) => {
  'id': id,
  'orderId': 'o-$id',
  'orderNumber': 12,
  'debtorKind': kind,
  'debtorId': debtorId,
  if (linked != null) 'linked': linked,
  'debtorName': name,
  'debtorPhone': null,
  'amount': '20.00',
  'repaidAmount': '5.00',
  'remaining': '15.00',
  'createdAt': '2026-12-09T10:00:00.000Z',
  'closedAt': null,
  'payments': const [],
  'history': history,
};

class _FakeApi extends DebtsApiService {
  _FakeApi(this.debts) : super(authService: null);

  final List<Debt> debts;
  final List<Map<String, Object?>> calls = [];

  @override
  Future<({double totalOwed, List<Debt> debts})> list({
    String status = 'open',
    String? debtorKind,
    String? query,
  }) async => (totalOwed: 30.0, debts: debts);

  @override
  Future<({List<Debtor> customers, List<Debtor> staff})> debtors({
    String? query,
  }) async => (
    customers: const [Debtor(id: 'c1', name: 'Мерген', phone: '+99365')],
    staff: const [
      Debtor(id: 'u9', name: 'Waiter'),
      Debtor(id: 'u8', name: 'Aýna'),
    ],
  );

  @override
  Future<Debt> transfer({
    required String debtId,
    required String debtorKind,
    String? debtorId,
    String? newCustomerName,
    String? newCustomerPhone,
    required String reason,
  }) async {
    calls.add({
      'call': 'transfer',
      'debtId': debtId,
      'debtorKind': debtorKind,
      'debtorId': debtorId,
      'reason': reason,
    });
    return debts.first;
  }

  @override
  Future<Debt> unlink({required String debtId, required String reason}) async {
    calls.add({'call': 'unlink', 'debtId': debtId, 'reason': reason});
    return debts.first;
  }
}

Widget _app(Widget child) {
  LanguageProvider.instance.setLanguage('ru');
  return ChangeNotifierProvider<LanguageProvider>.value(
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
      home: Scaffold(body: child),
    ),
  );
}

void _bigScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('модель', () {
    test('отвязанный долг: linked false, без должника; история читается', () {
      final d = Debt.fromJson(
        _json(
          debtorId: null,
          linked: false,
          name: '',
          history: [
            {
              'action': 'debt.unlinked',
              'at': '2026-12-09T11:00:00.000Z',
              'actorName': 'Rasul',
              'from': {'kind': 'STAFF', 'id': 'u9', 'name': 'Waiter'},
              'to': null,
              'reason': 'не его',
            },
          ],
        ),
      );
      expect(d.linked, isFalse);
      expect(d.isStaff, isFalse);
      expect(d.debtorId, isNull);
      expect(d.history.single.from?.name, 'Waiter');
      expect(d.history.single.to, isNull);
      expect(d.history.single.reason, 'не его');
    });

    test('бокс до 1.1.27 не шлёт linked и debtorId — долг на человеке', () {
      final old = Map<String, dynamic>.from(_json())
        ..remove('debtorId')
        ..remove('history');
      final d = Debt.fromJson(old);
      expect(d.linked, isTrue);
      expect(d.history, isEmpty);
      // 1.1.27 без linked, но с debtorId: null — отвязан.
      expect(Debt.fromJson(_json(debtorId: null)).linked, isFalse);
    });

    test(
      'старый бокс: 404 «Cannot POST» — «обновите бокс», а не «не найдено»',
      () {
        DioException e(String message) => DioException(
          requestOptions: RequestOptions(path: '/debts/d1/transfer'),
          response: Response(
            requestOptions: RequestOptions(path: '/debts/d1/transfer'),
            statusCode: 404,
            data: {'message': message, 'statusCode': 404},
          ),
        );
        expect(
          DebtMoveNotOnBox.matches(e('Cannot POST /debts/d1/transfer')),
          isTrue,
        );
        expect(DebtMoveNotOnBox.matches(e('Debt not found')), isFalse);
      },
    );

    test('строка истории: с кого на кого, причина, кто', () {
      final l10n = lookupAppLocalizations(const Locale('ru'));
      final row = DebtHistoryRow.fromJson({
        'action': 'debt.transferred',
        'actorName': 'Rasul',
        'from': {'kind': 'STAFF', 'id': 'u9', 'name': 'Waiter'},
        'to': {'kind': 'CUSTOMER', 'id': 'c1', 'name': 'Мерген'},
        'reason': 'его заказ',
      });
      expect(
        debtHistoryLine(row, l10n),
        'Перенесён: Waiter – Мерген · его заказ · Rasul',
      );
      final unlinked = DebtHistoryRow.fromJson({
        'action': 'debt.unlinked',
        'from': {'kind': 'STAFF', 'id': 'u9', 'name': 'Waiter'},
        'to': null,
      });
      expect(debtHistoryLine(unlinked, l10n), 'Отвязан: Waiter – Без привязки');
    });
  });

  group('экран «Долги»', () {
    testWidgets(
      'с правом: «Перенести» и «Отвязать», у отвязанного — «Привязать»',
      (tester) async {
        _bigScreen(tester);
        final api = _FakeApi([
          Debt.fromJson(_json()),
          Debt.fromJson(
            _json(id: 'd2', debtorId: null, linked: false, name: ''),
          ),
        ]);
        await tester.pumpWidget(_app(DebtsTabScreen(api: api, canMove: true)));
        await tester.pumpAndSettle();
        // Сам собой долг не выбирается: плиток нет, пока не коснулись строки.
        expect(find.text('Перенести'), findsNothing);
        expect(find.text('Отвязать'), findsNothing);
        await tester.tap(find.byKey(const ValueKey('debt-row-d1')));
        await tester.pumpAndSettle();
        // Действия — плитками справа, над выбранным долгом.
        expect(find.text('Перенести'), findsOneWidget);
        expect(find.text('Отвязать'), findsOneWidget);
        expect(find.text('Привязать'), findsNothing);
        // Фильтр и строка отвязанного долга.
        expect(find.text('Без привязки'), findsNWidgets(2));

        // Выбрали отвязанный: его можно привязать, а отвязывать не от кого.
        await tester.tap(find.text('Без привязки').last);
        await tester.pumpAndSettle();
        expect(find.text('Привязать'), findsOneWidget);
        expect(find.text('Перенести'), findsNothing);
        expect(find.text('Отвязать'), findsNothing);
      },
    );

    testWidgets('без orders.debt кнопок нет, оплата есть', (tester) async {
      _bigScreen(tester);
      final api = _FakeApi([Debt.fromJson(_json())]);
      await tester.pumpWidget(_app(DebtsTabScreen(api: api, canMove: false)));
      await tester.pumpAndSettle();
      // Пока долг не выбран, принимать нечего.
      expect(find.textContaining('Принять'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('debt-row-d1')));
      await tester.pumpAndSettle();
      expect(find.text('Перенести'), findsNothing);
      expect(find.text('Отвязать'), findsNothing);
      // Оплата — панелью справа: «Принять 15.00 m».
      expect(find.text('Принять 15.00 m'), findsOneWidget);
    });

    testWidgets(
      '«Отвязать» без причины не отправить; с причиной — уходит боксу',
      (tester) async {
        _bigScreen(tester);
        final api = _FakeApi([Debt.fromJson(_json())]);
        await tester.pumpWidget(_app(DebtsTabScreen(api: api, canMove: true)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('debt-row-d1')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Отвязать'));
        await tester.pumpAndSettle();
        expect(find.text('Отвязать долг'), findsOneWidget);
        // Кнопка внизу листа — последняя «Отвязать».
        await tester.tap(find.text('Отвязать').last);
        await tester.pump();
        expect(api.calls, isEmpty);

        await tester.enterText(find.byType(TextField).last, 'не его заказ');
        await tester.pump();
        await tester.tap(find.text('Отвязать').last);
        await tester.pumpAndSettle();
        expect(api.calls.single, {
          'call': 'unlink',
          'debtId': 'd1',
          'reason': 'не его заказ',
        });
      },
    );
  });

  group('лист «Перенести долг»', () {
    testWidgets('нынешнего должника нет в списке; без причины не перенести', (
      tester,
    ) async {
      _bigScreen(tester);
      final debt = Debt.fromJson(_json());
      final api = _FakeApi([debt]);
      await tester.pumpWidget(
        _app(
          DebtCloseSheet(
            orderId: debt.orderId,
            orderLabel: '#12 · Waiter',
            amount: debt.remaining,
            transfer: debt,
            api: api,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Перенести долг'), findsOneWidget);

      // Сотрудники: Waiter — тот, на ком долг, его не предлагаем.
      await tester.tap(find.text('Сотрудники'));
      await tester.pumpAndSettle();
      expect(find.text('Waiter'), findsNothing);
      expect(find.text('Aýna'), findsOneWidget);

      await tester.tap(find.text('Aýna'));
      await tester.pump();
      await tester.tap(find.text('Перенести 15.00 m'));
      await tester.pump();
      expect(api.calls, isEmpty);

      await tester.enterText(
        find.byType(TextField).last,
        'вычесть из зарплаты',
      );
      await tester.pump();
      await tester.tap(find.text('Перенести 15.00 m'));
      await tester.pumpAndSettle();
      expect(api.calls.single, {
        'call': 'transfer',
        'debtId': 'd1',
        'debtorKind': 'STAFF',
        'debtorId': 'u8',
        'reason': 'вычесть из зарплаты',
      });
    });
  });
}

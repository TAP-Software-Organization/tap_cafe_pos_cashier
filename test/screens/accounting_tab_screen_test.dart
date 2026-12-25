import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/screens/accounting/accounting_kit.dart';
import 'package:tap_console/screens/accounting/accounting_tab_screen.dart';
import 'package:tap_console/services/accounting_api_service.dart';

import '../support/accounting_fake_box.dart';

void main() {
  group('«Бухгалтерия» on the till', () {
    testWidgets('opens on the month\'s expenses and asks the box for it', (
      tester,
    ) async {
      final box = await pumpAccounting(tester);
      final ask = box.calls.firstWhere((c) => c.$2 == '/accounting/expenses');
      expect(ask.$3, {'from': '2026-12', 'to': '2026-12'});
      expect(find.text('12.2026'), findsOneWidget);
      expect(find.text('Аренда зала'), findsOneWidget);
      expect(find.text('Моющее'), findsOneWidget);
      expect(find.textContaining('9580.00'), findsWidgets);
    });

    testWidgets('a payout\'s expense is locked, the others can be changed', (
      tester,
    ) async {
      await pumpAccounting(tester);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsNWidgets(2));
      expect(find.byKey(const ValueKey('acc-add-expense')), findsOneWidget);
    });

    testWidgets('without accounting.manage it only reads', (tester) async {
      await pumpAccounting(tester, canManage: false);
      expect(find.byKey(const ValueKey('acc-add-expense')), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
    });

    testWidgets('the month arrows ask for the month before', (tester) async {
      final box = await pumpAccounting(tester);
      await tester.tap(find.byKey(const ValueKey('acc-month-prev')));
      await tester.pumpAndSettle();
      expect(find.text('11.2026'), findsOneWidget);
      final asks = box.calls.where((c) => c.$2 == '/accounting/expenses');
      expect(asks.last.$3['from'], '2026-11');
    });

    testWidgets(
      'a new expense goes with the till\'s own id and the box\'s keys',
      (tester) async {
        final box = await pumpAccounting(tester);
        await tester.tap(find.byKey(const ValueKey('acc-add-expense')));
        await tester.pumpAndSettle();
        // Форма — во весь экран: статья выбирается плиткой.
        await tester.tap(find.byKey(const ValueKey('acc-choice-$catOther')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('acc-expense-amount')),
            matching: find.byType(EditableText),
          ),
          '125,5',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('acc-expense-save')));
        await tester.pumpAndSettle();

        final post = box.writes().single;
        expect(post.$1, 'POST');
        expect(post.$2, '/accounting/expenses');
        final body = post.$4!;
        expect(body.keys.toSet(), {
          'id',
          'categoryId',
          'amount',
          'paidOn',
          'comment',
        });
        expect(body['categoryId'], catOther);
        expect(body['amount'], 125.5);
        expect(body['paidOn'], '2026-12-09');
        expect(body['id'], matches(RegExp(r'^[0-9a-f-]{36}$')));
      },
    );

    testWidgets('a box before 1.1.26 says to update the box', (tester) async {
      await pumpAccounting(tester, box: AccFakeBox(tooOld: true));
      expect(find.text('Обновите бокс до 1.1.26'), findsOneWidget);
      expect(find.textContaining('Cannot'), findsNothing);
    });

    testWidgets('every tab draws the box\'s JSON without an error', (
      tester,
    ) async {
      for (final s in AccSection.values) {
        await pumpAccounting(tester, section: s);
        expect(tester.takeException(), isNull, reason: '$s');
        expect(find.byType(AccProblem), findsNothing, reason: '$s');
      }
    });

    testWidgets('profit: the box\'s totals and categories by name', (
      tester,
    ) async {
      final box = await pumpAccounting(tester, section: AccSection.profit);
      final ask = box.calls.firstWhere((c) => c.$2 == '/accounting/profit');
      expect(ask.$3, {
        'groupBy': 'day',
        'from': '2026-12-01',
        'to': '2026-12-09',
      });
      // 25 000 − 9 200 − 9 580 − 20
      expect(find.textContaining('6200.00'), findsWidgets);
      expect(find.text('Аренда'), findsWidgets);
      expect(find.textContaining('2 проданных'), findsOneWidget);
    });

    testWidgets(
      'payroll: left to pay, and a payout with the month and person',
      (tester) async {
        final box = await pumpAccounting(tester, section: AccSection.payroll);
        expect(find.text('Аманов Мерет'), findsWidgets);
        expect(find.textContaining('1700.00'), findsWidgets);
        // Никто не выбран, пока строки не коснулись: «Выплатить» молчит.
        await tester.tap(find.text('Выплатить'), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('acc-entry-save')), findsNothing);
        await tester.tap(find.text('Аманов Мерет').first);
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Выплатить'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('acc-entry-save')));
        await tester.pumpAndSettle();
        final post = box.writes().single;
        expect(post.$2, '/accounting/payroll/entries');
        expect(post.$4!['kind'], 'PAYOUT');
        expect(post.$4!['month'], '2026-12');
        expect(post.$4!['amount'], 1700);
        expect(post.$4!['date'], '2026-12-09');
        expect(post.$4!['userId'], '0f000000-0000-4000-8000-000000000001');
      },
    );

    testWidgets('a bonus waits for a reason', (tester) async {
      final box = await pumpAccounting(tester, section: AccSection.payroll);
      await tester.tap(find.text('Аманов Мерет').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Премия').first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('acc-entry-amount')),
          matching: find.byType(EditableText),
        ),
        '100',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('acc-entry-save')));
      await tester.pumpAndSettle();
      expect(box.writes(), isEmpty);
    });

    testWidgets('categories are read-only, kept in the cabinet', (
      tester,
    ) async {
      await pumpAccounting(tester, section: AccSection.categories);
      expect(find.textContaining('ведёт владелец в кабинете'), findsOneWidget);
      // Метка стоит у статьи в списке и ещё раз — в пояснении справа.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('acc-categories-list')),
          matching: find.text('Делится на дни месяца'),
        ),
        findsOneWidget,
      );
      expect(find.text('Только просмотр'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsNothing);
    });
  });

  group('helpers', () {
    test('dates and months as typed at the till', () {
      expect(accParseDay('09.12.2026'), '2026-12-09');
      expect(accParseDay('31.02.2026'), isNull);
      expect(accParseMonth('3.2027'), '2027-03');
      expect(accParseMonth('13.2027'), isNull);
      expect(accParseAmount('1 250,75'), 1250.75);
      expect(accParseAmount('0'), isNull);
    });

    test('the body keeps to the keys the box knows', () {
      final b = expenseBody(
        categoryId: catOther,
        amount: 10.005,
        paidOn: '2026-12-09',
        comment: '  ',
      );
      expect(b, {
        'categoryId': catOther,
        'amount': 10.01,
        'paidOn': '2026-12-09',
        'comment': null,
      });
    });

    test(
      'accounting.view or .manage opens the section; only .manage writes',
      () {
        AuthUser user(List<String> perms) => AuthUser.fromJson({
          'id': 'u',
          'phone': '+99361000000',
          'username': 'u',
          'roleId': 'r',
          'roleName': 'ADMIN',
          'branchId': 'b1',
          'permissions': perms,
        });
        expect(user([AppPermissions.accountingView]).canSeeAccounting, isTrue);
        expect(
          user([AppPermissions.accountingView]).canManageAccounting,
          isFalse,
        );
        expect(
          user([AppPermissions.accountingManage]).canSeeAccounting,
          isTrue,
        );
        expect(
          user([AppPermissions.accountingManage]).canManageAccounting,
          isTrue,
        );
        expect(
          user([AppPermissions.accountingTillCash]).canSeeAccounting,
          isFalse,
        );
      },
    );
  });
}

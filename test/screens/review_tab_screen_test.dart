import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/review_tab_screen.dart';
import 'package:tap_console/services/review_api_service.dart';
import 'package:tap_console/utils/api_error_message.dart';

/// A box with a review queue in memory: marks take items out of «open».
class FakeReviewBox extends ReviewApiService {
  FakeReviewBox(this.items, {this.tooOld = false});

  final List<Map<String, dynamic>> items;
  final bool tooOld;
  final marks = <(String, String, String?)>[];
  final asked = <(String, DateTime?)>[];

  @override
  Future<ReviewPage> list({
    String filter = 'open',
    DateTime? from,
    DateTime? to,
  }) async {
    asked.add((filter, from));
    if (tooOld) throw const BoxTooOld('Failed to load the review list');
    final all = items.map((m) {
      final last = marks.where((x) => x.$1 == m['key']).lastOrNull;
      return ReviewItem.fromJson({
        ...m,
        if (last != null)
          'review': {
            'status': last.$2,
            'note': last.$3,
            'by': 'Owner',
            'at': '2026-12-08T12:00:00Z',
          },
      });
    }).toList();
    bool keep(ReviewItem i) => switch (filter) {
      'open' => i.review == null,
      'question' => i.review?.isQuestion ?? false,
      'checked' => i.review != null && !i.review!.isQuestion,
      _ => true,
    };
    return ReviewPage(
      items: all.where(keep).toList(),
      open: all.where((i) => i.review == null).length,
      total: all.length,
    );
  }

  @override
  Future<void> mark(
    ReviewItem item, {
    required String status,
    String? note,
  }) async {
    marks.add((item.key, status, note));
  }
}

const _discount = {
  'key': 'discount:11111111-1111-1111-1111-111111111111',
  'kind': 'DISCOUNT',
  'orderId': '22222222-2222-2222-2222-222222222222',
  'orderNumber': 14,
  'orderType': 'DINE_IN',
  'at': '2026-12-08T09:30:00Z',
  'who': 'Aýna',
  'amount': '20.00',
  'extra': {'name': 'Персонал −20%'},
};
const _unpaid = {
  'key': 'unpaid:33333333-3333-3333-3333-333333333333',
  'kind': 'UNPAID_CLOSE',
  'orderNumber': 15,
  'orderType': 'STAFF',
  'at': '2026-12-08T10:00:00Z',
  'who': null,
  'amount': 60,
  'extra': {'onTab': true, 'debtor': 'Merdan'},
};
const _future = {
  'key': 'thing:44444444-4444-4444-4444-444444444444',
  'kind': 'SOMETHING_NEW',
  'at': '2026-12-08T10:00:00Z',
  'amount': 1,
};

Future<void> pump(WidgetTester tester, FakeReviewBox box) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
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
          body: ReviewTabScreen(api: box, now: () => DateTime(2026, 12, 8, 15)),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('only those who see the reports see «На проверке»', () {
    AuthUser user(List<String> p) => AuthUser(
      id: 'u1',
      phone: '+99312000001',
      username: 'x',
      roleId: 'r1',
      roleName: 'X',
      branchId: 'b1',
      mustChangePin: false,
      permissions: p,
    );
    expect(user([AppPermissions.ordersCancel]).canViewReports, isFalse);
    expect(user([AppPermissions.reportsView]).canViewReports, isTrue);
  });

  test('an item reads money as text and keeps an unknown kind', () {
    final i = ReviewItem.fromJson(_discount);
    expect(i.amount, 20);
    expect(i.number, 14);
    expect(ReviewItem.fromJson(_future).kind, 'SOMETHING_NEW');
  });

  testWidgets('shows what to check, labelled, and the last seven days', (
    tester,
  ) async {
    final box = FakeReviewBox([_discount, _unpaid, _future]);
    await pump(tester, box);

    expect(find.text('Скидка · #14'), findsOneWidget);
    expect(find.text('Персонал −20%'), findsOneWidget);
    expect(find.text('Закрыт без оплаты · #15'), findsOneWidget);
    expect(find.text('в долг: Merdan'), findsOneWidget);
    // A kind this till does not know yet is still shown, as the box named it.
    expect(find.text('SOMETHING_NEW'), findsOneWidget);
    expect(find.text('3 к проверке · 3 за период'), findsOneWidget);
    expect(box.asked.single.$2, DateTime(2026, 12, 2));
  });

  testWidgets(
    '«Проверено» takes it out; «Вопрос» asks for a note and is found under Вопросы',
    (tester) async {
      final box = FakeReviewBox([_discount, _unpaid]);
      await pump(tester, box);

      await tester.tap(
        find.byKey(ValueKey('review-check-${_discount['key']}')),
      );
      await tester.pumpAndSettle();
      expect(box.marks.single, (_discount['key'], 'CHECKED', null));
      expect(find.text('Скидка · #14'), findsNothing);

      await tester.tap(find.byKey(ValueKey('review-ask-${_unpaid['key']}')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('review-note')),
        'кто разрешил?',
      );
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(box.marks.last, (_unpaid['key'], 'QUESTION', 'кто разрешил?'));
      expect(find.text('Проверять нечего — всё чисто'), findsOneWidget);

      await tester.tap(find.text('Вопросы'));
      await tester.pumpAndSettle();
      expect(find.text('Закрыт без оплаты · #15'), findsOneWidget);
      expect(find.textContaining('кто разрешил?'), findsOneWidget);
    },
  );

  testWidgets('an older box says «update the box», not an error', (
    tester,
  ) async {
    await pump(tester, FakeReviewBox(const [], tooOld: true));
    expect(
      find.text('Обновите бокс до 1.1.15, чтобы увидеть этот список.'),
      findsOneWidget,
    );
  });
}

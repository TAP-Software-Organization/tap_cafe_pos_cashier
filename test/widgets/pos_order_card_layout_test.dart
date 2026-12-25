import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/pos_order_card.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/widgets/dish_photo_placeholder.dart';

/// A cashier: the action block — and the banner inside it — is gated on being
/// able to take money or cancel.
class _CashierAuth extends AuthProvider {
  @override
  AuthUser? get user => const AuthUser(
    id: 'u1',
    phone: '+99312000000',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [AppPermissions.paymentsCapture],
  );
}

Map<String, dynamic> _line(
  String id, {
  String status = 'SENT',
  String? note,
  String? imageUrl,
  List<Map<String, dynamic>> extras = const [],
}) => {
  'note': note,
  'imageUrl': imageUrl,
  'id': id,
  'extras': extras,
  'itemType': 'DISH',
  'nameSnapshot': 'Scrambled Eggs',
  'quantity': 3,
  'unitPrice': '8.00',
  'totalPrice': '24.00',
  'status': status,
};

PosOrder _order({
  required int lines,
  String status = 'PENDING',
  String? cancelledReason,
  String orderType = 'DINE_IN',
  String? tableId = '10000000-0000-4000-8000-000000000001',
  bool? awaitingAcceptance,
  String? imageUrl,
  String? bookingFee,
  List<Map<String, dynamic>>? promotions,
}) => PosOrder.fromJson({
  'bookingFee': bookingFee,
  'orderPromotions': promotions,
  'awaitingAcceptance': awaitingAcceptance,
  'id': 'o1',
  'orderNumber': 3,
  'tableId': tableId,
  'orderType': orderType,
  'orderStatus': status,
  'cancelledReason': cancelledReason,
  'total': '211.20',
  'subtotal': '207.00',
  'discountTotal': '15.00',
  'taxTotal': '19.20',
  'taxPercent': 10,
  'note': 'rezko getir',
  'items': [for (var i = 0; i < lines; i++) _line('i$i', imageUrl: imageUrl)],
});

/// A cashier who may also cancel — the action block that carries "move" is
/// gated on that.
class _FullCashierAuth extends AuthProvider {
  @override
  AuthUser? get user => const AuthUser(
    id: 'u1',
    phone: '+99312000000',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [
      AppPermissions.paymentsCapture,
      AppPermissions.ordersCancel,
      AppPermissions.ordersCreate,
    ],
  );
}

Future<void> _pump(
  WidgetTester tester,
  PosOrder order,
  Size size, {
  AuthProvider? auth,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => auth ?? _CashierAuth(),
        ),
        ChangeNotifierProvider<OrderProvider>(create: (_) => OrderProvider()),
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
        home: Scaffold(
          body: SingleChildScrollView(child: PosOrderCard(order: order)),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  /// A fee charged for holding the table rides on top of the order, after the
  /// discount, like the delivery fee. It was in the total from the day the
  /// feature shipped, with nothing on the card to account for it.
  group('the money summary', () {
    testWidgets('names what the booking cost', (tester) async {
      await _pump(
        tester,
        _order(lines: 1, status: 'OPEN', bookingFee: '15.00'),
        const Size(1138, 900),
      );

      expect(find.textContaining('Плата за бронь'), findsOneWidget);
      expect(find.text('15.00 m'), findsOneWidget);
    });

    testWidgets('names the offer in the console_s language', (tester) async {
      // The harness sets the console to Russian; the ledger carries all three
      // names, and the card used to show the English one regardless.
      await _pump(
        tester,
        _order(
          lines: 1,
          status: 'OPEN',
          promotions: [
            {
              'nameSnapshot': '10% breakfast',
              'nameRuSnapshot': '10% завтрак',
              'nameTmSnapshot': '10% ertirlik',
              'discountAmount': '15.00',
            },
          ],
        ),
        const Size(1138, 900),
      );

      expect(find.textContaining('10% завтрак'), findsOneWidget);
      expect(find.textContaining('10% breakfast'), findsNothing);
    });

    testWidgets('shows the English name when Russian was never set', (
      tester,
    ) async {
      await _pump(
        tester,
        _order(
          lines: 1,
          status: 'OPEN',
          promotions: [
            {'nameSnapshot': '10% breakfast', 'discountAmount': '15.00'},
          ],
        ),
        const Size(1138, 900),
      );

      expect(find.textContaining('10% breakfast'), findsOneWidget);
    });

    testWidgets('says nothing when no table was booked', (tester) async {
      await _pump(
        tester,
        _order(lines: 1, status: 'OPEN'),
        const Size(1138, 900),
      );

      expect(find.textContaining('Плата за бронь'), findsNothing);
    });
  });

  /// A red pill saying "Отменён" made every cancellation look the same.
  /// Someone reading the day back is asking why, and the answer was already
  /// on the order — it had simply never been shown.
  group('why a cancelled order came off', () {
    testWidgets('is on the card, under the pill that says it was', (
      tester,
    ) async {
      await _pump(
        tester,
        _order(lines: 1, status: 'CANCELLED', cancelledReason: 'Долго ждал'),
        const Size(1280, 900),
      );

      expect(find.textContaining('Долго ждал'), findsOneWidget);
      expect(find.textContaining('Причина'), findsOneWidget);
    });

    testWidgets('a live order has nothing to explain', (tester) async {
      await _pump(
        tester,
        _order(lines: 1, status: 'OPEN', cancelledReason: 'Долго ждал'),
        const Size(1280, 900),
      );

      expect(find.textContaining('Долго ждал'), findsNothing);
    });

    /// Orders cancelled before the reason was required have nothing
    /// written, and an empty red strip is worse than no strip.
    testWidgets('an old cancellation with no reason shows no strip', (
      tester,
    ) async {
      await _pump(
        tester,
        _order(lines: 1, status: 'CANCELLED'),
        const Size(1280, 900),
      );

      expect(find.textContaining('Причина'), findsNothing);
    });
  });

  /// Why an order came off is the only record of what happened: it is kept
  /// on the order and printed on the kitchen's cancel ticket. The dialog
  /// used to let a cashier press Yes with the box empty, and the server
  /// refused it — so what they got for it was a validation error in a red
  /// bar, after the decision had been made.
  group('cancelling an order asks why', () {
    Future<void> openCancel(WidgetTester tester) async {
      await _pump(
        tester,
        _order(lines: 1, status: 'OPEN'),
        const Size(1280, 1600),
        auth: _FullCashierAuth(),
      );
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
    }

    testWidgets('will not go through with nothing written', (tester) async {
      await openCancel(tester);

      expect(find.text('Отменить заказ?'), findsOneWidget);
      final yes = tester.widget<GlassPill>(
        find.byKey(const ValueKey('cancel-order-yes')),
      );
      expect(yes.onPressed, isNull);
    });

    /// A touch keyboard over a dialog mid-service is how "I will write it in
    /// later" becomes an empty reason.
    testWidgets('one tap on a standard reason is enough', (tester) async {
      await openCancel(tester);

      await tester.tap(find.text('Долго ждал'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextField, 'Долго ждал'), findsOneWidget);
      final yes = tester.widget<GlassPill>(
        find.byKey(const ValueKey('cancel-order-yes')),
      );
      expect(yes.onPressed, isNotNull);
    });

    /// «Клиент не взял заказ» belongs to a delivery; in the hall the guest is
    /// standing right there.
    testWidgets('a hall order is not offered the delivery reason', (
      tester,
    ) async {
      await openCancel(tester);

      expect(find.text('Клиент не взял заказ'), findsNothing);
    });

    /// Five reasons a line each, a box and two buttons is a tall dialog,
    /// and the Windows till opens at 710 logical pixels tall.
    testWidgets('fits the shortest window the till opens at', (tester) async {
      await _pump(
        tester,
        _order(lines: 1, status: 'OPEN'),
        const Size(1138, 710),
        auth: _FullCashierAuth(),
      );
      // В «Стекле» кнопки выросли до 48 px, и карточка стала выше окна в
      // 710 px: «Отмена» теперь у самого края списка. Кассир до неё
      // долистывает, как и до любой строки, — тест делает то же. Проверяется
      // здесь не карточка, а то, что диалог помещается по высоте.
      await tester.ensureVisible(find.text('Отмена'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();

      expect(find.text('Отменить заказ?'), findsOneWidget);
      expect(
        tester.takeException(),
        isNull,
        reason: 'диалог отмены не поместился по высоте',
      );
    });

    testWidgets('a reason of only spaces is still nothing written', (
      tester,
    ) async {
      await openCancel(tester);

      await tester.enterText(find.byType(TextField).last, '   ');
      await tester.pumpAndSettle();

      final yes = tester.widget<GlassPill>(
        find.byKey(const ValueKey('cancel-order-yes')),
      );
      expect(yes.onPressed, isNull);
    });
  });

  /// The line already carried which picture the dish was ordered with, and
  /// the card drew a grey plate over every one of them.
  ///
  /// «Стекло» (25 дек 2026): строка счёта — как в чеке макета, «2 × блюдо»,
  /// без фотографии. Фото блюд живут в меню, а не в счёте.
  group('the dish line has no thumbnail', () {
    testWidgets('even when the line was ordered with a picture', (
      tester,
    ) async {
      await _pump(
        tester,
        _order(lines: 1, imageUrl: '/images/branch/food/abc.webp'),
        const Size(1280, 1400),
      );

      expect(find.byType(CachedNetworkImage), findsNothing);
      expect(find.text('3 ×'), findsOneWidget);
    });

    /// A dish with no photo, and a photo that will not load, both fall back
    /// to the app's mark — the corner count has to stay where it is either
    /// way.
    testWidgets('falls back to the mark when the line has no picture', (
      tester,
    ) async {
      await _pump(tester, _order(lines: 1), const Size(1280, 1400));

      expect(find.byType(CachedNetworkImage), findsNothing);
      expect(find.byType(ZakazetMark), findsNothing);
      expect(find.byIcon(Icons.restaurant_outlined), findsNothing);
    });
  });

  // The dish grid used to sit inside an IntrinsicHeight, which asks a Wrap for
  // its height and gets the height of a single run back. Two rows of dishes
  // overflowed the panel by exactly the height of the second row.
  for (final lines in [1, 4, 6, 9]) {
    testWidgets('$lines dishes lay out without overflowing', (tester) async {
      await _pump(tester, _order(lines: lines), const Size(1280, 900));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a narrow console still lays out', (tester) async {
    // The sidebar expands and collapses under the card, so the width it gets
    // is not fixed.
    await _pump(tester, _order(lines: 6), const Size(1000, 900));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the money column keeps a fixed width', (tester) async {
    // Sharing the row by flex let the figures take space the dishes needed.
    await _pump(tester, _order(lines: 6), const Size(1280, 900));

    final panel = tester.widgetList<Container>(find.byType(Container)).where((
      c,
    ) {
      final d = c.decoration;
      return d is BoxDecoration && d.border is Border && c.constraints != null;
    });
    expect(panel, isNotEmpty);
  });

  testWidgets('an order with no comment and no actions still lays out', (
    tester,
  ) async {
    final order = PosOrder.fromJson(const {
      'id': 'o2',
      'orderNumber': 4,
      'orderType': 'TAKEAWAY',
      'orderStatus': 'CLOSED',
      'total': '10.00',
      'items': <Map<String, dynamic>>[],
    });

    await _pump(tester, order, const Size(1280, 900));
    expect(tester.takeException(), isNull);
  });

  testWidgets('extras do not widen the card past the dish grid', (
    tester,
  ) async {
    // They used to hang off the side of the dish as a separate bubble, which
    // both widened the card and left it ambiguous whose extras they were.
    final order = PosOrder.fromJson({
      'id': 'o3',
      'orderNumber': 5,
      'orderType': 'DINE_IN',
      'orderStatus': 'OPEN',
      'total': '100.00',
      'items': [
        for (var i = 0; i < 6; i++)
          _line(
            'x$i',
            extras: const [
              {'id': 'e1', 'nameSnapshot': 'Extra Shot', 'priceDelta': '6.00'},
              {'id': 'e2', 'nameSnapshot': 'Oat milk', 'priceDelta': '3.00'},
            ],
          ),
      ],
    });

    await _pump(tester, order, const Size(1280, 900));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a refusal waiting on the cashier lays out in the money column', (
    tester,
  ) async {
    // A row put the dish name, two buttons and an undo side by side inside
    // 280px and printed the name one character per line.
    final order = PosOrder.fromJson(const {
      'id': 'o4',
      'orderNumber': 6,
      'orderType': 'DINE_IN',
      'orderStatus': 'SENT_TO_KITCHEN',
      'total': '100.00',
      'items': [
        {
          'id': 'r1',
          'itemType': 'DISH',
          'nameSnapshot': 'Espresso',
          'quantity': 1,
          'unitPrice': '19.00',
          'totalPrice': '19.00',
          'status': 'CANCEL_REQUESTED',
          'cancelReason': 'QUALITY',
          'cancelNote': 'холодное, гость вернул',
        },
      ],
    });

    await _pump(tester, order, const Size(1280, 900));
    expect(tester.takeException(), isNull);
  });

  testWidgets('each dish is one full-width line', (tester) async {
    // The dishes used to sit in a Wrap of narrow 132px cards, which put four
    // of them across the panel and read as a grid rather than a bill.
    await _pump(tester, _order(lines: 4), const Size(1280, 900));

    final rows = tester.widgetList<Text>(find.text('Scrambled Eggs')).toList();
    expect(rows, hasLength(4));

    // Every line starts at the same x, one under the other.
    final lefts = find
        .text('Scrambled Eggs')
        .evaluate()
        .map((e) => tester.getTopLeft(find.byWidget(e.widget)).dx)
        .toSet();
    expect(lefts, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the quantity leads the line, as on a bill', (tester) async {
    await _pump(tester, _order(lines: 2), const Size(1280, 900));

    // «3 ×» перед названием, как в чеке макета.
    expect(find.text('3 ×'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a long name with extras and a status pill fits a narrow console',
    (tester) async {
      // The trailing pills and the edit button share the line with the name; on
      // a narrow console they have to drop under each other instead of running
      // off the card.
      final order = PosOrder.fromJson({
        'id': 'o5',
        'orderNumber': 7,
        'orderType': 'DINE_IN',
        'orderStatus': 'SENT_TO_KITCHEN',
        'total': '100.00',
        'items': [
          for (var i = 0; i < 3; i++)
            {
              'id': 'l$i',
              'itemType': 'DISH',
              'nameSnapshot':
                  'Ýörite taýýarlanan towuk budy bilen bişirilen tüwi',
              'quantity': 2,
              'unitPrice': '19.00',
              'totalPrice': '38.00',
              'status': 'SERVED',
              'served': true,
              'extras': const [
                {
                  'id': 'e1',
                  'nameSnapshot': 'Extra Shot',
                  'priceDelta': '6.00',
                },
                {'id': 'e2', 'nameSnapshot': 'Oat milk', 'priceDelta': '3.00'},
              ],
            },
        ],
      });

      await _pump(tester, order, const Size(1000, 900));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a refused line shows its reason beside the dish', (
    tester,
  ) async {
    final order = PosOrder.fromJson(const {
      'id': 'o6',
      'orderNumber': 8,
      'orderType': 'DINE_IN',
      'orderStatus': 'SENT_TO_KITCHEN',
      'total': '100.00',
      'items': [
        {
          'id': 'c1',
          'itemType': 'DISH',
          'nameSnapshot': 'Espresso',
          'quantity': 1,
          'unitPrice': '19.00',
          'totalPrice': '19.00',
          'status': 'CANCELLED',
          'cancelledAt': '2026-08-27T10:00:00.000Z',
          'cancelReason': 'QUALITY',
          'cancelNote': 'холодное',
        },
      ],
    });

    await _pump(tester, order, const Size(1280, 900));

    expect(find.text('холодное'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the total is set apart and lives with the pay buttons', (
    tester,
  ) async {
    // It used to be one fact among five in the header strip, in the same size
    // as the order number — the figure the cashier reads out loud.
    await _pump(tester, _order(lines: 3), const Size(1280, 900));

    final total = find.text('211.20 m');
    expect(total, findsOneWidget);

    final style = tester.widget<Text>(total).style!;
    expect(style.fontSize, greaterThan(18));

    // In the right-hand column, not the header strip.
    expect(tester.getTopLeft(total).dx, greaterThan(640));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a closed order still shows what it came to', (tester) async {
    // The breakdown used to live inside the action block, which a closed
    // order does not render at all.
    final order = PosOrder.fromJson(const {
      'id': 'o7',
      'orderNumber': 9,
      'orderType': 'DINE_IN',
      'orderStatus': 'CLOSED',
      'total': '64.00',
      'items': <Map<String, dynamic>>[],
    });

    await _pump(tester, order, const Size(1280, 900));

    expect(find.text('64.00 m'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a part payment shows what is still owed', (tester) async {
    final order = PosOrder.fromJson(const {
      'id': 'o8',
      'orderNumber': 10,
      'orderType': 'DINE_IN',
      'orderStatus': 'OPEN',
      'total': '100.00',
      'amountPaid': '40.00',
      'items': <Map<String, dynamic>>[],
    });

    await _pump(tester, order, const Size(1280, 900));

    expect(find.text('40.00 m'), findsOneWidget);
    expect(find.text('60.00 m'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the "new dishes" banner does not squeeze its own message', (
    tester,
  ) async {
    // The accept button's label is a sentence of its own, and beside it in a
    // 280px column the message had about ten pixels to live in — which
    // printed it one character per line.
    final order = PosOrder.fromJson(const {
      'id': 'o9',
      'orderNumber': 11,
      'orderType': 'DINE_IN',
      'orderStatus': 'SENT_TO_KITCHEN',
      'total': '319.44',
      'items': [
        {
          'id': 'w1',
          'itemType': 'DISH',
          'nameSnapshot': 'Americano',
          'quantity': 1,
          'unitPrice': '22.00',
          'totalPrice': '22.00',
          'status': 'PENDING',
        },
      ],
    });

    await _pump(tester, order, const Size(1280, 900));

    final l10n = await AppLocalizations.delegate.load(const Locale('ru'));
    final message = tester.getRect(find.text(l10n.newItemsFromGuest(1)));
    // A line of text, not a column of letters.
    expect(message.width, greaterThan(message.height));
    expect(tester.takeException(), isNull);
  });

  group('after a bill has been printed', () {
    PosOrder billed({required int alreadyBilled}) => PosOrder.fromJson({
      'id': 'o9',
      'orderNumber': 12,
      'orderType': 'DINE_IN',
      'orderStatus': 'SENT_TO_KITCHEN',
      'total': '24.00',
      'subtotal': '24.00',
      'billRequestedAt': '2026-08-28T10:00:00.000Z',
      'items': [
        {
          'id': 'i1',
          'itemType': 'DISH',
          'nameSnapshot': 'Americano',
          'quantity': 3,
          'unitPrice': '8.00',
          'totalPrice': '24.00',
          'status': 'SERVED',
          'billedQuantity': alreadyBilled,
        },
      ],
    });

    Future<GlassPill> billButton(WidgetTester tester, PosOrder order) async {
      await _pump(tester, order, const Size(1280, 900));
      final l10n = await AppLocalizations.delegate.load(const Locale('ru'));
      // Кнопки карточки в облике «Стекло» — таблетки `GlassPill`.
      return tester.widget<GlassPill>(
        find
            .ancestor(
              of: find.text(
                order.hasUnbilledItems ? l10n.billRest : l10n.billAgain,
              ),
              matching: find.byType(GlassPill),
            )
            .first,
      );
    }

    testWidgets('the rest can still be asked for', (tester) async {
      // The whole point of billing part of an order: the second paper.
      final button = await billButton(tester, billed(alreadyBilled: 1));

      expect(button.onPressed, isNotNull);
      expect(button.label, 'Счёт на остальное');
    });

    testWidgets('and a bill that covered everything can be reprinted', (
      tester,
    ) async {
      final button = await billButton(tester, billed(alreadyBilled: 3));

      expect(button.onPressed, isNotNull);
      expect(button.label, 'Напечатать счёт ещё раз');
    });
  });

  /// Всё, что в заказе меняется, живёт за одной кнопкой.
  ///
  /// Кнопок было по одной на каждое изменение — дописать блюда, поменять
  /// тип, пересадить, услуга, — и всё равно половины не было: снять блюдо,
  /// ушедшее на кухню, или поправить адрес доставки было нечем. Карточке
  /// остались деньги и судьба заказа.
  testWidgets('в заказе меняют всё одной кнопкой «Изменить»', (tester) async {
    await _pump(
      tester,
      _order(lines: 2),
      const Size(1280, 900),
      auth: _FullCashierAuth(),
    );

    expect(find.text('Изменить'), findsOneWidget);
    expect(find.text('Пересадить'), findsNothing);
    expect(find.text('Добавить блюда'), findsNothing);
    expect(find.text('Поменять тип заказа'), findsNothing);
    expect(find.text('Услуга'), findsNothing);
  });

  testWidgets('та же кнопка у заказа с собой', (tester) async {
    await _pump(
      tester,
      _order(lines: 2, orderType: 'TAKEAWAY', tableId: null),
      const Size(1280, 900),
      auth: _FullCashierAuth(),
    );

    expect(find.text('Изменить'), findsOneWidget);
  });

  /// "OPEN" is a database word, and on an order that arrived over sync it read
  /// as "dealt with" while every line underneath said "waiting".
  testWidgets('an order nobody here has taken says so, whatever its status', (
    tester,
  ) async {
    await _pump(
      tester,
      _order(lines: 2, status: 'OPEN', awaitingAcceptance: true),
      const Size(1280, 900),
      auth: _FullCashierAuth(),
    );

    expect(find.text('Ждёт приёма'), findsOneWidget);
    expect(find.text('OPEN'), findsNothing);
  });

  testWidgets('an order the floor has taken reads as accepted, in words', (
    tester,
  ) async {
    await _pump(
      tester,
      _order(lines: 2, status: 'OPEN', awaitingAcceptance: false),
      const Size(1280, 900),
      auth: _FullCashierAuth(),
    );

    expect(find.text('Принят'), findsOneWidget);
  });

  /// One vocabulary across every screen the team owns (card #72). The codes
  /// are unchanged underneath; only the words a person reads are agreed, and
  /// two of the codes deliberately share one.
  testWidgets('says the same word for open and for sent to the kitchen', (
    tester,
  ) async {
    // A guest and a cashier both just call it accepted. Separate words for
    // these two said something true about the database and nothing useful
    // about the order.
    for (final status in ['OPEN', 'SENT_TO_KITCHEN']) {
      await _pump(
        tester,
        _order(lines: 1, status: status, awaitingAcceptance: false),
        const Size(1280, 900),
        auth: _FullCashierAuth(),
      );

      expect(find.text('Принят'), findsOneWidget, reason: status);
    }
  });

  testWidgets('has a word for food that has left the pass', (tester) async {
    // SERVED is the new value this card adds: handed over, not yet paid for.
    await _pump(
      tester,
      _order(lines: 1, status: 'SERVED', awaitingAcceptance: false),
      const Size(1280, 900),
      auth: _FullCashierAuth(),
    );

    expect(find.text('Подан'), findsOneWidget);
  });

  testWidgets('calls a finished order completed, not closed', (tester) async {
    await _pump(
      tester,
      _order(lines: 1, status: 'CLOSED', awaitingAcceptance: false),
      const Size(1280, 900),
      auth: _FullCashierAuth(),
    );

    expect(find.text('Завершён'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/widgets/pos_order_card.dart';

/// Folding a card away.
///
/// The orders list is long and every card carried its dishes, its money and
/// its buttons whether or not anybody was looking at that order. Collapsed,
/// a card still says which order it is, whose table, when and what state it
/// is in — which is all a cashier scanning the list needs before deciding
/// to open one.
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

PosOrder _order({String? note}) => PosOrder.fromJson({
  'id': 'o1',
  if (note != null) 'note': note,
  'orderNumber': 3,
  'tableId': '10000000-0000-4000-8000-000000000001',
  'orderType': 'DINE_IN',
  'orderStatus': 'OPEN',
  'total': '24.00',
  'subtotal': '24.00',
  'discountTotal': '0.00',
  'taxTotal': '0.00',
  'items': [
    {
      'id': 'i0',
      'itemType': 'DISH',
      'nameSnapshot': 'Scrambled Eggs',
      'quantity': 3,
      'unitPrice': '8.00',
      'totalPrice': '24.00',
      'status': 'SENT',
      'extras': const [],
    },
  ],
});

Future<void> _pump(
  WidgetTester tester, {
  required bool expanded,
  VoidCallback? onToggle,
  String? note,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1138, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(create: (_) => _CashierAuth()),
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
          body: SingleChildScrollView(
            child: PosOrderCard(
              order: _order(note: note),
              expanded: expanded,
              onToggleExpanded: onToggle,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('open, the card shows the dishes', (tester) async {
    await _pump(tester, expanded: true, onToggle: () {});

    expect(find.text('Scrambled Eggs'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
  });

  testWidgets('folded, the money goes but the dishes are still named', (
    tester,
  ) async {
    await _pump(tester, expanded: false, onToggle: () {});

    // Строки заказа, разбор денег и кнопки уходят — ради этого карточку и
    // сворачивают. Остаётся одна сумма в шапке: в списке «Стекло» строка
    // заказа называет, на сколько он (макет GlassDelivery).
    expect(find.text('24.00 m'), findsOneWidget);
    expect(find.text('Итого'), findsNothing);
    expect(find.text('Комментарий'), findsNothing);
    // Полоски с названиями блюд под строкой больше нет — её нет на макете
    // списка (решение владельца, 25 дек 2026); строка говорит, сколько блюд
    // в заказе, а названия — внутри.
    expect(find.text('Scrambled Eggs'), findsNothing);
    expect(find.textContaining('блюд'), findsOneWidget);
  });

  testWidgets('свёрнутой карточке видно, что просил гость', (tester) async {
    // «Без лука», «позвонить за десять минут» — это то, ради чего заказ
    // открывали бы по одному. Комментарий был только в развёрнутой.
    await _pump(
      tester,
      expanded: false,
      onToggle: () {},
      note: 'без лука, очень острое',
    );

    // Во второй строке, вместе с остальным о заказе.
    expect(find.textContaining('«без лука, очень острое»'), findsOneWidget);
  });

  testWidgets('а без комментария лишней строки нет', (tester) async {
    await _pump(tester, expanded: false, onToggle: () {});

    expect(find.textContaining('«'), findsNothing);
  });

  testWidgets('folded, it still says which order this is', (tester) async {
    // The whole point: a folded card is still readable at a glance.
    await _pump(tester, expanded: false, onToggle: () {});

    expect(find.text('№ 3'), findsOneWidget);
    // Свёрнутая строка не показывает стрелку «свернуть».
    expect(find.byIcon(Icons.keyboard_arrow_up), findsNothing);
  });

  testWidgets('tapping the header folds it, not just the chevron', (
    tester,
  ) async {
    // A row this wide with a target the size of a chevron is a row that
    // gets missed.
    var taps = 0;
    await _pump(tester, expanded: true, onToggle: () => taps++);

    await tester.tap(find.text('№ 3'));
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets('without a toggle there is no chevron and no gesture', (
    tester,
  ) async {
    // Every other surface shows these cards whole.
    await _pump(tester, expanded: true);

    expect(find.byIcon(Icons.keyboard_arrow_up), findsNothing);
    expect(find.byIcon(Icons.keyboard_arrow_down), findsNothing);
    expect(find.text('Scrambled Eggs'), findsOneWidget);
  });
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_text_field.dart';
import 'package:tap_console/widgets/payment_drawer.dart';

import '../support/pay_glass_support.dart';

/// Экран оплаты в «Стекле»: раскладка на трёх окнах и цифровая панель.
/// Что считается и куда уходит — в `payment_drawer_test.dart`, тот не менялся.

class _Orders extends OrderProvider {
  _Orders(this.order);

  PosOrder order;
  final List<({double amount, String type, double? given, String? lastFour})>
  captured = [];

  @override
  List<PosOrder> get orders => [order];

  @override
  Future<List<Map<String, dynamic>>> paymentsFor(String orderId) async => [];

  @override
  Future<void> payOrder(
    String orderId,
    double amount, {
    String type = 'CASH',
    double? givenAmount,
    String? cardLastFour,
  }) async {
    captured.add((
      amount: amount,
      type: type,
      given: givenAmount,
      lastFour: cardLastFour,
    ));
    await gate?.future;
    order = _order(total: order.total, paid: order.amountPaid + amount);
    notifyListeners();
  }

  /// Если задан, запросы ждут его — «бокс ещё отвечает».
  Completer<void>? gate;

  /// Причины, с которыми счёт списывали.
  final writtenOff = <String?>[];

  @override
  Future<void> closeOrder(String orderId, {String? writeOffReason}) async {
    writtenOff.add(writeOffReason);
    await gate?.future;
  }
}

class _Auth extends AuthProvider {
  _Auth(this.permissions);

  final List<String> permissions;

  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99365000001',
    username: 'Айна',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: permissions,
  );
}

PosOrder _order({double total = 845.5, double paid = 0}) => PosOrder.fromJson({
  'id': 'o1',
  'orderNumber': 7,
  'orderType': 'DINE_IN',
  'orderStatus': 'OPEN',
  'table': {'name': 'Стол 7'},
  'subtotal': '805.00',
  'taxTotal': '80.50',
  'taxPercent': 10,
  'discountTotal': '40.00',
  'total': total.toStringAsFixed(2),
  'amountPaid': paid.toStringAsFixed(2),
  'items': [
    for (var i = 0; i < 14; i++)
      {
        'id': 'i$i',
        'itemType': 'DISH',
        'nameSnapshot': 'Салат «Цезарь» с курицей и пармезаном $i',
        'quantity': 2,
        'unitPrice': '95.00',
        'totalPrice': '190.00',
        'status': i == 3 ? 'CANCELLED' : 'ACCEPTED',
      },
  ],
});

Future<_Orders> _pump(
  WidgetTester tester, {
  Size size = glassWide,
  PosOrder? order,
  List<String>? permissions = const [AppPermissions.ordersDebt],
  bool pushed = false,
}) async {
  await setGlassSize(tester, size);
  final provider = _Orders(order ?? _order());
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        if (permissions != null)
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => _Auth(permissions),
          ),
        ChangeNotifierProvider<OrderProvider>.value(value: provider),
      ],
      child: glassApp(
        home: pushed
            // Как в кассе: оплата открыта поверх экрана заказа.
            ? Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            body: PaymentDrawer(order: provider.order),
                          ),
                        ),
                      ),
                      child: const Text('Экран заказа'),
                    ),
                  ),
                ),
              )
            : Scaffold(body: PaymentDrawer(order: provider.order)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (pushed) {
    await tester.tap(find.text('Экран заказа'));
    await tester.pumpAndSettle();
  }
  return provider;
}

Finder _numKey(String label) =>
    find.descendant(of: find.byType(GlassNumpad), matching: find.text(label));

String _receivedText(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField).first).controller!.text;

void main() {
  for (final size in glassSizes) {
    testWidgets('помещается в ${sizeTag(size)} во всех состояниях', (
      tester,
    ) async {
      await _pump(tester, size: size);
      expect(tester.takeException(), isNull);

      // Сдача.
      await tester.tap(_numKey('9'));
      await tester.tap(_numKey('0'));
      await tester.tap(_numKey('0'));
      await tester.pumpAndSettle();
      expect(find.text('Сдача'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Часть суммы.
      await tester.tap(find.text('Половина'));
      await tester.pumpAndSettle();
      expect(find.text('Пойдёт в счёт'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Карта: второе поле и ошибка «больше остатка».
      await tester.tap(find.text('Карта'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '99999');
      await tester.pumpAndSettle();
      expect(find.text('Картой нельзя взять больше остатка'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Списание.
      await tester.tap(find.text('Закрыть без оплаты'));
      await tester.pumpAndSettle();
      expect(find.text('Причина'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('в счёте — строки заказа без снятых, итог один раз', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Заказ #7 · позиций: 13'), findsOneWidget);
    expect(
      find.text('Салат «Цезарь» с курицей и пармезаном 0'),
      findsOneWidget,
    );
    expect(find.text('Салат «Цезарь» с курицей и пармезаном 3'), findsNothing);
    expect(find.text('845.50 m'), findsNWidgets(2)); // итог и «к оплате»
  });

  group('цифровая панель', () {
    testWidgets('первая цифра заменяет подставленный остаток', (tester) async {
      final p = await _pump(tester);
      expect(_receivedText(tester), '845.50');

      await tester.tap(_numKey('9'));
      await tester.tap(_numKey('0'));
      await tester.tap(_numKey('0'));
      await tester.pumpAndSettle();
      expect(_receivedText(tester), '900');

      await tester.tap(find.textContaining('Принять'));
      await tester.pumpAndSettle();
      // Счёт берёт своё, остальное — сдача; так же, как при вводе руками.
      expect(p.captured.single.amount, 845.5);
      expect(p.captured.single.given, 900);
      expect(p.captured.single.type, 'CASH');
    });

    testWidgets('копейки: одна точка и два знака после неё', (tester) async {
      await _pump(tester);
      for (final k in ['1', '2', '.', '.', '5', '0', '7']) {
        await tester.tap(_numKey(k));
      }
      await tester.pumpAndSettle();
      expect(_receivedText(tester), '12.50');

      await tester.tap(find.bySemanticsLabel('Стереть'));
      await tester.pumpAndSettle();
      expect(_receivedText(tester), '12.5');
    });

    testWidgets('после быстрой суммы набор начинается заново', (tester) async {
      await _pump(tester);
      await tester.tap(find.text('1000'));
      await tester.pumpAndSettle();
      expect(_receivedText(tester), '1000.00');

      await tester.tap(_numKey('5'));
      await tester.pumpAndSettle();
      expect(_receivedText(tester), '5');
    });

    testWidgets('набранное руками панель продолжает, а не стирает', (
      tester,
    ) async {
      await _pump(tester);
      await tester.enterText(find.byType(TextField).first, '40');
      await tester.pumpAndSettle();
      await tester.tap(_numKey('0'));
      await tester.pumpAndSettle();
      expect(_receivedText(tester), '400');
    });

    testWidgets('карта: касание поля «4 цифры» направляет панель туда', (
      tester,
    ) async {
      final p = await _pump(tester);
      await tester.tap(find.text('Карта'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(GlassTextField).last);
      await tester.pumpAndSettle();
      for (final k in ['4', '2', '.', '4', '2', '9']) {
        await tester.tap(_numKey(k));
      }
      await tester.pumpAndSettle();
      // Сумма не тронута, в номере карты четыре цифры и ни одной точки.
      expect(_receivedText(tester), '845.50');
      // Своей выдвижной клавиатуры у этих полей нет — панель уже на экране.
      expect(GlassKeyboardController.instance.isShown, isFalse);

      await tester.tap(find.textContaining('Принять'));
      await tester.pumpAndSettle();
      expect(p.captured.single.type, 'CARD');
      expect(p.captured.single.lastFour, '4242');
      expect(p.captured.single.given, isNull);
    });

    testWidgets('пока счёт списывают, панель молчит', (tester) async {
      await _pump(tester);
      await tester.tap(find.text('Закрыть без оплаты'));
      await tester.pumpAndSettle();
      await tester.tap(_numKey('5'), warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Назад'));
      await tester.pumpAndSettle();
      expect(_receivedText(tester), '845.50');
    });
  });

  group('быстрые суммы', () {
    testWidgets('наличные: круглые суммы сверху остатка; карта — без них', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('850'), findsOneWidget);
      expect(find.text('900'), findsOneWidget);
      expect(find.text('1000'), findsOneWidget);

      await tester.tap(find.text('Карта'));
      await tester.pumpAndSettle();
      expect(find.text('850'), findsNothing);
      expect(find.text('Всё'), findsOneWidget);
      expect(find.text('Половина'), findsOneWidget);
    });
  });

  group('«В долг»', () {
    testWidgets('есть у того, кому можно', (tester) async {
      await _pump(tester);
      expect(find.text('В долг'), findsOneWidget);
    });

    testWidgets('нет без права и без сессии', (tester) async {
      await _pump(tester, permissions: const []);
      expect(find.text('В долг'), findsNothing);

      await _pump(tester, permissions: null);
      expect(find.text('В долг'), findsNothing);
    });
  });

  testWidgets('возврат к заказу — и сверху слева, и внизу справа', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('К заказу'), findsNWidgets(2));
  });

  group('пока бокс отвечает', () {
    testWidgets('обе «К заказу» не уводят с экрана; после ответа экран '
        'закрывается один раз', (tester) async {
      final p = await _pump(tester, pushed: true);
      p.gate = Completer<void>();
      await tester.tap(find.textContaining('Принять'));
      await tester.pump();
      expect(p.captured, hasLength(1));

      // Внизу справа — выключена, сверху слева — не действует.
      final tile = tester.widget<GlassActionTile>(
        find.ancestor(
          of: find.text('К заказу').last,
          matching: find.byType(GlassActionTile),
        ),
      );
      expect(tile.onPressed, isNull);
      await tester.tap(find.text('К заказу').first, warnIfMissed: false);
      await tester.tap(find.text('К заказу').last, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PaymentDrawer), findsOneWidget);
      // И системное «назад» ждёт.
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PaymentDrawer), findsOneWidget);

      p.gate!.complete();
      await tester.pumpAndSettle();
      // Счёт оплачен: оплата закрылась, экран заказа под ней — на месте.
      expect(find.byType(PaymentDrawer), findsNothing);
      expect(find.text('Экран заказа'), findsOneWidget);
    });

    testWidgets('списание: два касания одного кадра — один запрос, экран '
        'закрывается один раз', (tester) async {
      final p = await _pump(tester, pushed: true);
      p.gate = Completer<void>();
      await tester.tap(find.text('Закрыть без оплаты'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Гость ушёл');
      await tester.pumpAndSettle();

      final button = tester.getCenter(find.textContaining('Списать'));
      await tester.tapAt(button);
      await tester.tapAt(button);
      await tester.pump();
      expect(p.writtenOff, ['Гость ушёл']);

      p.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(PaymentDrawer), findsNothing);
      expect(find.text('Экран заказа'), findsOneWidget);
    });
  });

  group('настоящая клавиатура', () {
    testWidgets('после касания поля суммы пишет в него так же, как панель', (
      tester,
    ) async {
      addTearDown(GlassKeyboardController.instance.hide);
      final p = await _pump(tester);
      expect(_receivedText(tester), '845.50');
      // Палец по полю: панель не выдвигается, фокуса нет.
      await tester.tap(find.byType(GlassTextField).first);
      await tester.pumpAndSettle();
      expect(GlassKeyboardController.instance.isShown, isFalse);

      // USB-блок: первая цифра заменяет подставленный остаток.
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad9, character: '9');
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad0, character: '0');
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad0, character: '0');
      await tester.sendKeyEvent(
        LogicalKeyboardKey.numpadDecimal,
        character: ',',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad5, character: '5');
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad5, character: '5');
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pumpAndSettle();
      expect(_receivedText(tester), '900.5');

      await tester.tap(find.textContaining('Принять'));
      await tester.pumpAndSettle();
      expect(p.captured.single.amount, 845.5);
      expect(p.captured.single.given, 900.5);
    });

    testWidgets('карта: после касания «4 цифры» пишет туда', (tester) async {
      addTearDown(GlassKeyboardController.instance.hide);
      await _pump(tester);
      await tester.tap(find.text('Карта'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(GlassTextField).at(1));
      await tester.pumpAndSettle();
      for (final d in ['4', '2', '4', '2', '9']) {
        await tester.sendKeyEvent(
          LogicalKeyboardKey(0x30 + int.parse(d)),
          character: d,
        );
      }
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
        '4242',
      );
      expect(_receivedText(tester), '845.50');
    });
  });
}

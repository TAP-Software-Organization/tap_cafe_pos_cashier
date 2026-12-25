@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/cart/cart.dart';
import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/blocs/couriers/couriers_event.dart';
import 'package:tap_console/models/cart_item.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/order_edit_screen.dart';
import 'package:tap_console/screens/quick_order_screen.dart';
import 'package:tap_console/widgets/menu_product_card.dart';
import 'package:tap_console/widgets/order_line_editor.dart';
import 'package:tap_console/widgets/order_sent_dialog.dart';

import '../support/glass_order_demo.dart';
import '../support/glass_order_windows.dart';
import '../support/preview_fonts.dart';

/// Экран нового заказа в облике «Стекло» картинками — сравнить глазами с
/// макетами `GlassOrder.png`, `GlassOrderDelivery.png`, `NOrder.png`.
///
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens
///                 test/preview/glass_order_preview_test.dart
const _wide = Size(1366, 768);
const _narrow = Size(1024, 768);

/// Снимает экран в файл и возвращает тени как были: тест, который оставил
/// отладочную переменную изменённой, Flutter считает упавшим.
Future<void> _snap(String file) async {
  try {
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  } finally {
    debugDisableShadows = true;
  }
}

Future<void> _newOrder(
  WidgetTester tester,
  Size size,
  OrderType type,
  String file, {
  bool details = false,
  bool dishes = true,
}) async {
  // В тестах тени рисуются без размытия; снимку нужны мягкие.
  debugDisableShadows = false;
  connectDemoRegions();
  try {
    final demo = await pumpGlassOrder(
      tester,
      size: size,
      home: (_) => QuickOrderScreen(orderType: type),
    );
    if (dishes) {
      demo.cart
        ..add(CartAddProduct(product: demo.dishes[0], quantity: 2))
        ..add(CartAddProduct(product: demo.dishes[3], quantity: 1));
    }
    if (type == OrderType.delivery) {
      demo.cart.add(const CartUpdateCustomerPhone('+99365708090'));
      if (dishes) {
        demo.cart
          ..add(const CartUpdateDeliveryAddress('Парахат 4, дом 12, кв. 8'))
          ..add(const CartUpdateNote('Домофон не работает, позвонить'));
      }
    }
    await tester.pumpAndSettle();
    final open = find
        .byKey(const ValueKey('order-glass-details-panel'))
        .evaluate()
        .isNotEmpty;
    if (details != open) {
      await tester.tap(find.byKey(const ValueKey('order-glass-details')));
      await tester.pumpAndSettle();
    }
  } catch (_) {
    debugDisableShadows = true;
    rethrow;
  }
  await _snap(file);
}

/// Что бокс шлёт про доставку с оплатой курьером: блюда 280, поездка 23.
Map<String, dynamic> _courierMoney({double paid = 0, bool card = false}) => {
  'subtotal': '280.00',
  'total': '303.00',
  'deliveryRegionId': 4,
  'deliveryRegion': 'Парахат',
  'customerName': 'Майса',
  'amountPaid': paid.toStringAsFixed(2),
  'paymentMethod': ?(card ? 'CARD' : null),
  'courierDue': card ? '0.00' : '280.00',
  'courierDueLeft': card ? '0.00' : (280 - paid).toStringAsFixed(2),
};

/// Экран правки заказа. [changes] — с дописанными блюдами и снятой строкой
/// (главная кнопка — «Сохранить»); без них на кнопке следующий шаг заказа.
/// [run] — на каком шаге курьер; без [staged] бокс про курьера не знает.
Future<void> _edit(
  WidgetTester tester,
  Size size,
  String type,
  String file, {
  bool details = false,
  bool changes = true,
  int lines = 4,
  Map<String, dynamic> extra = const {},
  DeliveryRunStatus? run,
}) async {
  debugDisableShadows = false;
  connectDemoRegions();
  final couriers = CouriersBloc(apiService: DemoRuns(run))
    ..add(const CouriersFetchAll());
  addTearDown(couriers.close);
  try {
    await pumpGlassOrder(
      tester,
      size: size,
      couriers: couriers,
      permissions: const [
        AppPermissions.paymentsCapture,
        AppPermissions.deliveryAssign,
      ],
      home: (_) => OrderEditScreen(
        order: demoOrder(orderType: type, lines: lines, extra: extra),
      ),
    );
    if (changes) {
      // Дописали два блюда и сняли строку, которой кухня ещё не видела.
      await tester.tap(find.byType(MenuProductCard).at(0));
      await tester.tap(find.byType(MenuProductCard).at(0));
      await tester.tap(find.byType(MenuProductCard).at(3));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('edit-line-i4')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Снять'));
      await tester.pumpAndSettle();
    }
    if (details) {
      // У стола панель открывает плитка «Заметка», у остальных — строка
      // телефона в чеке.
      final tile = find.byKey(const ValueKey('order-glass-details'));
      final row = find.byKey(const ValueKey('order-glass-row-phone'));
      if (tile.evaluate().isEmpty) {
        await tester.dragUntilVisible(
          row,
          find.byKey(const ValueKey('order-glass-check-list')),
          const Offset(0, 200),
        );
      }
      await tester.tap(tile.evaluate().isEmpty ? row : tile);
      await tester.pumpAndSettle();
    }
  } catch (_) {
    debugDisableShadows = true;
    rethrow;
  }
  await _snap(file);
}

/// Окно поверх экрана правки: «Пересадить» или «Услуга».
Future<void> _window(
  WidgetTester tester,
  Size size,
  String tileKey,
  String file,
) async {
  debugDisableShadows = false;
  try {
    await pumpGlassOrder(
      tester,
      size: size,
      home: (_) => OrderEditScreen(order: demoOrder()),
    );
    await tester.tap(find.byKey(ValueKey(tileKey)));
    await tester.pumpAndSettle();
  } catch (_) {
    debugDisableShadows = true;
    rethrow;
  }
  await _snap(file);
}

void main() {
  setUpAll(loadPreviewFonts);

  for (final name in glassOrderWindows.keys) {
    for (final (size, tag) in const [(_wide, '1366'), (_narrow, '1024')]) {
      testWidgets('окно «$name», $tag', (tester) async {
        debugDisableShadows = false;
        try {
          await pumpGlassWindow(tester, size: size, name: name);
          if (name == 'split') {
            await tester.tap(find.byKey(const ValueKey('split-round-2')));
            await tester.tap(find.byKey(const ValueKey('split-plus-i1')));
            await tester.pumpAndSettle();
          }
        } catch (_) {
          debugDisableShadows = true;
          rethrow;
        }
        await _snap('glass_window_${name}_$tag.png');
      });
    }
  }

  testWidgets('окно «Пересадить», 1366', (tester) async {
    await _window(
      tester,
      _wide,
      'order-glass-move',
      'glass_order_move_1366.png',
    );
  });

  testWidgets('окно «Пересадить», 1024', (tester) async {
    await _window(
      tester,
      _narrow,
      'order-glass-move',
      'glass_order_move_1024.png',
    );
  });

  testWidgets('окно «Услуга», 1366', (tester) async {
    await _window(
      tester,
      _wide,
      'order-glass-service',
      'glass_order_service_1366.png',
    );
  });

  for (final (size, tag) in const [(_wide, '1366'), (_narrow, '1024')]) {
    // Макет `GlassOrder`: стол, дописаны блюда.
    testWidgets('правка заказа стола, $tag', (tester) async {
      await _edit(tester, size, 'DINE_IN', 'glass_order_edit_$tag.png');
    });

    // Макет `GlassOrderPay`: всё отправлено, счёт напечатан — «Оплатить».
    testWidgets('заказ стола к оплате, $tag', (tester) async {
      await _edit(
        tester,
        size,
        'DINE_IN',
        'glass_order_edit_pay_$tag.png',
        changes: false,
        extra: const {
          'billRequestedAt': '2026-12-25T18:40:00.000Z',
          'customerName': 'Аман',
          'items': [
            {
              'id': 'i1',
              'roundNumber': 1,
              'itemType': 'DISH',
              'nameSnapshot': 'Шашлык из баранины',
              'nameRuSnapshot': 'Шашлык из баранины',
              'quantity': 2,
              'unitPrice': '95.00',
              'totalPrice': '190.00',
              'status': 'SENT',
              'served': true,
              'lockedAt': '2026-12-25T18:00:00.000Z',
            },
            {
              'id': 'i2',
              'roundNumber': 1,
              'itemType': 'DISH',
              'nameSnapshot': 'Салат «Цезарь» с курицей',
              'nameRuSnapshot': 'Салат «Цезарь» с курицей',
              'quantity': 1,
              'unitPrice': '65.00',
              'totalPrice': '65.00',
              'status': 'SENT',
              'served': true,
              'lockedAt': '2026-12-25T18:00:00.000Z',
            },
            {
              'id': 'i3',
              'roundNumber': 1,
              'itemType': 'DISH',
              'nameSnapshot': 'Люля-кебаб',
              'nameRuSnapshot': 'Люля-кебаб',
              'quantity': 1,
              'unitPrice': '60.00',
              'totalPrice': '60.00',
              'status': 'COOKING',
              'lockedAt': '2026-12-25T18:00:00.000Z',
            },
          ],
          'total': '315.00',
        },
      );
    });

    // Макет `GlassOrderDelivery`: доставка ждёт приёма — «Принять».
    testWidgets('доставка ждёт приёма, $tag', (tester) async {
      await _edit(
        tester,
        size,
        'DELIVERY',
        'glass_order_edit_delivery_$tag.png',
        changes: false,
        lines: 3,
        extra: {..._courierMoney(), 'orderStatus': 'PENDING'},
      );
    });

    testWidgets('доставка принята, курьера нет, $tag', (tester) async {
      await _edit(
        tester,
        size,
        'DELIVERY',
        'glass_order_edit_delivery_nocourier_$tag.png',
        changes: false,
        lines: 3,
        extra: {..._courierMoney(), 'sentAt': '2026-12-25T18:01:00.000Z'},
      );
    });

    testWidgets('доставка готовится, курьер назван, $tag', (tester) async {
      await _edit(
        tester,
        size,
        'DELIVERY',
        'glass_order_edit_delivery_cooking_$tag.png',
        changes: false,
        lines: 3,
        run: DeliveryRunStatus.assigned,
        extra: {..._courierMoney(), 'sentAt': '2026-12-25T18:01:00.000Z'},
      );
    });

    // Макет `GlassOrderCourier`: готов, курьер назначен.
    testWidgets('доставка готова, курьер платит, $tag', (tester) async {
      await _edit(
        tester,
        size,
        'DELIVERY',
        'glass_order_edit_delivery_ready_$tag.png',
        changes: false,
        lines: 3,
        run: DeliveryRunStatus.assigned,
        extra: {
          ..._courierMoney(),
          'orderStatus': 'READY',
          'sentAt': '2026-12-25T18:01:00.000Z',
        },
      );
    });

    testWidgets('доставка в пути, курьер оплатил, $tag', (tester) async {
      await _edit(
        tester,
        size,
        'DELIVERY',
        'glass_order_edit_delivery_road_$tag.png',
        changes: false,
        lines: 3,
        run: DeliveryRunStatus.onTheRoad,
        extra: {
          ..._courierMoney(paid: 280),
          'orderStatus': 'OUT_FOR_DELIVERY',
          'sentAt': '2026-12-25T18:01:00.000Z',
        },
      );
    });

    testWidgets('доставлен, ждёт оплаты картой, $tag', (tester) async {
      await _edit(
        tester,
        size,
        'DELIVERY',
        'glass_order_edit_delivery_card_$tag.png',
        changes: false,
        lines: 3,
        run: DeliveryRunStatus.delivered,
        extra: {
          ..._courierMoney(card: true),
          'orderStatus': 'DELIVERED',
          'sentAt': '2026-12-25T18:01:00.000Z',
        },
      );
    });

    // Макет `GlassOrderTakeaway`: «с собой» ко времени.
    testWidgets('заказ «с собой», $tag', (tester) async {
      await _edit(
        tester,
        size,
        'TAKEAWAY',
        'glass_order_edit_takeaway_$tag.png',
        changes: false,
        lines: 3,
        extra: const {
          'billRequestedAt': '2026-12-25T18:40:00.000Z',
          'scheduledFor': '2026-12-25T14:45:00.000Z',
          'sentAt': '2026-12-25T18:01:00.000Z',
          'customerName': 'Сердар',
          'total': '280.00',
        },
      );
    });
  }

  for (final (size, tag) in const [(_wide, '1366'), (_narrow, '1024')]) {
    testWidgets('панель «Детали» новой доставки, $tag', (tester) async {
      await _newOrder(
        tester,
        size,
        OrderType.delivery,
        'glass_order_details_$tag.png',
        details: true,
        dishes: false,
      );
    });

    testWidgets('панель «Детали» правки доставки, $tag', (tester) async {
      await _edit(
        tester,
        size,
        'DELIVERY',
        'glass_order_edit_details_$tag.png',
        details: true,
      );
    });
  }

  testWidgets('новый заказ «с собой», 1366', (tester) async {
    await _newOrder(
      tester,
      _wide,
      OrderType.takeaway,
      'glass_order_new_1366.png',
    );
  });

  testWidgets('новый заказ «с собой», 1024', (tester) async {
    await _newOrder(
      tester,
      _narrow,
      OrderType.takeaway,
      'glass_order_new_1024.png',
    );
  });

  testWidgets('новая доставка, 1366', (tester) async {
    await _newOrder(
      tester,
      _wide,
      OrderType.delivery,
      'glass_order_delivery_1366.png',
    );
  });

  testWidgets('новая доставка, 1024', (tester) async {
    await _newOrder(
      tester,
      _narrow,
      OrderType.delivery,
      'glass_order_delivery_1024.png',
    );
  });

  for (final (size, tag) in const [(_wide, '1366'), (_narrow, '1024')]) {
    testWidgets('описание блюда, $tag', (tester) async {
      debugDisableShadows = false;
      try {
        await pumpGlassOrder(
          tester,
          size: size,
          home: (_) => const QuickOrderScreen(orderType: OrderType.takeaway),
        );
        final card = tester.getRect(find.byType(MenuProductCard).first);
        await tester.tapAt(Offset(card.left + 36, card.top + 36));
        await tester.pumpAndSettle();
      } catch (_) {
        debugDisableShadows = true;
        rethrow;
      }
      await _snap('glass_order_dish_$tag.png');
    });

    testWidgets('заказ отправлен, $tag', (tester) async {
      debugDisableShadows = false;
      try {
        late BuildContext root;
        final demo = await pumpGlassOrder(
          tester,
          size: size,
          home: (context) {
            root = context;
            return const QuickOrderScreen(orderType: OrderType.takeaway);
          },
        );
        showDialog<void>(
          context: root,
          barrierColor: Colors.black.withValues(alpha: 0.32),
          builder: (dialog) => OrderSentDialog(
            lines: [
              CartItem(product: demo.dishes[0], quantity: 2),
              CartItem(product: demo.dishes[3], quantity: 1),
              CartItem(product: demo.dishes[15], quantity: 4),
            ],
            total: 270,
            orderNumber: 214,
            tableName: null,
            orderType: OrderType.takeaway,
            footnote: 'Заказ можно посмотреть на вкладке «Заказы»',
            onClose: () => Navigator.of(dialog).pop(),
            onSecondary: () {},
            secondaryLabel: 'Отследить',
          ),
        );
        await tester.pumpAndSettle();
      } catch (_) {
        debugDisableShadows = true;
        rethrow;
      }
      await _snap('glass_order_sent_$tag.png');
    });

    testWidgets('правка строки заказа, $tag', (tester) async {
      debugDisableShadows = false;
      try {
        late BuildContext root;
        await pumpGlassOrder(
          tester,
          size: size,
          home: (context) {
            root = context;
            return OrderEditScreen(order: demoOrder());
          },
        );
        showOrderLineEditor(root, orderId: 'o1', item: demoOrder().items.first);
        await tester.pumpAndSettle();
      } catch (_) {
        debugDisableShadows = true;
        rethrow;
      }
      await _snap('glass_order_line_$tag.png');
    });
  }
}

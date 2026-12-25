@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/cart/cart.dart';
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

Future<void> _edit(
  WidgetTester tester,
  Size size,
  String type,
  String file, {
  bool details = false,
}) async {
  debugDisableShadows = false;
  connectDemoRegions();
  try {
    await pumpGlassOrder(
      tester,
      size: size,
      home: (_) => OrderEditScreen(order: demoOrder(orderType: type)),
    );
    // Дописали два блюда и сняли строку, которой кухня ещё не видела.
    await tester.tap(find.byType(MenuProductCard).at(0));
    await tester.tap(find.byType(MenuProductCard).at(0));
    await tester.tap(find.byType(MenuProductCard).at(3));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('edit-line-i4')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Снять'));
    await tester.pumpAndSettle();
    if (details) {
      await tester.tap(find.byKey(const ValueKey('order-glass-details')));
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

  testWidgets('правка заказа стола, 1366', (tester) async {
    await _edit(tester, _wide, 'DINE_IN', 'glass_order_edit_1366.png');
  });

  testWidgets('правка заказа стола, 1024', (tester) async {
    await _edit(tester, _narrow, 'DINE_IN', 'glass_order_edit_1024.png');
  });

  testWidgets('правка доставки, 1366', (tester) async {
    await _edit(
      tester,
      _wide,
      'DELIVERY',
      'glass_order_edit_delivery_1366.png',
    );
  });

  testWidgets('правка доставки, 1024', (tester) async {
    await _edit(
      tester,
      _narrow,
      'DELIVERY',
      'glass_order_edit_delivery_1024.png',
    );
  });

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

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/cart/cart.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/order_edit_screen.dart';
import 'package:tap_console/screens/quick_order_screen.dart';
import 'package:tap_console/utils/glass_layout.dart';
import 'package:tap_console/widgets/console_header.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_order_parts.dart';
import 'package:tap_console/widgets/menu_cart_sidebar.dart';
import 'package:tap_console/widgets/menu_product_card.dart';
import 'package:tap_console/widgets/sync_status_chip.dart';

import '../support/glass_order_demo.dart';

/// Экран нового заказа в облике «Стекло»: раскладка на трёх окнах кассы.
///
/// Переполнение в тесте — исключение, поэтому «экран построился и ничего
/// не бросил» и есть проверка, что всё поместилось.
void main() {
  for (final size in glassOrderSizes) {
    final name = '${size.width.toInt()}×${size.height.toInt()}';

    for (final type in OrderType.values) {
      testWidgets('новый заказ ($type) помещается в $name', (tester) async {
        final demo = await pumpGlassOrder(
          tester,
          size: size,
          home: (_) => QuickOrderScreen(orderType: type),
        );
        expect(tester.takeException(), isNull);

        // С блюдами в чеке: строки, разбивка, итог и главная кнопка.
        for (final dish in demo.dishes.take(6)) {
          demo.cart.add(CartAddProduct(product: dish, quantity: 2));
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('order-glass-send')), findsOneWidget);

        // Детали заказа поверх чека.
        await tester.tap(find.byKey(const ValueKey('order-glass-details')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('сетка, чек и колонка действий — по GlassLayout ($name)', (
      tester,
    ) async {
      await pumpGlassOrder(
        tester,
        size: size,
        home: (_) => const QuickOrderScreen(orderType: OrderType.takeaway),
      );
      final g = GlassLayout.forWidth(size.width);

      final first = tester.getRect(find.byType(MenuProductCard).at(0));
      final cards = tester
          .widgetList<MenuProductCard>(find.byType(MenuProductCard))
          .length;
      expect(cards, greaterThanOrEqualTo(g.dishColumns));
      // В первом ряду ровно столько плиток, сколько столбцов.
      final inFirstRow = [
        for (var i = 0; i < cards; i++)
          tester.getRect(find.byType(MenuProductCard).at(i)),
      ].where((r) => (r.top - first.top).abs() < 1).length;
      expect(inFirstRow, g.dishColumns);
      expect(first.height, MenuProductCard.glassTileHeight);

      final cart = tester.widget<MenuCartSidebar>(find.byType(MenuCartSidebar));
      expect(cart.expandedWidth, g.checkWidth);

      // Возврат — нижней плиткой правой колонки, у правого края экрана.
      final back = tester.getRect(
        find.byKey(const ValueKey('order-glass-back')),
      );
      expect(back.width, g.actionTileWidth);
      expect(back.right, closeTo(size.width - g.screenPad, 0.5));
      expect(back.bottom, closeTo(size.height - g.screenPad, 0.5));
    });
  }

  for (final size in glassOrderSizes) {
    final name = '${size.width.toInt()}×${size.height.toInt()}';

    for (final type in const ['DINE_IN', 'TAKEAWAY', 'DELIVERY']) {
      testWidgets('правка заказа ($type) помещается в $name', (tester) async {
        await pumpGlassOrder(
          tester,
          size: size,
          home: (_) =>
              OrderEditScreen(order: demoOrder(orderType: type, lines: 7)),
        );
        expect(tester.takeException(), isNull);

        // Дописали два блюда и сняли строку, которой кухня ещё не видела.
        await tester.tap(find.byType(MenuProductCard).at(0));
        await tester.tap(find.byType(MenuProductCard).at(1));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Снять').at(3));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Снимут'), findsOneWidget);

        final g = GlassLayout.forWidth(size.width);
        final back = tester.getRect(
          find.byKey(const ValueKey('order-glass-back')),
        );
        expect(back.right, closeTo(size.width - g.screenPad, 0.5));
        expect(back.bottom, closeTo(size.height - g.screenPad, 0.5));
        final save = tester.getRect(
          find.byKey(const ValueKey('order-glass-save')),
        );
        expect(save.width, g.checkWidth - 28);
      });
    }
  }

  testWidgets('правка: «Пересадить» — только с правом отмены', (tester) async {
    await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      canCancel: false,
      home: (_) => OrderEditScreen(order: demoOrder()),
    );
    expect(find.byKey(const ValueKey('order-glass-service')), findsOneWidget);
    expect(find.byKey(const ValueKey('order-glass-move')), findsNothing);
  });

  testWidgets('правка: с правом отмены «Пересадить» есть', (tester) async {
    await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => OrderEditScreen(order: demoOrder()),
    );
    expect(find.byKey(const ValueKey('order-glass-move')), findsOneWidget);
    // Пока ничего не меняли, сохранять нечего.
    expect(
      tester
          .widget<GlassPrimaryButton>(
            find.byKey(const ValueKey('order-glass-save')),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('плитка кладёт блюдо в чек, «Очистить» — убирает всё', (
    tester,
  ) async {
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => const QuickOrderScreen(orderType: OrderType.takeaway),
    );

    // До первого блюда чистить нечего.
    expect(
      tester
          .widget<GlassActionTile>(
            find.byKey(const ValueKey('order-glass-clear')),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.text('Люля-кебаб'));
    await tester.pumpAndSettle();
    expect(demo.cart.state.items.single.product.name, 'Люля-кебаб');

    await tester.tap(find.byKey(const ValueKey('order-glass-clear')));
    await tester.pumpAndSettle();
    expect(demo.cart.state.items, isEmpty);
  });

  testWidgets('лист «Детали» поднимается над клавиатурой', (tester) async {
    // Клавиатура на планшете закрывает низ окна; экран под неё не ужимается,
    // поэтому чек сам отступает на её высоту — вместе с листом деталей.
    const keyboard = 300.0;
    final size = glassOrderSizes.first;
    final demo = await pumpGlassOrder(
      tester,
      size: size,
      home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
    );
    demo.cart.add(CartAddProduct(product: demo.dishes.first));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('order-glass-details')));
    await tester.pumpAndSettle();

    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Лист прокручивается внутри себя; его нижний край — выше клавиатуры.
    final sheet = tester.getRect(
      find
          .ancestor(
            of: find.text('Детали заказа'),
            matching: find.byType(SingleChildScrollView),
          )
          .first,
    );
    expect(sheet.bottom, lessThanOrEqualTo(size.height - keyboard));
    expect(sheet.height, greaterThan(100));
  });

  testWidgets('под «На кухню» сказано, чего заказу не хватает', (tester) async {
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.last,
      home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
    );
    demo.cart.add(CartAddProduct(product: demo.dishes.first));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Доставке без адреса и телефона уйти нельзя; кнопка при этом живая.
    expect(find.byKey(const ValueKey('order-glass-missing')), findsOneWidget);
    expect(
      tester
          .widget<GlassPrimaryButton>(
            find.byKey(const ValueKey('order-glass-send')),
          )
          .onPressed,
      isNotNull,
    );

    demo.cart
      ..add(const CartUpdateCustomerPhone('+99365123456'))
      ..add(const CartUpdateDeliveryAddress('Парахат 4'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('order-glass-missing')), findsNothing);
  });

  testWidgets('блюдо на стопе, уже лежащее в чеке: и «Стоп», и число', (
    tester,
  ) async {
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.last,
      home: (_) => const QuickOrderScreen(orderType: OrderType.takeaway),
    );
    final stopped = demo.dishes.firstWhere((d) => !d.isAvailable);
    demo.cart.add(CartAddProduct(product: stopped, quantity: 3));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final tile = find.widgetWithText(MenuProductCard, stopped.name);
    expect(
      find.descendant(of: tile, matching: find.text('Стоп')),
      findsOneWidget,
    );
    expect(find.descendant(of: tile, matching: find.text('3')), findsOneWidget);
  });

  testWidgets('полоса: смена только показана, кнопок кассы и связи нет', (
    tester,
  ) async {
    await pumpGlassOrder(
      tester,
      size: glassOrderSizes.last,
      home: (_) => const QuickOrderScreen(orderType: OrderType.takeaway),
    );
    expect(find.byType(GlassShiftNote), findsOneWidget);
    expect(find.byType(ConsoleStatusActions), findsNothing);
    expect(find.byType(SyncStatusChip), findsNothing);
    expect(
      find.ancestor(
        of: find.byType(GlassShiftNote),
        matching: find.byType(InkWell),
      ),
      findsNothing,
    );
  });

  testWidgets('блюдо на стопе с плитки не кладётся', (tester) async {
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => const QuickOrderScreen(orderType: OrderType.takeaway),
    );

    await tester.tap(find.text('Крылья на мангале'));
    await tester.pumpAndSettle();
    expect(demo.cart.state.items, isEmpty);
  });

  testWidgets('нижняя плитка возврата закрывает экран и складывает корзину', (
    tester,
  ) async {
    late BuildContext root;
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (context) {
        root = context;
        return const Scaffold(body: SizedBox.shrink());
      },
    );
    Navigator.of(root).push(
      MaterialPageRoute<void>(
        builder: (_) => const QuickOrderScreen(orderType: OrderType.takeaway),
      ),
    );
    await tester.pumpAndSettle();
    expect(demo.cart.state.isExpanded, isTrue);

    await tester.tap(find.byKey(const ValueKey('order-glass-back')));
    await tester.pumpAndSettle();
    expect(find.byType(QuickOrderScreen), findsNothing);
    expect(demo.cart.state.isExpanded, isFalse);
  });
}

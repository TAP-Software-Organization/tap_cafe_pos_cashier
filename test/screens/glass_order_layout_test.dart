import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/cart/cart.dart';
import 'package:tap_console/models/guest_hit.dart';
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

final _panel = find.byKey(const ValueKey('order-glass-details-panel'));
final _pad = find.byKey(const ValueKey('order-glass-phone-pad'));

/// Открыть или закрыть панель «Детали»: плиткой правой колонки, а где её
/// нет (правка доставки и «с собой») — строкой телефона в чеке и «Готово».
Future<void> _details(WidgetTester tester, {required bool open}) async {
  if (_panel.evaluate().isNotEmpty == open) return;
  final tile = find.byKey(const ValueKey('order-glass-details'));
  if (tile.evaluate().isNotEmpty) {
    await tester.tap(tile);
  } else if (open) {
    // Строка телефона — первая в чеке; если чек листали, она за краем.
    final row = find.byKey(const ValueKey('order-glass-row-phone'));
    await tester.dragUntilVisible(
      row,
      find.byKey(const ValueKey('order-glass-check-list')),
      const Offset(0, 200),
    );
    await tester.pumpAndSettle();
    await tester.tap(row);
  } else {
    await tester.tap(find.byKey(const ValueKey('order-glass-details-done')));
  }
  await tester.pumpAndSettle();
}

/// Раскрыть строку заказа и нажать её «Снять».
Future<void> _removeLine(WidgetTester tester, String id) async {
  // Над строками в чеке стоят сведения о заказе: на низком окне строка и
  // её действия уезжают под край списка.
  await tester.ensureVisible(find.byKey(ValueKey('edit-line-$id')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('edit-line-$id')));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byTooltip('Снять'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Снять'));
  await tester.pumpAndSettle();
}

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

        // Доставка открывается с панелью «Детали»: сначала гость и адрес.
        expect(_panel.evaluate().isNotEmpty, type == OrderType.delivery);
        await _details(tester, open: false);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('order-glass-send')), findsOneWidget);

        // Панель «Детали» на месте меню; красная кнопка на экране одна —
        // её «Готово».
        await _details(tester, open: true);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('order-glass-send')), findsNothing);
        expect(find.byType(MenuProductCard), findsNothing);
        await tester.tap(
          find.byKey(const ValueKey('order-glass-details-done')),
        );
        await tester.pumpAndSettle();
        expect(_panel, findsNothing);
        expect(find.byType(MenuProductCard), findsWidgets);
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
      // Страница сетки: столбцов по GlassLayout, рядов четыре, без прокрутки.
      expect(cards, g.dishColumns * MenuProductCard.glassRows);
      final last = tester.getRect(find.byType(MenuProductCard).last);
      expect(last.bottom, closeTo(size.height - g.screenPad, 0.5));
      expect(find.byType(GlassPager), findsOneWidget);
      // В первом ряду ровно столько плиток, сколько столбцов.
      final inFirstRow = [
        for (var i = 0; i < cards; i++)
          tester.getRect(find.byType(MenuProductCard).at(i)),
      ].where((r) => (r.top - first.top).abs() < 1).length;
      expect(inFirstRow, g.dishColumns);
      expect(first.height, last.height);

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
        await _removeLine(tester, 'i4');
        expect(tester.takeException(), isNull);
        expect(find.text('Снимут'), findsOneWidget);

        // Панель «Детали» на месте меню — и обратно.
        await _details(tester, open: true);
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('order-glass-save')), findsNothing);
        await _details(tester, open: false);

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
    // Пока ничего не меняли, сохранять нечего: «Сохранить» на экране нет,
    // главная кнопка чека — следующий шаг заказа (тут — принять лаваш,
    // которого кухня ещё не видела).
    expect(find.byKey(const ValueKey('order-glass-save')), findsNothing);
    expect(
      find.byKey(const ValueKey('order-glass-accept-items')),
      findsOneWidget,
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
    await _details(tester, open: true);
    await tester.enterText(
      find.byKey(const ValueKey('header-address')),
      'Парахат 4',
    );

    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Панель прокручивается внутри себя; её нижний край — выше клавиатуры,
    // а набранное и фокус поля при этом не теряются.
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
    expect(demo.cart.state.deliveryAddress, 'Парахат 4');
    expect(_pad, findsNothing);

    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_pad, findsOneWidget);
  });

  testWidgets('под «На кухню» сказано, чего заказу не хватает', (tester) async {
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.last,
      home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
    );
    demo.cart.add(CartAddProduct(product: demo.dishes.first));
    await tester.pumpAndSettle();
    await _details(tester, open: false);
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

  testWidgets('сетка листается страницами, раздел начинается с первой', (
    tester,
  ) async {
    // На узком окне столбцов четыре: двадцать блюд — это две страницы.
    await pumpGlassOrder(
      tester,
      size: glassOrderSizes.last,
      home: (_) => const QuickOrderScreen(orderType: OrderType.takeaway),
    );
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('Зелень, тарелка'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('order-glass-page-next')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('Зелень, тарелка'), findsOneWidget);
    expect(find.text('Шашлык из баранины'), findsNothing);

    // Другой раздел — снова с первой страницы. На узком окне рядом с
    // разделами стоит лупа, и «Горячее» ушло в «Ещё».
    if (find.text('Горячее').evaluate().isEmpty) {
      await tester.tap(find.text('Ещё'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Горячее'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 1'), findsOneWidget);
    expect(find.text('Плов по-ашхабадски'), findsOneWidget);
  });

  testWidgets('цифры панели набирают телефон в корзину', (tester) async {
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
    );
    final pad = _pad;
    for (final digit in '65123456'.split('')) {
      await tester.tap(find.descendant(of: pad, matching: find.text(digit)));
    }
    await tester.pumpAndSettle();
    expect(demo.cart.state.customerPhone, '+99365123456');

    await tester.tap(find.bySemanticsLabel('Стереть'));
    await tester.pumpAndSettle();
    expect(demo.cart.state.customerPhone, isNot('+99365123456'));
  });

  testWidgets('строка сведений в чеке открывает панель «Детали»', (
    tester,
  ) async {
    await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => const QuickOrderScreen(orderType: OrderType.takeaway),
    );
    expect(_panel, findsNothing);
    await tester.tap(find.text('Укажите телефон'));
    await tester.pumpAndSettle();
    expect(_panel, findsOneWidget);
    expect(find.byKey(const ValueKey('header-phone')), findsOneWidget);
    expect(find.byKey(const ValueKey('header-address')), findsNothing);
  });

  for (final size in glassOrderSizes) {
    final name = '${size.width.toInt()}×${size.height.toInt()}';

    testWidgets('панель «Детали» с районами службы помещается в $name', (
      tester,
    ) async {
      connectDemoRegions();
      final demo = await pumpGlassOrder(
        tester,
        size: size,
        home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('delivery-region')), findsOneWidget);
      // С районом своего поля у цены поездки нет.
      expect(
        find.byKey(const ValueKey('header-delivery-price')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('region-4')));
      await tester.tap(find.byKey(const ValueKey('region-4')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(demo.cart.state.deliveryRegion?.name, 'Парахат');
      expect(find.byKey(const ValueKey('header-delivery-price')), findsNothing);

      // Район, который не вошёл в плитки, находят поиском.
      expect(find.byKey(const ValueKey('region-7')), findsNothing);
      await tester.ensureVisible(
        find.byKey(const ValueKey('region-search-toggle')),
      );
      await tester.tap(find.byKey(const ValueKey('region-search-toggle')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('region-search')),
        'школа',
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const ValueKey('region-7')));
      await tester.tap(find.byKey(const ValueKey('region-7')));
      await tester.pumpAndSettle();
      expect(demo.cart.state.deliveryRegion?.id, 7);
    });

    testWidgets('правка доставки: панель «Детали» с районами — $name', (
      tester,
    ) async {
      connectDemoRegions();
      await pumpGlassOrder(
        tester,
        size: size,
        home: (_) =>
            OrderEditScreen(order: demoOrder(orderType: 'DELIVERY', lines: 7)),
      );
      await _details(tester, open: true);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('delivery-region')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('region-2')));
      await tester.tap(find.byKey(const ValueKey('region-2')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('edit-delivery-price')), findsNothing);
    });
  }

  testWidgets('двадцать районов: пять и «Ещё 15», поиск показывает все', (
    tester,
  ) async {
    connectDemoRegions(20);
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
    );
    Finder region(int id) => find.byKey(ValueKey('region-$id'));

    expect(region(5), findsOneWidget);
    expect(region(6), findsNothing);
    expect(find.text('Ещё 15'), findsOneWidget);

    // «Ещё N» открывает полный список; панель листается.
    await tester.ensureVisible(find.byKey(const ValueKey('region-more')));
    await tester.tap(find.byKey(const ValueKey('region-more')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('region-more')), findsNothing);
    expect(region(20), findsOneWidget);
    await tester.ensureVisible(region(20));
    await tester.tap(region(20));
    await tester.pumpAndSettle();
    expect(demo.cart.state.deliveryRegion?.id, 20);
  });

  testWidgets('поиск района: пустой запрос — все, незнакомый — «нет»', (
    tester,
  ) async {
    connectDemoRegions(20);
    await pumpGlassOrder(
      tester,
      size: glassOrderSizes.last,
      home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('region-search-toggle')),
    );
    await tester.tap(find.byKey(const ValueKey('region-search-toggle')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (var id = 1; id <= 20; id++) {
      expect(find.byKey(ValueKey('region-$id')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('region-not-found')), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('region-search')),
      'такого нет',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('region-not-found')), findsOneWidget);
    expect(find.text('Такого района нет'), findsOneWidget);
    expect(find.byKey(const ValueKey('region-1')), findsNothing);
  });

  for (final height in const [768.0, 710.0]) {
    testWidgets('три знакомых гостя видны под телефоном, высота $height', (
      tester,
    ) async {
      connectDemoGuests(const [
        GuestHit(phone: '+99365112233', name: 'Мерджен', ordersHere: 4),
        GuestHit(phone: '+99365112244', name: 'Ораз', address: 'Мир 3'),
        GuestHit(phone: '+99365112255', name: 'Лейла', ordersHere: 1),
      ]);
      await pumpGlassOrder(
        tester,
        size: Size(1138, height),
        home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
      );
      await tester.enterText(
        find.byKey(const ValueKey('header-phone')),
        '65112',
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);

      // Цифры уступают место списку; все три подсказки над «Готово».
      expect(_pad, findsNothing);
      final done = tester.getRect(
        find.byKey(const ValueKey('order-glass-details-done')),
      );
      expect(find.byType(GlassGuestHit), findsNWidgets(3));
      for (var i = 0; i < 3; i++) {
        final hit = tester.getRect(find.byType(GlassGuestHit).at(i));
        expect(hit.bottom, lessThanOrEqualTo(done.top));
      }

      await tester.tap(find.textContaining('Лейла'));
      await tester.pumpAndSettle();
      expect(find.byType(GlassGuestHit), findsNothing);
      expect(_pad, findsOneWidget);
    });
  }

  for (final size in const [
    Size(1366, 580),
    Size(1024, 580),
    Size(1366, 620),
  ]) {
    testWidgets('панель «Детали» на низком окне ${size.height.toInt()} '
        '(${size.width.toInt()})', (tester) async {
      connectDemoRegions();
      await pumpGlassOrder(
        tester,
        size: size,
        home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
      );
      expect(tester.takeException(), isNull);
      expect(_panel, findsOneWidget);
      // «Готово» целиком на экране.
      final done = tester.getRect(
        find.byKey(const ValueKey('order-glass-details-done')),
      );
      expect(done.bottom, lessThanOrEqualTo(size.height));
      await _details(tester, open: false);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('системная «назад» закрывает панель, потом экран', (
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
        builder: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
      ),
    );
    await tester.pumpAndSettle();
    expect(_panel, findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(find.byType(QuickOrderScreen), findsOneWidget);
    expect(demo.cart.state.isExpanded, isTrue);

    // Панели нет — «назад» уходит с экрана и складывает корзину.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(QuickOrderScreen), findsNothing);
    expect(demo.cart.state.isExpanded, isFalse);
  });

  testWidgets('правка: системная «назад» закрывает панель, потом экран', (
    tester,
  ) async {
    late BuildContext root;
    await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (context) {
        root = context;
        return const Scaffold(body: SizedBox.shrink());
      },
    );
    Navigator.of(root).push(
      MaterialPageRoute<void>(
        builder: (_) => OrderEditScreen(order: demoOrder()),
      ),
    );
    await tester.pumpAndSettle();
    await _details(tester, open: true);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(find.byType(OrderEditScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(OrderEditScreen), findsNothing);
  });

  testWidgets('правка: что будет со счётом, видно и в чеке над «Сохранить»', (
    tester,
  ) async {
    connectDemoRegions();
    await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => OrderEditScreen(order: demoOrder(orderType: 'DELIVERY')),
    );
    // Цена поездки, какая она на коробке, — под адресом.
    expect(find.textContaining('Без района · 23.00 m'), findsOneWidget);

    await _details(tester, open: true);
    await tester.ensureVisible(find.byKey(const ValueKey('region-2')));
    await tester.tap(find.byKey(const ValueKey('region-2')));
    await tester.pumpAndSettle();
    await _details(tester, open: false);
    // Район новый — старой цены рядом с ним нет.
    expect(find.text('Беркарар'), findsOneWidget);
    expect(find.textContaining('Беркарар · 23.00 m'), findsNothing);

    await _details(tester, open: true);
    await tester.tap(find.text('С собой'));
    await tester.pumpAndSettle();
    expect(find.textContaining('уходит из счёта'), findsOneWidget);
    await _details(tester, open: false);
    expect(tester.takeException(), isNull);
    expect(find.textContaining('уходит из счёта'), findsOneWidget);
    expect(find.textContaining('аннулируется'), findsOneWidget);
    expect(find.byKey(const ValueKey('order-glass-save')), findsOneWidget);
  });

  testWidgets('строка чека: у двух порций видна и сумма строки', (
    tester,
  ) async {
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.last,
      home: (_) => const QuickOrderScreen(orderType: OrderType.takeaway),
    );
    demo.cart.add(CartAddProduct(product: demo.dishes.first, quantity: 2));
    await tester.pumpAndSettle();
    expect(find.text('95.00 m за порцию · 190.00 m'), findsOneWidget);

    demo.cart.add(CartAddProduct(product: demo.dishes[3]));
    await tester.pumpAndSettle();
    expect(find.text('60.00 m за порцию'), findsOneWidget);
  });

  testWidgets('пустой чек: с тарифом района итог не пишем, без него — ноль', (
    tester,
  ) async {
    connectDemoRegions();
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
    );
    expect(find.text('Итого'), findsOneWidget);
    expect(find.text('0.00 m'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('region-4')));
    await tester.pumpAndSettle();
    expect(find.text('Итого'), findsNothing);
    expect(find.text('23.00 m'), findsOneWidget);

    demo.cart.add(CartAddProduct(product: demo.dishes.first));
    await tester.pumpAndSettle();
    expect(find.text('Итого'), findsOneWidget);
  });
}

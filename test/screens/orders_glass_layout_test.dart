import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/orders_control_tab_screen.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/console_header.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/join_tables_drawer.dart';
import 'package:tap_console/widgets/pos_order_card.dart';
import 'package:tap_console/widgets/reservations_drawer.dart';

import '../support/orders_glass_demo.dart';

/// Раздел «Заказы» в облике «Стекло»: раскладка без переполнений на трёх
/// окнах кассы и то, что новая оболочка — колонка типов, три инструмента над
/// залом, красная «Новый заказ» — ведёт туда же, куда вели прежние кнопки.
const _sizes = [Size(1366, 768), Size(1138, 710), Size(1024, 768)];

Future<OrdersDemoAsked> _open(
  WidgetTester tester, {
  Size size = const Size(1366, 768),
  bool mayCreate = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final asked = OrdersDemoAsked();
  await tester.pumpWidget(ordersDemoApp(asked: asked, mayCreate: mayCreate));
  await tester.pump();
  await tester.pump();
  return asked;
}

/// Разбирает дерево: карточки стола и заказа держат таймеры, и таймер,
/// переживший тест, роняет его на выходе.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

GlassActionTile _tile(WidgetTester tester, String section) => tester
    .widget<GlassActionTile>(find.byKey(ValueKey('orders-section-$section')));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  for (final size in _sizes) {
    final tag = '${size.width.toInt()}×${size.height.toInt()}';

    testWidgets('каждый раздел помещается в окно $tag', (tester) async {
      await _open(tester, size: size);
      expect(tester.takeException(), isNull, reason: 'зал, $tag');

      await tester.tap(find.text('Все залы'));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'все залы, $tag');

      // Инструменты над залом: поиск разворачивается в ту же строку.
      await tester.tap(find.byKey(const ValueKey('floor-tool-search')));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'поиск стола, $tag');
      await tester.tap(find.byKey(const ValueKey('floor-tool-join')));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'соединить, $tag');

      for (final section in ['delivery', 'takeaway', 'staff', 'all']) {
        await openOrdersSection(tester, section);
        expect(tester.takeException(), isNull, reason: '$section, $tag');
      }

      // Раскрытая карточка — самое широкое, что есть в списке.
      await tester.tap(find.text('№ 14'));
      await tester.pump();
      expect(find.byType(PosOrderCard), findsWidgets);
      expect(tester.takeException(), isNull, reason: 'заказ раскрыт, $tag');

      await openOrdersSection(tester, 'bookings');
      expect(find.byType(ReservationsPanel), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'брони, $tag');

      await openOrdersSection(tester, 'floor');
      await tester.tap(find.text('Основной').first);
      await tester.pump();
      await tester.tap(find.text('160.00 m'), warnIfMissed: false);
      await tester.pump();
      await tester.pump();
      expect(find.text('Счета стола'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'счета стола, $tag');

      await _close(tester);
    });
  }

  testWidgets('колонка типов ведёт в свой раздел и чернит выбранный', (
    tester,
  ) async {
    await _open(tester);
    expect(_tile(tester, 'floor').tone, GlassTileTone.selected);
    // Числа — то, что в работе; красный кружок — то, чего никто не принял.
    expect(_tile(tester, 'floor').count, '15 / 48');
    expect(_tile(tester, 'delivery').count, '7');
    expect(_tile(tester, 'delivery').alert, '2');
    expect(_tile(tester, 'takeaway').alert, isNull);
    expect(_tile(tester, 'bookings').alert, '2');

    await openOrdersSection(tester, 'delivery');
    expect(_tile(tester, 'delivery').tone, GlassTileTone.selected);
    expect(_tile(tester, 'floor').tone, GlassTileTone.glass);
    expect(find.text('Оплачено курьером'), findsOneWidget);

    await openOrdersSection(tester, 'all');
    expect(_tile(tester, 'all').tone, GlassTileTone.selected);
    expect(find.text('Завершён'), findsOneWidget);

    // «Зал» из списка — это возврат к плану.
    await openOrdersSection(tester, 'floor');
    expect(find.byKey(const ValueKey('floor-tool-busy')), findsOneWidget);
    await _close(tester);
  });

  testWidgets('в зале «Новый заказ» спрашивает вид и начинает его', (
    tester,
  ) async {
    final asked = await _open(tester);

    await tester.tap(find.byKey(const ValueKey('orders-new-order')));
    await tester.pumpAndSettle();
    expect(find.text('Какой заказ начать?'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('new-order-type-TAKEAWAY')));
    await tester.pumpAndSettle();
    expect(asked.types, ['TAKEAWAY']);
    expect(asked.tables, isEmpty);
    await _close(tester);
  });

  testWidgets('в списке «Новый заказ» начинает заказ этого вида сразу', (
    tester,
  ) async {
    final asked = await _open(tester);
    await openOrdersSection(tester, 'delivery');

    await tester.tap(find.byKey(const ValueKey('orders-new-order')));
    await tester.pump();
    expect(find.text('Какой заказ начать?'), findsNothing);
    expect(asked.types, ['DELIVERY']);
    await _close(tester);
  });

  testWidgets('у стола «Новый заказ» начинает заказ за этот стол', (
    tester,
  ) async {
    final asked = await _open(tester);
    await tester.tap(find.text('160.00 m'), warnIfMissed: false);
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('orders-new-order')));
    await tester.pump();
    expect(asked.tables.single.id, 't2');
    expect(asked.types, isEmpty);

    // И второй счёт за тем же столом — своей кнопкой, как раньше.
    await tester.tap(find.byKey(const ValueKey('table-new-bill')));
    await tester.pump();
    expect(asked.bills.single.id, 't2');
    await _close(tester);
  });

  testWidgets('без права создавать заказы красной плитки нет нигде', (
    tester,
  ) async {
    await _open(tester, mayCreate: false);
    expect(find.byKey(const ValueKey('orders-new-order')), findsNothing);

    await openOrdersSection(tester, 'takeaway');
    expect(find.byKey(const ValueKey('orders-new-order')), findsNothing);

    await openOrdersSection(tester, 'floor');
    await tester.tap(find.text('160.00 m'), warnIfMissed: false);
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('orders-new-order')), findsNothing);
    expect(find.byKey(const ValueKey('table-new-bill')), findsNothing);
    await _close(tester);
  });

  testWidgets('в бронях красная плитка заводит бронь', (tester) async {
    await _open(tester);
    await openOrdersSection(tester, 'bookings');

    expect(find.text('Новая бронь'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('orders-new-order')));
    await tester.pumpAndSettle();
    // Тот же диалог, что открывала шторка.
    expect(find.text('Когда'), findsOneWidget);
    expect(find.text('До'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('«Занятые» прячет свободные и записанные столы', (tester) async {
    await _open(tester);
    expect(find.text('Свободен'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('floor-tool-busy')));
    await tester.pump();
    expect(find.text('Свободен'), findsNothing);
    expect(find.text('Забронирован'), findsNothing);
    expect(find.text('160.00 m'), findsOneWidget);

    // Второе нажатие возвращает зал целиком.
    await tester.tap(find.byKey(const ValueKey('floor-tool-busy')));
    await tester.pump();
    expect(find.text('Свободен'), findsWidgets);
    await _close(tester);
  });

  testWidgets('поиск оставляет столы с этим названием', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const ValueKey('floor-tool-search')));
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'стол 12');
    await tester.pump();
    expect(find.text('48.75 m'), findsOneWidget);
    expect(find.text('160.00 m'), findsNothing);

    await tester.enterText(find.byType(TextField), 'такого нет');
    await tester.pump();
    expect(find.text('Столы не найдены'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('«Соединить» открывает шторку соединения, а не счёт стола', (
    tester,
  ) async {
    await _open(tester);
    await tester.tap(find.byKey(const ValueKey('floor-tool-join')));
    await tester.pump();
    expect(
      find.text('Нажмите стол, к которому присоединяют остальные'),
      findsOneWidget,
    );

    await tester.tap(find.text('160.00 m'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(JoinTablesDrawer), findsOneWidget);
    // Счёт стола не открылся: экран всё ещё на плане.
    expect(find.text('Счета стола'), findsNothing);
    expect(
      tester
          .widget<OrdersControlTabScreen>(find.byType(OrdersControlTabScreen))
          .onNewTableOrder,
      isNotNull,
    );
    await _close(tester);
  });

  testWidgets('выбранный зал помнится, пока кассир ходит к столу и обратно', (
    tester,
  ) async {
    // Широкое окно: тестовый шрифт вдвое шире настоящего, и на 1366 часть
    // залов ушла бы в «Ещё».
    await _open(tester, size: const Size(2200, 900));
    await tester.tap(find.text('Терраса'));
    await tester.pump();
    expect(find.text('268.00 m'), findsOneWidget);

    await tester.tap(find.text('268.00 m'), warnIfMissed: false);
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byType(GlassBackButton));
    await tester.pump();
    await tester.pump();

    // Снова «Терраса», а не первый зал.
    expect(find.text('268.00 m'), findsOneWidget);
    expect(find.text('160.00 m'), findsNothing);
    await _close(tester);
  });

  // Боевая полоса: касса, смена, кнопка языка, связь и часы — как в проде.
  // Самый тесный случай — 1024 с раскрытой шторкой разделов и туркменскими
  // подписями.
  for (final size in _sizes) {
    for (final lang in ['ru', 'tm']) {
      for (final expanded in [false, true]) {
        final tag =
            '${size.width.toInt()}×${size.height.toInt()}, $lang, '
            'шторка ${expanded ? 'раскрыта' : 'закрыта'}';
        testWidgets('верхняя полоса с боевыми действиями помещается: $tag', (
          tester,
        ) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          addTearDown(() => LanguageProvider.instance.setLanguage('ru'));
          await tester.pumpWidget(
            ordersDemoApp(
              liveTopBar: true,
              sidebarExpanded: expanded,
              lang: lang,
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(find.byType(ConsoleStatusActions), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'зал, $tag');

          for (final section in ['delivery', 'bookings', 'all']) {
            await openOrdersSection(tester, section);
            expect(tester.takeException(), isNull, reason: '$section, $tag');
          }

          // У стола слева ещё и кнопка возврата.
          await openOrdersSection(tester, 'floor');
          await tester.tap(find.text('160.00 m'), warnIfMissed: false);
          await tester.pump();
          await tester.pump();
          expect(find.byType(GlassBackButton), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'стол, $tag');
          await _close(tester);
        });
      }
    }
  }

  testWidgets('смена языка в полосе доходит до того, кто держит экран', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => LanguageProvider.instance.setLanguage('ru'));
    await tester.pumpWidget(ordersDemoApp(liveTopBar: true));
    await tester.pump();
    final screen = tester.widget<OrdersControlTabScreen>(
      find.byType(OrdersControlTabScreen),
    );
    // Параметр есть и доходит до боевой полосы.
    expect(screen.topBarActions, isNull);
    expect(
      tester
          .widget<ConsoleStatusActions>(find.byType(ConsoleStatusActions))
          .onLanguageChanged,
      screen.onLanguageChanged,
    );
    await _close(tester);
  });

  testWidgets('отложенный поиск не догоняет кассира в другом разделе', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final orders = DemoOrders(demoOrders());
    await tester.pumpWidget(ordersDemoApp(provider: orders));
    await tester.pump();
    await openOrdersSection(tester, 'delivery');

    // В списках доставки и «с собой» поиск свёрнут в лупу, как на макете.
    final loupe = find.byKey(const ValueKey('orders-search-open'));
    expect(find.byType(TextField), findsNothing);
    await tester.tap(loupe);
    await tester.pump();
    await tester.enterText(find.byType(TextField), '65 12-34-56');
    // Сразу, не дожидаясь 400 мс, — в другой список.
    await openOrdersSection(tester, 'takeaway');
    await tester.pump(const Duration(milliseconds: 500));

    expect(orders.searches, isEmpty);
    // В новом списке поиск снова свёрнут, а раскрытое поле — пустое.
    expect(find.byType(TextField), findsNothing);
    await tester.tap(loupe);
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );

    // А на месте поиск работает как раньше.
    await tester.enterText(find.byType(TextField), '65 12-34-56');
    await tester.pump(const Duration(milliseconds: 500));
    expect(orders.searches, ['65123456']);
    await _close(tester);
  });

  testWidgets('план возвращается на зал стола, открытого баннером', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final orders = DemoOrders(demoOrders());
    await tester.pumpWidget(ordersDemoApp(provider: orders));
    await tester.pump();
    // Кассир смотрит на «Основной»; баннер зовёт к столу на «Террасе».
    expect(find.text('160.00 m'), findsOneWidget);
    orders.focusOrder(orderId: 'x', tableId: 't22');
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.byType(GlassBackButton), findsOneWidget);

    await tester.tap(find.byType(GlassBackButton));
    await tester.pump();
    await tester.pump();
    expect(find.text('268.00 m'), findsOneWidget);
    expect(find.text('160.00 m'), findsNothing);
    await tester.pump(const Duration(seconds: 7));
    await _close(tester);
  });

  testWidgets('стол ищут по всем залам, и плитка называет свой зал', (
    tester,
  ) async {
    await _open(tester);
    // Открыт «Основной»; стол 22 стоит на «Террасе».
    expect(find.text('268.00 m'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('floor-tool-search')));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'стол 22');
    await tester.pump();

    expect(find.text('268.00 m'), findsOneWidget);
    expect(find.textContaining('Терраса · '), findsOneWidget);

    // Нажатие открывает именно этот стол, в его зале.
    await tester.tap(find.text('268.00 m'), warnIfMissed: false);
    await tester.pump();
    await tester.pump();
    final bar = tester.widget<GlassTopBar>(find.byType(GlassTopBar));
    expect(bar.title, 'Стол 22');
    expect(bar.subtitle, startsWith('Терраса'));
    expect(bar.onBack, isNotNull);
    await _close(tester);
  });

  testWidgets('«Открыть и принять» — только тому, кто может принять', (
    tester,
  ) async {
    await _open(tester, mayCreate: false);
    await openOrdersSection(tester, 'delivery');
    expect(find.text('Открыть и принять'), findsNothing);
    expect(find.text('Открыть'), findsWidgets);
    await _close(tester);

    await _open(tester);
    await openOrdersSection(tester, 'delivery');
    expect(find.text('Открыть и принять'), findsNWidgets(2));
    await _close(tester);
  });
}

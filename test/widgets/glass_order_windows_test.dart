import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/screens/table_time/table_time_sheets.dart';
import 'package:tap_console/utils/glass_layout.dart';
import 'package:tap_console/widgets/courier_drawers.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_order_window_parts.dart';
import 'package:tap_console/widgets/order_view_sheet.dart';
import 'package:tap_console/widgets/split_order_drawer.dart';

import '../support/glass_order_demo.dart';
import '../support/glass_order_windows.dart';

/// Окна заказа в облике «Стекло» на трёх окнах кассы: окно открылось и
/// ничего не бросило — значит, всё поместилось (переполнение в тесте —
/// исключение).
void main() {
  for (final size in glassOrderSizes) {
    final at = '${size.width.toInt()}×${size.height.toInt()}';
    for (final name in glassOrderWindows.keys) {
      testWidgets('окно «$name» помещается в $at', (tester) async {
        await pumpGlassWindow(tester, size: size, name: name);
        expect(tester.takeException(), isNull);
        // Окно — на весь экран, не шторка: рабочая карточка и возврат.
        expect(find.byType(GlassOrderWindow), findsOneWidget);
        expect(find.byType(DsDrawerSheet), findsNothing);
        expect(find.byKey(const ValueKey('order-window-back')), findsOneWidget);
      });

      testWidgets('окно «$name» в рабочем положении помещается в $at', (
        tester,
      ) async {
        await pumpGlassWindow(tester, size: size, name: name);
        await glassWindowPose[name]?.call(tester);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('«Разделить» с выбранной подачей помещается в $at', (
      tester,
    ) async {
      await pumpGlassWindow(tester, size: size, name: 'split');
      await tester.tap(find.byKey(const ValueKey('split-round-1')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Одна главная кнопка на окно, и теперь она живая.
      final confirm = tester.widget<GlassPrimaryButton>(
        find.byKey(const ValueKey('split-order-confirm')),
      );
      expect(confirm.onPressed, isNotNull);
      expect(find.byType(GlassPrimaryButton), findsOneWidget);
    });

    testWidgets('«Счёт»: заходы по одному в ряд на узком окне и по два на '
        'широком, $at', (tester) async {
      await pumpGlassWindow(tester, size: size, name: 'bill');
      final sheet = tester.getRect(
        find.byKey(const ValueKey('order-window-sheet')),
      );
      final first = tester.getRect(find.textContaining('Заказ 1 ·').first);
      final second = tester.getRect(find.textContaining('Заказ 2 ·').first);
      if (GlassLayout.forWidth(size.width).narrow) {
        expect(second.top, greaterThan(first.bottom));
        expect(second.left, first.left);
      } else {
        expect(second.top, first.top);
        expect(second.left, greaterThan(first.right));
      }
      // Повторная печать — на виду и внутри рабочей карточки.
      final reprint = tester.getRect(find.text('Напечатать повторно'));
      expect(reprint.left, greaterThan(sheet.left));
      expect(reprint.right, lessThan(sheet.right));
    });

    testWidgets('«Разделить»: названию блюда — две строки, $at', (
      tester,
    ) async {
      await pumpGlassWindow(tester, size: size, name: 'split');
      final name = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('order-window-sheet')),
          matching: find.text('Салат «Цезарь» с курицей'),
        ),
      );
      expect(name.maxLines, 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('список правил цены окном: общий каркас, правило открывает '
        'редактор, возврат отдаёт «менялось ли», $at', (tester) async {
      await pumpGlassWindow(tester, size: size, name: 'tariffs');
      expect(find.byType(GlassOrderWindow), findsOneWidget);
      expect(find.byType(DsDrawerSheet), findsNothing);
      expect(find.text('Тарифы'), findsOneWidget);
      expect(find.text('Выходные в бильярдной, вечер и ночь'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Вечер'));
      await tester.pumpAndSettle();
      expect(find.byType(TableTariffEditor), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('order-window-back')).last);
      await tester.pumpAndSettle();
      expect(find.byType(TableTariffEditor), findsNothing);
      expect(find.byType(TableTariffsSheet), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('order-window-back')));
      await tester.pumpAndSettle();
      expect(find.byType(TableTariffsSheet), findsNothing);
    });

    for (final name in const ['split', 'bill']) {
      testWidgets('окно «$name»: пока бокс отвечает, уйти нельзя; закрытое '
          'окно чужой экран не снимает, $at', (tester) async {
        final orders = SlowOrders();
        late BuildContext root;
        await pumpGlassOrder(
          tester,
          size: size,
          orders: orders,
          home: (context) {
            root = context;
            return const Scaffold(key: ValueKey('под-окном'));
          },
        );
        glassOrderWindows[name]!(root);
        await tester.pumpAndSettle();
        if (name == 'split') {
          await tester.tap(find.byKey(const ValueKey('split-round-1')));
        } else {
          await tester.tap(find.text('Все заказы одним счётом'));
        }
        await tester.pump();
        await tester.tap(find.byType(GlassPrimaryButton));
        await tester.pump();

        // Запрос идёт: плитка возврата и «Назад» выключены.
        final tile = find.byKey(const ValueKey('order-window-back'));
        final top = find.byKey(const ValueKey('order-window-top-back'));
        expect(tester.widget<GlassActionTile>(tile).onPressed, isNull);
        expect(tester.widget<GlassBackButton>(top).onPressed, isNull);
        await tester.tap(tile, warnIfMissed: false);
        await tester.tap(top, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(GlassOrderWindow), findsOneWidget);

        // Окно всё же сняли (с другой кассы заказ закрыли, экран ушёл) —
        // ответ бокса не должен закрыть то, что под ним.
        Navigator.of(root, rootNavigator: true).pop();
        await tester.pumpAndSettle();
        expect(find.byType(GlassOrderWindow), findsNothing);
        orders.answer.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('под-окном')), findsOneWidget);
        // К новому счёту «Разделить» ведёт всё равно.
        if (name == 'split') expect(orders.focused, 'split-1');
      });
    }

    testWidgets('правило цены: проверки прежние, сохранение отдаёт поля, '
        '$at', (tester) async {
      final api = DemoTariffs();
      bool? saved;
      late BuildContext root;
      await pumpGlassOrder(
        tester,
        size: size,
        home: (context) {
          root = context;
          return const Scaffold();
        },
      );
      showTableTariffEditor(
        root,
        api: api,
        places: demoTariffPlaces,
      ).then((value) => saved = value);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Окно, а не шторка, и поля — в виде макета.
      expect(find.byType(GlassOrderWindow), findsOneWidget);
      expect(find.byType(DsDrawerSheet), findsNothing);
      expect(find.byType(DsField), findsNothing);
      expect(find.byType(GlassWindowField), findsNWidgets(6));
      expect(find.byKey(const ValueKey('tariff-delete')), findsNothing);

      Finder input(String key) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextField),
      );

      // Без названия и цены правило не сохраняется.
      await tester.tap(find.byKey(const ValueKey('tariff-save')));
      await tester.pumpAndSettle();
      expect(api.saved, isEmpty);
      expect(
        find.text('Проверьте название, цену и время: время — как 18:00.'),
        findsOneWidget,
      );

      await tester.enterText(input('tariff-name'), ' Ночь ');
      await tester.enterText(input('tariff-price'), '80,5');
      await tester.enterText(input('tariff-from'), '25:00');
      await tester.tap(find.byKey(const ValueKey('tariff-save')));
      await tester.pumpAndSettle();
      // Время не время — тоже отказ.
      expect(api.saved, isEmpty);

      await tester.enterText(input('tariff-from'), '22:00');
      await tester.enterText(input('tariff-to'), '0200');
      await tester.enterText(input('tariff-min'), '30');
      await tester.enterText(input('tariff-rounding'), '15');
      // Воскресенье снять, один стол VIP выбрать.
      // На низком окне колонка полей листается: день сначала на вид.
      await tester.ensureVisible(find.byKey(const ValueKey('tariff-day-6')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tariff-day-6')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('tariff-scope-table-h2-2')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tariff-scope-table-h2-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tariff-save')));
      await tester.pumpAndSettle();
      expect(api.saved.single, {
        'id': null,
        'name': 'Ночь',
        'hallId': 'h2',
        'tableId': 'h2-2',
        'daysMask': 63,
        'fromMinute': 22 * 60,
        'toMinute': 120,
        'pricePerHour': 80.5,
        'minMinutes': 30,
        'roundingMinutes': 15,
      });
      expect(saved, isTrue);
      expect(find.byType(GlassOrderWindow), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('правило цены: «Убрать» спрашивает и убирает, $at', (
      tester,
    ) async {
      final api = DemoTariffs();
      bool? saved;
      late BuildContext root;
      await pumpGlassOrder(
        tester,
        size: size,
        home: (context) {
          root = context;
          return const Scaffold();
        },
      );
      showTableTariffEditor(
        root,
        api: api,
        tariff: const TableTariff(id: 'r1', name: 'Вечер', pricePerHour: 60),
      ).then((value) => saved = value);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('tariff-delete')));
      await tester.pumpAndSettle();
      expect(find.text('Убрать правило?'), findsOneWidget);
      await tester.tap(find.text('Убрать').last);
      await tester.pumpAndSettle();
      expect(api.deleted, ['r1']);
      expect(saved, isTrue);
    });

    testWidgets('кнопка возврата: «Назад», а с backLabel — куда вернёмся, '
        '$at', (tester) async {
      late BuildContext root;
      await pumpGlassOrder(
        tester,
        size: size,
        orders: DemoOrders(),
        home: (context) {
          root = context;
          return const Scaffold();
        },
      );
      final top = find.byKey(const ValueKey('order-window-top-back'));
      showSplitOrder(root, order: demoRoundsOrder());
      await tester.pumpAndSettle();
      expect(tester.widget<GlassBackButton>(top).label, 'Назад');
      await tester.tap(top);
      await tester.pumpAndSettle();
      expect(find.byType(GlassOrderWindow), findsNothing);

      showSplitOrder(root, order: demoRoundsOrder(), backLabel: 'Заказы');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.widget<GlassBackButton>(top).label, 'Заказы');
      await tester.tap(top);
      await tester.pumpAndSettle();
      expect(find.byType(GlassOrderWindow), findsNothing);
    });

    testWidgets('просмотр заказа: комментарий виден целиком, $at', (
      tester,
    ) async {
      const note =
          'Гость просил позвонить за десять минут до подачи горячего, '
          'счёт разделить на двоих, торт вынести в конце вместе со свечами '
          'и не забыть детский стул к окну';
      late BuildContext root;
      await pumpGlassOrder(
        tester,
        size: size,
        home: (context) {
          root = context;
          return const Scaffold();
        },
      );
      showOrderViewSheet(
        root,
        orderId: 'o1',
        api: DemoOrderApi(note: note),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final text = tester.widget<Text>(find.text(note));
      expect(text.maxLines, isNull);
      expect(text.overflow, isNull);
      // Названия блюд тоже не режутся.
      final dish = tester.widget<Text>(find.text('Салат «Цезарь» с курицей'));
      expect(dish.maxLines, isNull);
    });

    testWidgets('«Курьер»: отметить и «Назначить» отдаёт курьера, $at', (
      tester,
    ) async {
      String? picked = 'нет ответа';
      late BuildContext root;
      await pumpGlassOrder(
        tester,
        size: size,
        home: (context) {
          root = context;
          return const Scaffold();
        },
      );
      showAssignCourierDrawer(
        context: root,
        couriers: const [
          Courier(
            id: 'c1',
            phone: '+99365000001',
            name: 'Довран',
            vehicle: CourierVehicle.bike,
            isActive: true,
            isOnline: true,
            isAvailable: true,
          ),
        ],
      ).then((id) => picked = id);
      await tester.pumpAndSettle();
      // Пока никто не отмечен, назначать некого.
      final button = find.byKey(const ValueKey('courier-pick-confirm'));
      expect(tester.widget<GlassPrimaryButton>(button).onPressed, isNull);
      await tester.tap(find.text('Довран'));
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(picked, 'c1');
      expect(tester.takeException(), isNull);
    });

    testWidgets('«Курьер» с заказом: кто везёт, три суммы, чек; «Снять» '
        'зовёт колбэк и закрывает без выбора, $at', (tester) async {
      String? picked = 'нет ответа';
      var unassigned = 0;
      late BuildContext root;
      await pumpGlassOrder(
        tester,
        size: size,
        home: (context) {
          root = context;
          return const Scaffold();
        },
      );
      showAssignCourierDrawer(
        context: root,
        order: demoDeliveryOrder(),
        delivery: const CourierDelivery(
          orderId: 'o210',
          status: DeliveryRunStatus.pendingAcceptance,
          courier: Courier(
            id: 'c9',
            phone: '+99365000009',
            name: 'Керим',
            vehicle: CourierVehicle.car,
            isActive: true,
            isOnline: true,
            isAvailable: false,
          ),
        ),
        onUnassign: () => unassigned++,
        couriers: const [],
      ).then((id) => picked = id);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Сейчас на заказе'), findsOneWidget);
      expect(find.text('Керим'), findsOneWidget);
      expect(find.text('Ждём ответа курьера'), findsOneWidget);
      // Суммы — те же, что считает панель доставки.
      final money = find.byKey(const ValueKey('courier-money'));
      for (final sum in const ['76.00 m', '96.00 m', '20.00 m']) {
        expect(
          find.descendant(of: money, matching: find.text(sum)),
          findsOneWidget,
        );
      }
      expect(find.byType(GlassWindowCheck), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('courier-unassign')));
      await tester.pumpAndSettle();
      expect(unassigned, 1);
      expect(picked, isNull);
      expect(find.byType(GlassOrderWindow), findsNothing);
    });

    testWidgets('«Курьер» без колбэка снятия и без заказа: ни кнопки, ни сумм, '
        '$at', (tester) async {
      late BuildContext root;
      await pumpGlassOrder(
        tester,
        size: size,
        home: (context) {
          root = context;
          return const Scaffold();
        },
      );
      showAssignCourierDrawer(
        context: root,
        delivery: const CourierDelivery(
          orderId: 'o210',
          status: DeliveryRunStatus.assigned,
          courier: Courier(
            id: 'c9',
            phone: '+99365000009',
            name: 'Керим',
            vehicle: CourierVehicle.car,
            isActive: true,
            isOnline: true,
            isAvailable: false,
          ),
        ),
        couriers: const [],
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('courier-now')), findsOneWidget);
      expect(find.byKey(const ValueKey('courier-unassign')), findsNothing);
      expect(find.byKey(const ValueKey('courier-money')), findsNothing);
      expect(find.byType(GlassWindowCheck), findsNothing);
    });

    testWidgets('«Курьер»: возврат закрывает окно без выбора, $at', (
      tester,
    ) async {
      String? picked = 'нет ответа';
      late BuildContext root;
      await pumpGlassOrder(
        tester,
        size: size,
        home: (context) {
          root = context;
          return const Scaffold();
        },
      );
      showAssignCourierDrawer(
        context: root,
        couriers: const [],
      ).then((id) => picked = id);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('order-window-back')));
      await tester.pumpAndSettle();
      expect(picked, isNull);
      expect(find.byType(GlassOrderWindow), findsNothing);
    });

    testWidgets('«Пересадить»: выбор «Доставка» с адресом помещается в $at', (
      tester,
    ) async {
      await pumpGlassWindow(tester, size: size, name: 'move');
      await tester.tap(find.text('Доставка'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Без адреса пересаживать в доставку нельзя — как и раньше.
      final move = tester.widget<GlassPrimaryButton>(
        find.byType(GlassPrimaryButton),
      );
      expect(move.onPressed, isNull);
    });

    testWidgets('«Пересадить»: стол без известного зала — в первой вкладке, '
        '$at', (tester) async {
      await pumpMoveWindow(
        tester,
        size: size,
        floor: DemoLooseFloor(
          halls: const ['Основной', 'Терраса'],
          tables: const {'1': 'h0', '2': 'h1', '9': 'нет-такого-зала'},
        ),
      );
      expect(tester.takeException(), isNull);
      // Открыт первый зал: его стол и стол, чей зал касса не знает.
      expect(find.byKey(const ValueKey('move-table-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('move-table-9')), findsOneWidget);
      expect(find.byKey(const ValueKey('move-table-2')), findsNothing);
      // И он выбирается, как любой свободный.
      await tester.tap(find.byKey(const ValueKey('move-table-9')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<GlassPrimaryButton>(find.byType(GlassPrimaryButton))
            .onPressed,
        isNotNull,
      );
      // В другом зале его нет.
      await tester.tap(find.text('Терраса').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('move-table-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('move-table-9')), findsNothing);
    });

    testWidgets('«Пересадить»: залов нет — все столы одной сеткой, $at', (
      tester,
    ) async {
      await pumpMoveWindow(
        tester,
        size: size,
        floor: DemoLooseFloor(
          halls: const [],
          tables: const {'1': 'h0', '2': 'h1', '3': ''},
        ),
      );
      expect(tester.takeException(), isNull);
      for (final id in const ['1', '2', '3']) {
        expect(find.byKey(ValueKey('move-table-$id')), findsOneWidget);
      }
      expect(find.byType(GlassTabs<String>), findsNothing);
      expect(find.byKey(const ValueKey('move-no-tables')), findsNothing);
    });

    testWidgets('«Пересадить»: пусто — по открытому залу, вкладки на месте, '
        '$at', (tester) async {
      // В первом зале только свой стол заказа — пересаживать некуда; во
      // втором стол есть.
      await pumpMoveWindow(
        tester,
        size: size,
        floor: DemoLooseFloor(
          halls: const ['VIP', 'Терраса'],
          tables: const {'t-vip-2': 'h0', '2': 'h1'},
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('move-no-tables')), findsOneWidget);
      await tester.tap(find.text('Терраса').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('move-no-tables')), findsNothing);
      expect(find.byKey(const ValueKey('move-table-2')), findsOneWidget);
    });

    testWidgets('«Пересадить»: бронь на виду, но не выбирается, $at', (
      tester,
    ) async {
      await pumpGlassWindow(tester, size: size, name: 'move_hall');
      // Стол 4 забронирован: плитка есть, касание ничего не выбирает.
      await tester.tap(
        find.byKey(const ValueKey('move-table-t4')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<GlassPrimaryButton>(find.byType(GlassPrimaryButton))
            .onPressed,
        isNull,
      );
      // Свободный стол выбирается, и кнопка оживает.
      await tester.tap(find.byKey(const ValueKey('move-table-t11')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<GlassPrimaryButton>(find.byType(GlassPrimaryButton))
            .onPressed,
        isNotNull,
      );
      expect(find.textContaining('Стол 11 · Основной'), findsOneWidget);
      // Вкладка другого зала показывает его столы.
      // На узком окне залы, что не вошли в ряд, лежат под «Ещё».
      if (find.text('Терраса').evaluate().isEmpty) {
        await tester.tap(find.text('Ещё'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Терраса').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('move-table-t-1-2')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

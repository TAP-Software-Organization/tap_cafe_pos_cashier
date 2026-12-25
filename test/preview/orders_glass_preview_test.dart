@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/glass_prefs.dart';

import '../support/orders_glass_demo.dart';
import '../support/preview_fonts.dart';

/// Раздел «Заказы» в облике «Стекло» — настоящий экран на подставных данных,
/// чтобы сравнить его с макетами GlassHall, GlassAllHalls, GlassDelivery,
/// GlassTakeaway, GlassBookings и GlassAllOrders.
///
///   flutter test --tags preview --run-skipped --update-goldens \
///     test/preview/orders_glass_preview_test.dart
const _wide = Size(1366, 768);
const _narrow = Size(1024, 768);

Future<void> _open(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // Мягкие тени, как на устройстве: в тестах Flutter рисует их сплошными.
  debugDisableShadows = false;
  await tester.pumpWidget(ordersDemoApp());
  await tester.pump();
  await tester.pump();
}

/// Снимает экран в файл и возвращает тени как были: тест, который оставил
/// отладочную переменную изменённой, Flutter считает упавшим.
Future<void> _snap(WidgetTester tester, String file) async {
  try {
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  } finally {
    debugDisableShadows = true;
    // Разобрать дерево: карточки стола и заказа держат таймеры.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  for (final (size, tag) in const [(_wide, '1366'), (_narrow, '1024')]) {
    testWidgets('зал, $tag', (tester) async {
      await _open(tester, size);
      await _snap(tester, 'orders_glass_hall_$tag.png');
    });

    testWidgets('все залы, $tag', (tester) async {
      await _open(tester, size);
      await tester.tap(find.text('Все залы'));
      await tester.pump();
      await _snap(tester, 'orders_glass_all_halls_$tag.png');
    });

    testWidgets('доставка, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'delivery');
      await _snap(tester, 'orders_glass_delivery_$tag.png');
    });

    testWidgets('доставка, заказ раскрыт, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'delivery');
      await tester.tap(find.text('№ 11'));
      await tester.pump();
      await _snap(tester, 'orders_glass_delivery_open_$tag.png');
    });

    testWidgets('с собой, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'takeaway');
      await _snap(tester, 'orders_glass_takeaway_$tag.png');
    });

    testWidgets('брони, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'bookings');
      await _snap(tester, 'orders_glass_bookings_$tag.png');
    });

    testWidgets('все заказы, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'all');
      await _snap(tester, 'orders_glass_all_orders_$tag.png');
    });

    testWidgets('доставка, раскрыт заказ с курьером, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'delivery');
      await tester.tap(find.text('№ 9'));
      await tester.pump();
      await _snap(tester, 'orders_glass_delivery_courier_$tag.png');
    });

    testWidgets('окно причины отмены, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'takeaway');
      await tester.tap(find.text('№ 98'));
      await tester.pump();
      await tester.ensureVisible(find.text('Отмена'));
      await tester.pump();
      await tester.tap(find.text('Отмена'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await _snap(tester, 'orders_glass_dialog_cancel_$tag.png');
    });

    testWidgets('окно имени гостя, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'takeaway');
      await tester.tap(find.text('№ 98'));
      await tester.pump();
      await tester.tap(find.text('Изменить имя'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await _snap(tester, 'orders_glass_dialog_name_$tag.png');
    });

    testWidgets('окно новой брони, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'bookings');
      await tester.tap(find.byKey(const ValueKey('orders-new-order')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await _snap(tester, 'orders_glass_dialog_booking_$tag.png');
    });

    testWidgets('брони, «Изменить», $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'bookings');
      await tester.tap(find.byKey(const ValueKey('booking-change')).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await _snap(tester, 'orders_glass_bookings_menu_$tag.png');
    });

    testWidgets('окно состава предзаказа, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'bookings');
      // Третья бронь — Сердар: его предзаказ уже на кухне.
      await tester.tap(find.byKey(const ValueKey('booking-change')).at(2));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const ValueKey('booking-move-viewPreorder')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await _snap(tester, 'orders_glass_dialog_preorder_$tag.png');
    });

    testWidgets('окно «Выдать» из строки, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'takeaway');
      await tester.tap(find.byKey(const ValueKey('order-row-main')).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await _snap(tester, 'orders_glass_dialog_hand_over_$tag.png');
    });

    testWidgets('окно денег курьера из строки, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'delivery');
      await tester.tap(
        find.byKey(const ValueKey('order-row-courier-paid')).last,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await _snap(tester, 'orders_glass_dialog_courier_money_$tag.png');
    });

    testWidgets('окно периода, $tag', (tester) async {
      await _open(tester, size);
      await openOrdersSection(tester, 'all');
      await tester.tap(find.byKey(const ValueKey('orders-date-range')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await _snap(tester, 'orders_glass_dialog_dates_$tag.png');
    });

    testWidgets('окно соединения столов, $tag', (tester) async {
      await _open(tester, size);
      await tester.tap(find.byKey(const ValueKey('floor-tool-join')));
      await tester.pump();
      await tester.tap(find.text('160.00 m'), warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Стол 5'));
      await tester.pump();
      await _snap(tester, 'orders_glass_join_$tag.png');
    });

    testWidgets('счета стола, $tag', (tester) async {
      await _open(tester, size);
      await tester.tap(find.text('160.00 m'), warnIfMissed: false);
      await tester.pump();
      await tester.pump();
      await _snap(tester, 'orders_glass_table_$tag.png');
    });
  }
}

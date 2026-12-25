import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/courier.dart';
import 'package:tap_console/widgets/courier_drawers.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/move_order_drawer.dart';
import 'package:tap_console/widgets/split_order_drawer.dart';
import 'package:tap_console/widgets/void_payment_drawer.dart';

import 'glass_order_demo.dart';

/// Окна заказа, которые открываются своей функцией поверх любого экрана.
/// Имя — оно же часть имени снимка.
final glassOrderWindows = <String, Future<void> Function(BuildContext)>{
  'split': (context) => showSplitOrder(context, order: demoOrder(lines: 7)),
  'move': (context) => showMoveOrderDrawer(context, order: demoOrder()),
  'void': (context) => showVoidPayment(context, order: demoOrder()),
  'courier': (context) => showAssignCourierDrawer(
    context: context,
    couriers: [
      for (final (i, name) in const [
        'Довлет',
        'Керим',
        'Сердар',
        'Батыр',
      ].indexed)
        Courier(
          id: 'c$i',
          phone: '+9936500000$i',
          name: name,
          vehicle: CourierVehicle.values[i % CourierVehicle.values.length],
          isActive: true,
          isOnline: i != 3,
          isAvailable: i.isEven,
        ),
    ],
  ),
};

/// Поднимает пустой экран с сиянием и открывает над ним окно [name].
Future<void> pumpGlassWindow(
  WidgetTester tester, {
  required Size size,
  required String name,
}) async {
  late BuildContext root;
  await pumpGlassOrder(
    tester,
    size: size,
    orders: DemoOrders(),
    home: (context) {
      root = context;
      return const GlassBackground(
        child: Scaffold(backgroundColor: Colors.transparent),
      );
    },
  );
  glassOrderWindows[name]!(root);
  await tester.pumpAndSettle();
}

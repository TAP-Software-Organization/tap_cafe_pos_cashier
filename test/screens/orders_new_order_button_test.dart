import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/blocs/staff_control/staff_control.dart';
import 'package:tap_console/blocs/tables_control/tables_control.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/providers/reservation_provider.dart';
import 'package:tap_console/screens/orders_control_tab_screen.dart';

/// Кнопка «Новый заказ» в списках доставки и «с собой».
///
/// Чтобы принять доставку, кассир шёл в меню, клал блюдо, открывал корзину и
/// переключал в ней тип. Телефон при этом звонил. Кнопка стоит там, где
/// кассир уже смотрит, и говорит экрану снаружи, какой заказ начинать.
///
/// Подписи у кнопки нет — плюс в красном квадрате, — поэтому ищут её по
/// подсказке: она же и объясняет кассиру, что это такое.
///
/// Проверяется и то, что она не показывается тому, кому заказы создавать не
/// разрешено: экран заказов видят и те, кто только смотрит.
class _QuietOrders extends OrderProvider {
  @override
  Future<void> fetchOrders() async {}

  @override
  Future<void> showOrderType(String? orderType, {String? status}) async {}

  @override
  Future<void> showTable(
    String? tableId, {
    bool settledToday = true,
    String? status,
  }) async {}

  @override
  Future<void> loadTableLessCounts() async {}
}

class _Auth extends AuthProvider {
  _Auth({required this.mayCreate});

  final bool mayCreate;

  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000001',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [
      AppPermissions.ordersView,
      if (mayCreate) AppPermissions.ordersCreate,
    ],
  );
}

class _SeededTables extends TablesControlBloc {
  _SeededTables({this.timeOnly = false});

  /// Бильярдный стол: продаётся часами и только часами.
  final bool timeOnly;

  @override
  TablesControlState get state => TablesControlState(
    halls: const [RestaurantHall(id: 'h1', branchId: 'b1', name: 'Зал')],
    tables: [
      RestaurantTable(id: 't1', hallId: 'h1', name: '1', timeOnly: timeOnly),
    ],
  );
}

/// Кому экран сказал начать заказ: виды без стола и столы.
class _Asked {
  final List<String> types = <String>[];
  final List<RestaurantTable> tables = <RestaurantTable>[];
}

Future<_Asked> pump(
  WidgetTester tester, {
  bool mayCreate = true,
  bool timeOnly = false,
}) async {
  final asked = _Asked();

  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  LanguageProvider.instance.setLanguage('ru');

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<OrderProvider>(create: (_) => _QuietOrders()),
        ChangeNotifierProvider<ReservationProvider>(
          create: (_) => ReservationProvider(),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => _Auth(mayCreate: mayCreate),
        ),
        BlocProvider<TablesControlBloc>(
          create: (_) => _SeededTables(timeOnly: timeOnly),
        ),
        BlocProvider<StaffControlBloc>(create: (_) => StaffControlBloc()),
        BlocProvider<CouriersBloc>(create: (_) => CouriersBloc()),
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
          body: OrdersControlTabScreen(
            onNewOrder: asked.types.add,
            onNewTableOrder: asked.tables.add,
          ),
        ),
      ),
    ),
  );
  await tester.pump();

  return asked;
}

/// Открывает список заказов без стола с плана зала.
Future<void> openPile(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).first);
  await tester.pump();
  await tester.pump();
}

/// Открывает счёт стола с плана зала.
///
/// Нажатие ловит карточка целиком, а не номер на ней: номер сам по себе не
/// нажимается — отсюда `warnIfMissed`.
Future<void> openTable(WidgetTester tester, String name) async {
  await tester.tap(find.text(name).first, warnIfMissed: false);
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('доставка начинается из списка доставок', (tester) async {
    final asked = await pump(tester);

    await openPile(tester, 'Доставка');

    expect(find.byTooltip('Новый заказ'), findsOneWidget);

    await tester.tap(find.byTooltip('Новый заказ'));
    await tester.pump();

    expect(asked.types, ['DELIVERY']);
  });

  testWidgets('«с собой» просит свой тип, а не доставку', (tester) async {
    final asked = await pump(tester);

    await openPile(tester, 'С собой');
    await tester.tap(find.byTooltip('Новый заказ'));
    await tester.pump();

    expect(asked.types, ['TAKEAWAY']);
  });

  testWidgets('со стола заказ начинается тем же плюсом', (tester) async {
    // Кассир стоит у стола, на экране уже открыт его счёт. До этого заказ
    // для стола начинали из меню: положить блюдо, открыть корзину и выбрать
    // в ней стол из списка — тот самый, который на экране и так открыт.
    final asked = await pump(tester);

    await openTable(tester, '1');

    expect(find.byTooltip('Новый заказ'), findsOneWidget);

    await tester.tap(find.byTooltip('Новый заказ'));
    await tester.pump();

    expect(asked.tables.single.id, 't1');
    expect(asked.types, isEmpty);
  });

  testWidgets('на бильярде кнопки нет: за ним играют, а не едят', (
    tester,
  ) async {
    // Стол продаётся часами, еда идёт на соседний столик — своим счётом и
    // своим чеком (Расул, 16 дек 2026). Бокс такой заказ не примет, и
    // кнопка, отвечающая отказом, хуже кнопки, которой нет.
    final asked = await pump(tester, timeOnly: true);

    await openTable(tester, '1');

    expect(find.byTooltip('Новый заказ'), findsNothing);
    expect(asked.tables, isEmpty);
  });

  testWidgets('у стола кнопки нет без права создавать заказы', (tester) async {
    final asked = await pump(tester, mayCreate: false);

    await openTable(tester, '1');

    expect(find.byTooltip('Новый заказ'), findsNothing);
    expect(asked.tables, isEmpty);
  });

  testWidgets('без права создавать заказы кнопки нет', (tester) async {
    await pump(tester, mayCreate: false);

    await openPile(tester, 'Доставка');

    expect(find.byTooltip('Новый заказ'), findsNothing);
  });
}

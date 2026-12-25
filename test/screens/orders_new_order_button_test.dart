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
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/screens/table_time/table_game_strip.dart';
import 'package:tap_console/widgets/orders_type_column.dart';

import '../support/table_time_fakes.dart';

/// Кнопка «Новый заказ» в списках доставки и «с собой».
///
/// Чтобы принять доставку, кассир шёл в меню, клал блюдо, открывал корзину и
/// переключал в ней тип. Телефон при этом звонил. Кнопка стоит там, где
/// кассир уже смотрит, и говорит экрану снаружи, какой заказ начинать.
///
/// В облике «Стекло» это красная плитка внизу правой колонки; ищут её по
/// ключу — подпись «Новый заказ» на экране одна, но ключ не зависит от языка.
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
  _SeededTables({this.timeOnly = false, this.sellsTime = false});

  /// Бильярдный стол: продаётся часами и только часами.
  final bool timeOnly;

  /// Часы продаются, но и еда идёт в этот же счёт: караоке-комната.
  final bool sellsTime;

  @override
  TablesControlState get state => TablesControlState(
    halls: const [RestaurantHall(id: 'h1', branchId: 'b1', name: 'Зал')],
    tables: [
      RestaurantTable(
        id: 't1',
        hallId: 'h1',
        name: '1',
        timeOnly: timeOnly,
        sellsTime: timeOnly || sellsTime,
      ),
    ],
  );
}

/// Кому экран сказал начать заказ: виды без стола и столы.
class _Asked {
  final List<String> types = <String>[];
  final List<RestaurantTable> tables = <RestaurantTable>[];
}

TableTimeTile _playingTile() => TableTimeTile(
  tableId: 't1',
  tableName: '1',
  hallId: 'h1',
  hallName: 'Зал',
  sellsTime: true,
  pricePerHour: 40,
  orderId: 'o1',
  orderNumber: 1,
  orderTableId: 't1',
  orderTableName: '1',
  session: TableSessionView(
    id: 's1',
    status: 'RUNNING',
    startedAt: DateTime.now().subtract(const Duration(minutes: 20)),
    resumedAt: DateTime.now().subtract(const Duration(minutes: 20)),
    minutes: 20,
  ),
);

Future<_Asked> pump(
  WidgetTester tester, {
  bool mayCreate = true,
  bool timeOnly = false,
  bool sellsTime = false,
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
          create: (_) =>
              _SeededTables(timeOnly: timeOnly, sellsTime: sellsTime),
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
            tableTimeApi: FakeTableTime(tiles: [_playingTile()]),
            // Правая часть верхней полосы ходит в сеть за связью и ждёт
            // блок смены; здесь проверяется не она.
            topBarActions: const [],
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

/// Разбирает дерево: полоса игры тикает часами, и таймер, переживший тест,
/// роняет его на выходе.
Future<void> closeScreen(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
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

    expect(find.byKey(const ValueKey('orders-new-order')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('orders-new-order')));
    await tester.pump();

    expect(asked.types, ['DELIVERY']);
  });

  testWidgets('«с собой» просит свой тип, а не доставку', (tester) async {
    final asked = await pump(tester);

    await openPile(tester, 'С собой');
    await tester.tap(find.byKey(const ValueKey('orders-new-order')));
    await tester.pump();

    expect(asked.types, ['TAKEAWAY']);
  });

  testWidgets('со стола заказ начинается той же плиткой', (tester) async {
    // Кассир стоит у стола, на экране уже открыт его счёт. До этого заказ
    // для стола начинали из меню: положить блюдо, открыть корзину и выбрать
    // в ней стол из списка — тот самый, который на экране и так открыт.
    final asked = await pump(tester);

    await openTable(tester, '1');

    expect(find.byKey(const ValueKey('orders-new-order')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('orders-new-order')));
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

    expect(find.byKey(const ValueKey('orders-new-order')), findsNothing);
    expect(asked.tables, isEmpty);
    await closeScreen(tester);
  });

  testWidgets('у стола кнопки нет без права создавать заказы', (tester) async {
    final asked = await pump(tester, mayCreate: false);

    await openTable(tester, '1');

    expect(find.byKey(const ValueKey('orders-new-order')), findsNothing);
    expect(asked.tables, isEmpty);
  });

  testWidgets('без права создавать заказы кнопки нет', (tester) async {
    await pump(tester, mayCreate: false);

    await openPile(tester, 'Доставка');

    expect(find.byKey(const ValueKey('orders-new-order')), findsNothing);
  });

  testWidgets('на часовом столе игра стоит сбоку от счёта', (tester) async {
    // Расул, 19 дек 2026. Полосой сверху «Стоп», «Гость уходит» и «Партия»
    // занимали две строки над счётом и съедали его первые карточки — а на
    // бильярде кассир жмёт их чаще, чем читает строки.
    await pump(tester, timeOnly: true);
    await openTable(tester, '1');

    final strip = tester.getRect(find.byType(TableGameStrip));
    final screen = tester.getRect(find.byType(OrdersControlTabScreen));

    // Панель прижата к правому краю списка — дальше стоит только колонка
    // типов заказа, которая в облике «Стекло» есть на каждом экране
    // раздела, — и занимает не весь экран.
    final column = tester.getRect(find.byType(OrdersTypeColumn));
    expect(strip.right, closeTo(column.left - 12, 1));
    expect(strip.width, lessThan(screen.width / 2));
    // И стоит сбоку, а не поперёк: счёту остаётся место слева.
    expect(strip.left, greaterThan(screen.left + screen.width / 2));
    await closeScreen(tester);
  });

  testWidgets('на обычном столе со временем полоса остаётся сверху', (
    tester,
  ) async {
    // Караоке-комнату продают часами и едят в ней же: счёт там длинный, и
    // колонка сбоку отъела бы у него треть ширины ради кнопок, которые
    // жмут дважды за вечер.
    await pump(tester, sellsTime: true);
    await openTable(tester, '1');

    final strip = tester.getRect(find.byType(TableGameStrip));
    final screen = tester.getRect(find.byType(OrdersControlTabScreen));

    expect(strip.width, greaterThan(screen.width / 2));
    await closeScreen(tester);
  });
}

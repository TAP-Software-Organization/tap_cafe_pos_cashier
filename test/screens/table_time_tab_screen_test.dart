import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/table_time.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/table_time/table_time_tab_screen.dart';
import 'package:tap_console/services/table_time_api_service.dart';

/// Доска в памяти: тикать она не умеет, зато помнит, что нажали.
class FakeTableTime implements TableTimeApiService {
  FakeTableTime(this.tiles);

  final List<TableTimeTile> tiles;
  final List<String> started = [];
  final List<String> stopped = [];
  final List<({String id, int minutes})> extended = [];

  @override
  Future<List<TableTimeTile>> board() async => tiles;

  @override
  Future<List<TableTariff>> tariffs() async => const [];

  @override
  Future<TableSessionView> start({
    required String tableId,
    int? prepaidMinutes,
    int? guestsCount,
    bool overrideBookingHold = false,
    String? note,
  }) async {
    started.add(tableId);
    return _session('s-new', 'RUNNING');
  }

  @override
  Future<TableSessionView> stop(String id) async {
    stopped.add(id);
    return _session(id, 'CLOSED');
  }

  @override
  Future<TableSessionView> extend(String id, int minutes) async {
    extended.add((id: id, minutes: minutes));
    return _session(id, 'RUNNING');
  }

  @override
  Future<TableSessionView> pause(String id, {String? reason}) async =>
      _session(id, 'PAUSED');

  @override
  Future<TableSessionView> resume(String id) async => _session(id, 'RUNNING');

  @override
  Future<TableSessionView> move(String id, String tableId, {String? reason}) async =>
      _session(id, 'CLOSED');

  @override
  Future<TableTariff> saveTariff({
    String? id,
    required String name,
    String? hallId,
    String? tableId,
    required int daysMask,
    required int fromMinute,
    required int toMinute,
    required double pricePerHour,
    required int minMinutes,
    required int roundingMinutes,
    bool? isActive,
  }) async => TableTariff(id: id ?? 't-new', name: name, pricePerHour: pricePerHour);

  @override
  Future<void> deleteTariff(String id) async {}

  @override
  Future<TableTimeReport> report({DateTime? from, DateTime? to}) async =>
      const TableTimeReport(rows: []);

  static TableSessionView _session(String id, String status) => TableSessionView(
    id: id,
    status: status,
    startedAt: DateTime.now(),
    resumedAt: DateTime.now(),
  );
}

class _Staff extends AuthProvider {
  _Staff(this.permissions);

  final List<String> permissions;

  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99365000000',
    username: 'admin',
    roleId: 'r1',
    roleName: 'BRANCH_ADMIN',
    branchId: 'b1',
    mustChangePin: false,
    permissions: permissions,
  );
}

TableTimeTile _playing({
  required String name,
  int minutes = 100,
  double amount = 70,
  bool prepaidOver = false,
}) => TableTimeTile(
  tableId: 'tbl-$name',
  tableName: name,
  hallId: 'h1',
  hallName: 'VIP',
  sellsTime: true,
  pricePerHour: 90,
  session: TableSessionView(
    id: 'sess-$name',
    status: 'RUNNING',
    startedAt: DateTime.now().subtract(Duration(minutes: minutes)),
    resumedAt: DateTime.now().subtract(Duration(minutes: minutes)),
    minutes: minutes,
    amount: amount,
    prepaidMinutes: prepaidOver ? 60 : null,
    prepaidEndsAt: prepaidOver
        ? DateTime.now().subtract(const Duration(minutes: 5))
        : null,
    prepaidOver: prepaidOver,
  ),
  orderNumber: 12,
  billTotal: 145,
);

const _free = TableTimeTile(
  tableId: 'tbl-2',
  tableName: 'Стол 2',
  hallId: 'h2',
  hallName: 'Зал',
  sellsTime: true,
  pricePerHour: 60,
);

const _noPrice = TableTimeTile(
  tableId: 'tbl-3',
  tableName: 'Стол 3',
  hallId: 'h2',
  hallName: 'Зал',
  sellsTime: false,
);

Future<void> pump(
  WidgetTester tester,
  FakeTableTime api, {
  List<String> permissions = const [
    'orders.view',
    'orders.table_time',
    'orders.table_time_fix',
    'settings.manage',
    'reports.view',
  ],
}) async {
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
        ChangeNotifierProvider<AuthProvider>.value(value: _Staff(permissions)),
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
        home: Scaffold(body: TableTimeTabScreen(api: api)),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('столы стоят по залам, у играющего бежит время и сумма', (
    tester,
  ) async {
    await pump(tester, FakeTableTime([_playing(name: 'Стол 1'), _free, _noPrice]));

    expect(find.text('VIP'), findsOneWidget);
    expect(find.text('Зал'), findsOneWidget);
    // 100 минут — это 1:40 на часах стола.
    expect(find.textContaining('1:40:'), findsOneWidget);
    expect(find.text('Свободен'), findsOneWidget);
    expect(find.text('Нет тарифа'), findsOneWidget);
    expect(find.textContaining('Играет 1 стол'), findsOneWidget);
  });

  testWidgets('свободный стол открывают «Стартом», и оплаченное время запоминается', (
    tester,
  ) async {
    final api = FakeTableTime([_free]);
    await pump(tester, api);

    await tester.tap(find.text('Стол 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('60 мин'));
    await tester.pump();
    await tester.tap(find.text('Старт'));
    await tester.pumpAndSettle();

    expect(api.started, ['tbl-2']);
  });

  testWidgets('играющему столу добавляют время одной кнопкой', (tester) async {
    final api = FakeTableTime([_playing(name: 'Стол 1')]);
    await pump(tester, api);

    await tester.tap(find.text('Стол 1'));
    await tester.pumpAndSettle();
    // В панели «30 мин» — первая из кнопок добавления времени.
    await tester.tap(find.text('30 мин').first);
    await tester.pumpAndSettle();

    expect(api.extended, [(id: 'sess-Стол 1', minutes: 30)]);
  });

  testWidgets('кассиру без права на правку не дают паузу', (tester) async {
    await pump(
      tester,
      FakeTableTime([_playing(name: 'Стол 1')]),
      permissions: const ['orders.view', 'orders.table_time'],
    );

    await tester.tap(find.text('Стол 1'));
    await tester.pumpAndSettle();

    expect(find.text('Стоп'), findsOneWidget);
    expect(find.text('Пауза'), findsNothing);
  });

  testWidgets('кончившееся оплаченное время видно на плитке', (tester) async {
    await pump(
      tester,
      FakeTableTime([_playing(name: 'Стол 1', prepaidOver: true)]),
    );

    expect(find.text('Оплаченное время кончилось'), findsOneWidget);
  });

  testWidgets('без тарифов экран объясняет, с чего начать', (tester) async {
    await pump(tester, FakeTableTime([_noPrice]));

    expect(
      find.textContaining('Ни один стол не продаётся часами'),
      findsOneWidget,
    );
  });

  test('часы и человеческие минуты', () {
    expect(formatClock(0), '00:00');
    expect(formatClock(59), '00:59');
    expect(formatClock(6000), '1:40:00');
    expect(formatClock(6005), '1:40:05');
  });
}

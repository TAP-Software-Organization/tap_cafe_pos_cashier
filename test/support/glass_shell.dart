import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/shift/shift_bloc.dart';
import 'package:tap_console/blocs/shift/shift_state.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/sync_api_service.dart';
import 'package:tap_console/theme/app_theme.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/console_header.dart';
import 'package:tap_console/widgets/console_sidebar.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_look_panel.dart';
import 'package:tap_console/widgets/shift_status_chip.dart';

// Оболочка кассы без бокса: шторка разделов и верхняя полоса, собранные так
// же, как их собирает `DashboardScreen`, но на подставных данных. Ею
// пользуются тест (`glass_shell_test.dart`) и снимок
// (`test/preview/glass_foundation_preview_test.dart`).

class _Shift extends ShiftBloc {
  _Shift(this._seed);

  final ShiftState _seed;

  @override
  ShiftState get state => _seed;
}

class _Auth extends AuthProvider {
  @override
  AuthUser? get user => const AuthUser(
    id: 'u1',
    phone: '+99365000001',
    username: 'Айна',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [AppPermissions.shiftsClose, AppPermissions.shiftsOpen],
  );
}

class _Sync extends SyncApiService {
  _Sync(this.online);

  final bool online;

  @override
  Future<SyncStatus?> fetchStatus() async =>
      SyncStatus(enabled: true, online: online, pending: 0);
}

/// Что тест видит от оболочки после нажатий.
class ShellHandle {
  bool expanded = false;
  DashboardTab selected = DashboardTab.orders;
  int logouts = 0;
}

/// Все разделы, какие видит владелец, — тринадцать: самый тесный случай.
const allTabs = DashboardTab.values;

Widget shellApp({required Widget home}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<LanguageProvider>.value(
      value: LanguageProvider.instance,
    ),
    ChangeNotifierProvider<AuthProvider>(create: (_) => _Auth()),
    BlocProvider<ShiftBloc>(
      create: (_) => _Shift(
        ShiftState(
          currentShift: Shift(
            id: 's1',
            branchId: 'b1',
            openedBy: 'u1',
            openedAt: DateTime(2026, 12, 25, 9, 2),
            openingCash: 0,
            status: 'OPEN',
          ),
        ),
      ),
    ),
  ],
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    locale: const Locale('ru'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  ),
);

/// Оболочка: шторка слева, полоса сверху, [body] в середине.
class GlassShellDemo extends StatefulWidget {
  const GlassShellDemo({
    super.key,
    this.handle,
    this.expanded = false,
    this.selected = DashboardTab.orders,
    this.ordersBadge = 0,
    this.basket,
    this.online = true,
    this.tabs = allTabs,
    this.showHeader = true,
    this.body,
  });

  final ShellHandle? handle;
  final bool expanded;
  final DashboardTab selected;
  final int ordersBadge;
  final int? basket;
  final bool online;
  final List<DashboardTab> tabs;
  final bool showHeader;
  final Widget? body;

  @override
  State<GlassShellDemo> createState() => _GlassShellDemoState();
}

class _GlassShellDemoState extends State<GlassShellDemo> {
  late final ShellHandle _handle = (widget.handle ?? ShellHandle())
    ..expanded = widget.expanded
    ..selected = widget.selected;
  late final _sync = _Sync(widget.online);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: Row(
          children: [
            ConsoleSidebar(
              expanded: _handle.expanded,
              onToggleExpanded: () =>
                  setState(() => _handle.expanded = !_handle.expanded),
              selectedTab: _handle.selected,
              visibleTabs: widget.tabs,
              onTabSelected: (tab) => setState(() => _handle.selected = tab),
              ordersBadge: widget.ordersBadge,
              onLogout: () => _handle.logouts++,
            ),
            Expanded(
              child: Column(
                children: [
                  if (widget.showHeader)
                    ConsoleHeader(
                      tab: _handle.selected,
                      basketCount: widget.basket,
                      onBasketPressed: () {},
                      syncApi: _sync,
                    ),
                  const ShiftClosedBanner(),
                  Expanded(child: widget.body ?? const SizedBox.expand()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<ShellHandle> pumpShell(
  WidgetTester tester, {
  required Size size,
  bool expanded = false,
  DashboardTab selected = DashboardTab.orders,
  int ordersBadge = 0,
  int? basket,
  bool online = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final handle = ShellHandle();
  await tester.pumpWidget(
    shellApp(
      home: GlassShellDemo(
        // Новый ключ на каждый вызов: второй pumpShell в том же тесте
        // должен собрать оболочку заново, а не унаследовать состояние.
        key: UniqueKey(),
        handle: handle,
        expanded: expanded,
        selected: selected,
        ordersBadge: ordersBadge,
        basket: basket,
        online: online,
      ),
    ),
  );
  // Первый ответ о связи приходит после первого кадра.
  await tester.pump();
  await tester.pump();
  return handle;
}

Future<void> pumpLookPanel(
  WidgetTester tester, {
  required GlassPrefs prefs,
}) async {
  tester.view.physicalSize = const Size(900, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    shellApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: GlassLookPanel(key: UniqueKey(), prefs: prefs),
        ),
      ),
    ),
  );
  await tester.pump();
}

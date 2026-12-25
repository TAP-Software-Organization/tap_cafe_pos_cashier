import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:tap_console/blocs/shift/shift_bloc.dart';
import 'package:tap_console/blocs/shift/shift_state.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/theme/app_theme.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import 'glass_shell.dart';

// Разделы управления (склад, меню, управление, настройки) в оболочке кассы
// на подставных данных: для тестов раскладки и снимков `test/preview`.

/// Три окна, в которых проверяется каждый экран.
const sectionWide = Size(1366, 768);
const sectionShort = Size(1138, 710);
const sectionNarrow = Size(1024, 768);
const sectionSizes = [sectionWide, sectionShort, sectionNarrow];

String sizeTag(Size size) => '${size.width.toInt()}×${size.height.toInt()}';

class FakeAuth extends AuthProvider {
  FakeAuth(this.permissions, {this.name = 'Айна', this.id = 'u1'});

  final List<String> permissions;
  final String name;
  final String id;

  @override
  AuthUser? get user => AuthUser(
    id: id,
    phone: '+99365000001',
    username: name,
    roleId: 'r1',
    roleName: 'OWNER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: permissions,
  );
}

class _Shift extends ShiftBloc {
  _Shift(this._seed);

  final ShiftState _seed;

  @override
  ShiftState get state => _seed;
}

/// Все права сразу — владелец: самый тесный случай любого экрана.
const ownerPermissions = [
  AppPermissions.reportsView,
  AppPermissions.menuView,
  AppPermissions.menuManage,
  AppPermissions.menuSetActive,
  AppPermissions.ordersCreate,
  AppPermissions.ordersView,
  AppPermissions.stockView,
  AppPermissions.stockMove,
  AppPermissions.stockManage,
  AppPermissions.tablesManage,
  AppPermissions.settingsManage,
  AppPermissions.iamManageUsers,
  AppPermissions.deliveryAssign,
  AppPermissions.paymentsCapture,
  AppPermissions.accountingView,
  AppPermissions.shiftsOpen,
  AppPermissions.shiftsClose,
  'promotions.manage',
];

/// Приложение с темой кассы, языком и тем, кто вошёл; [providers] — блоки и
/// провайдеры самого экрана.
Widget sectionApp({
  required Widget home,
  List<String> permissions = ownerPermissions,
  List<SingleChildWidget> providers = const [],
}) => MultiProvider(
  // Новый ключ на каждый вызов: второй pump в том же тесте должен завести
  // провайдеры заново, иначе «кто вошёл» остался бы от первого.
  key: UniqueKey(),
  providers: [
    ChangeNotifierProvider<LanguageProvider>.value(
      value: LanguageProvider.instance,
    ),
    ChangeNotifierProvider<AuthProvider>(create: (_) => FakeAuth(permissions)),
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
    ...providers,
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

/// Раздел [body] в оболочке: шторка слева, полоса заголовка сверху — так,
/// как его показывает `DashboardScreen`.
Future<void> pumpSection(
  WidgetTester tester, {
  required Size size,
  required DashboardTab tab,
  required Widget body,
  List<String> permissions = ownerPermissions,
  List<SingleChildWidget> providers = const [],
  bool soft = false,
  bool settle = true,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  GlassPrefs.instance.resetForTest();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  // Для снимка тени нужны мягкие; вернуть переменную обязан `snapSection`.
  if (soft) debugDisableShadows = false;

  await tester.pumpWidget(
    sectionApp(
      permissions: permissions,
      providers: providers,
      home: GlassShellDemo(
        key: UniqueKey(),
        selected: tab,
        tabs: visibleDashboardTabs(FakeAuth(permissions).user),
        body: body,
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump();
  }
}

/// Экран без оболочки — формы во весь экран (приход, списание, пересчёт).
Future<void> pumpBare(
  WidgetTester tester, {
  required Size size,
  required Widget home,
  List<String> permissions = ownerPermissions,
  List<SingleChildWidget> providers = const [],
  bool soft = false,
  bool settle = true,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  GlassPrefs.instance.resetForTest();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  if (soft) debugDisableShadows = false;

  await tester.pumpWidget(
    sectionApp(
      permissions: permissions,
      providers: providers,
      home: GlassBackground(
        child: Scaffold(backgroundColor: Colors.transparent, body: home),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Снимает экран в файл и возвращает тени как были: тест, который оставил
/// отладочную переменную изменённой, Flutter считает упавшим.
Future<void> snapSection(String file) async {
  try {
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  } finally {
    debugDisableShadows = true;
  }
}

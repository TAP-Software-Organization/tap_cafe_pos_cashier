import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:tap_console/blocs/couriers/couriers_bloc.dart';
import 'package:tap_console/blocs/staff_control/staff_control.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/models/courier.dart';
import 'package:tap_console/models/iam_permission.dart';
import 'package:tap_console/models/iam_role.dart';
import 'package:tap_console/models/staff_member.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/staff_control/staff_control_tab_screen.dart';
import 'package:tap_console/screens/staff_control/staff_edit_drawer.dart';
import 'package:tap_console/screens/staff_control/staff_role_filter.dart';
import 'package:tap_console/screens/staff_control/staff_row.dart';
import 'package:tap_console/services/couriers_api_service.dart';
import 'package:tap_console/services/iam_api_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';

/// Фильтры экрана «Сотрудники» на данных Алтына: тринадцать ролей от бокса,
/// люди на четырёх, курьеров ноль, управляющий с двумя ролями сразу.
///
/// Экран показывал чип на каждую роль бокса (девять из них открывались в «Нет
/// сотрудников с этой ролью»), держал чип «Курьеры» без единого курьера и
/// ставил человека с двумя назначениями двумя строками — пять человек
/// выглядели шестью.

/// Что бокс отдаёт экрану. `fetchStaff` отвечает строками назначений, как
/// настоящий бокс: человек с двумя ролями приходит дважды.
class _FakeIam extends IamApiService {
  _FakeIam({this.staff = const [], this.roles = const []});

  final List<StaffMember> staff;
  final List<IamRole> roles;

  @override
  Future<List<StaffMember>> fetchStaff() async => staff;

  @override
  Future<List<IamRole>> fetchRoles() async => roles;

  @override
  Future<List<IamPermission>> fetchPermissions() async => const [];
}

class _FakeCouriers extends CouriersApiService {
  _FakeCouriers([this.couriers = const []]);

  final List<Courier> couriers;

  @override
  Future<List<Courier>> fetchCouriers({bool includeInactive = false}) async =>
      couriers;
}

class _Auth extends AuthProvider {
  _Auth({this.permissions = const [AppPermissions.deliveryAssign]});

  final List<String> permissions;

  @override
  AuthUser? get user => AuthUser(
    id: 'u-me',
    phone: '+99361200010',
    username: 'Admin',
    roleId: 'r-admin',
    roleName: 'BRANCH_ADMIN',
    branchId: 'b1',
    mustChangePin: false,
    permissions: permissions,
  );
}

IamRole _role(String id, String name) =>
    IamRole(id: id, name: name, scope: 'BRANCH', permissions: const []);

/// Одна строка назначения — ровно то, что отдаёт `GET /staff`.
StaffMember _row(String id, String name, String roleId, String roleName) =>
    StaffMember(
      id: id,
      phone: '+9936500000$id',
      username: name,
      isActive: true,
      mustChangePin: false,
      roleId: roleId,
      roleName: roleName,
    );

Courier _courier() => const Courier(
  id: 'c1',
  phone: '+99365000099',
  name: 'Merdan',
  vehicle: CourierVehicle.bike,
  isActive: true,
  isOnline: true,
  isAvailable: true,
);

/// Роли филиала у Алтына: заняты четыре, остальные бокс отдаёт просто потому,
/// что они активны.
final _altynRoles = [
  _role('r-waiter', 'WAITER'),
  _role('r-admin', 'BRANCH_ADMIN'),
  _role('r-cashier', 'CASHIER'),
  _role('r-keeper', 'STOREKEEPER'),
  _role('r-accountant', 'ACCOUNTANT'),
  _role('r-chef', 'CHEF'),
];

/// Люди Алтына: пять человек, шесть назначений — управляющий держит
/// BRANCH_ADMIN и STOREKEEPER в одном филиале.
final _altynStaff = [
  _row('1', 'Altyn Waiter', 'r-waiter', 'WAITER'),
  _row('2', 'Altyn Manager', 'r-admin', 'BRANCH_ADMIN'),
  _row('2', 'Altyn Manager', 'r-keeper', 'STOREKEEPER'),
  _row('3', 'Altyn Cashier', 'r-cashier', 'CASHIER'),
];

Future<void> _pump(
  WidgetTester tester, {
  List<StaffMember>? staff,
  List<IamRole>? roles,
  List<Courier> couriers = const [],
  AuthProvider? as,
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final staffBloc = StaffControlBloc(
    apiService: _FakeIam(
      staff: staff ?? _altynStaff,
      roles: roles ?? _altynRoles,
    ),
  );
  final couriersBloc = CouriersBloc(apiService: _FakeCouriers(couriers));
  addTearDown(staffBloc.close);
  addTearDown(couriersBloc.close);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>.value(value: as ?? _Auth()),
        BlocProvider<StaffControlBloc>.value(value: staffBloc),
        BlocProvider<CouriersBloc>.value(value: couriersBloc),
      ],
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: StaffControlTabScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // Полоса с таймером «кто на смене» переживает тест, если дерево не снять.
  addTearDown(() => tester.pumpWidget(const SizedBox()));
}

/// Роли в фильтре, слева направо. Фильтр — таблетки; что не вошло в ряд,
/// лежит под «Ещё», поэтому состав читаем из самого фильтра, а не с экрана.
List<String> _roles(WidgetTester tester) {
  final tabs = find.descendant(
    of: find.byType(StaffRoleFilter),
    matching: find.byWidgetPredicate((w) => w is GlassTabs<String?>),
  );
  if (tabs.evaluate().isEmpty) return const [];
  return [
    for (final tab in tester.widget<GlassTabs<String?>>(tabs).tabs) tab.label,
  ];
}

/// Выбирает роль: касанием таблетки или, если она ушла под «Ещё», — из
/// списка.
Future<void> _pick(WidgetTester tester, String label) async {
  final onScreen = find.descendant(
    of: find.byType(StaffRoleFilter),
    matching: find.text(label),
  );
  if (onScreen.evaluate().isEmpty) {
    await tester.tap(
      find.descendant(
        of: find.byType(StaffRoleFilter),
        matching: find.byIcon(Icons.expand_more),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
  } else {
    await tester.tap(onScreen);
  }
  await tester.pumpAndSettle();
}

void main() {
  group('полоса фильтров', () {
    testWidgets('чипы только на роли, под которыми кто-то работает', (
      tester,
    ) async {
      await _pump(tester);

      expect(_roles(tester), contains('Все'));
      expect(_roles(tester), contains('Официант'));
      expect(_roles(tester), contains('Администратор'));
      expect(_roles(tester), contains('Кассир'));
      expect(_roles(tester), contains('Складовщик'));
      // Эти роли бокс отдаёт, но людей на них нет.
      expect(_roles(tester), isNot(contains('Бухгалтер')));
      expect(_roles(tester), isNot(contains('Шеф-повар')));
    });

    testWidgets('одна роль и ни одного курьера — полосы нет вовсе', (
      tester,
    ) async {
      await _pump(
        tester,
        staff: [
          _row('1', 'Altyn Waiter', 'r-waiter', 'WAITER'),
          _row('2', 'Altyn Waiter 2', 'r-waiter', 'WAITER'),
        ],
      );

      expect(find.byType(StaffRoleFilter), findsNothing);
      expect(find.byType(StaffRowCard), findsNWidgets(2));
    });

    testWidgets('выбранная роль фильтрует список', (tester) async {
      await _pump(tester);
      await _pick(tester, 'Кассир');
      await tester.pumpAndSettle();

      expect(find.byType(StaffRowCard), findsOneWidget);
      expect(find.text('Altyn Cashier'), findsOneWidget);
      expect(find.text('Нет сотрудников с этой ролью.'), findsNothing);
    });
  });

  group('чип «Курьеры»', () {
    testWidgets('без курьеров его нет', (tester) async {
      await _pump(tester);
      expect(_roles(tester), isNot(contains('Курьеры')));
    });

    testWidgets('появляется, когда курьер есть', (tester) async {
      await _pump(tester, couriers: [_courier()]);
      expect(_roles(tester), contains('Курьеры'));
    });

    testWidgets('без права на доставку его нет даже при курьерах', (
      tester,
    ) async {
      // Курьеров без этого права вовсе не грузят, так что чипу тем более
      // нечего показывать.
      await _pump(
        tester,
        couriers: [_courier()],
        as: _Auth(permissions: const []),
      );
      expect(_roles(tester), isNot(contains('Курьеры')));
    });
  });

  group('человек с двумя ролями', () {
    testWidgets('стоит одной строкой и показывает обе роли', (tester) async {
      await _pump(tester);

      // Четыре назначения — три человека.
      expect(find.byType(StaffRowCard), findsNWidgets(3));
      expect(find.text('Altyn Manager'), findsOneWidget);

      final badges = find.descendant(
        of: find.byType(StaffRowCard),
        matching: find.byType(GlassChip),
      );
      final labels = tester
          .widgetList<GlassChip>(badges)
          .map((badge) => badge.label)
          .toList();
      expect(labels, containsAll(['Администратор', 'Складовщик']));
    });

    testWidgets('попадает в фильтр по любой из своих ролей', (tester) async {
      await _pump(tester);

      await _pick(tester, 'Администратор');
      await tester.pumpAndSettle();
      expect(find.text('Altyn Manager'), findsOneWidget);
      expect(find.byType(StaffRowCard), findsOneWidget);

      await _pick(tester, 'Складовщик');
      await tester.pumpAndSettle();
      expect(find.text('Altyn Manager'), findsOneWidget);
      expect(find.byType(StaffRowCard), findsOneWidget);
    });

    testWidgets('в карточке роль не меняют — её правит бокс наугад', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text('Altyn Manager'));
      await tester.pumpAndSettle();

      expect(find.byType(StaffEditDrawer), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(StaffEditDrawer),
          matching: find.byType(DsPickerField<String>),
        ),
        findsNothing,
      );
      expect(find.text('Роли'), findsOneWidget);
    });

    testWidgets('человеку с одной ролью карточка выбор оставляет', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text('Altyn Cashier'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(StaffEditDrawer),
          matching: find.byType(DsPickerField<String>),
        ),
        findsOneWidget,
      );
    });
  });

  group('groupStaffAssignments', () {
    test('сводит назначения в людей, порядок строк сохраняя', () {
      final people = groupStaffAssignments(_altynStaff);

      expect(people.map((p) => p.id).toList(), ['1', '2', '3']);
      final manager = people[1];
      expect(manager.roles.map((r) => r.name).toList(), [
        'BRANCH_ADMIN',
        'STOREKEEPER',
      ]);
      expect(manager.hasRoleId('r-keeper'), isTrue);
      expect(manager.hasRoleNamed('branch_admin'), isTrue);
      expect(manager.roleId, 'r-admin');
    });

    test('повторная строка того же назначения роль не удваивает', () {
      final people = groupStaffAssignments([
        _row('1', 'Altyn Waiter', 'r-waiter', 'WAITER'),
        _row('1', 'Altyn Waiter', 'r-waiter', 'WAITER'),
      ]);

      expect(people, hasLength(1));
      expect(people.single.roles, hasLength(1));
    });
  });
}

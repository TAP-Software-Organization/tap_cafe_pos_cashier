import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/models.dart';

/// Матрица «право → раздел шторки и вкладка в нём» после перестройки
/// 25 дек 2026:
///
///  * «Меню» = настройки меню (прежнее «Управление») + «Витрина» (прежняя
///    вкладка «Меню»);
///  * «Управление» = «Сотрудники» + «Залы и столы» (прежний раздел
///    «Сотрудники»);
///  * отдельного раздела «Сотрудники» нет.
///
/// Главное требование: каждый подраздел виден ровно тем, кому был виден его
/// прежний раздел. Поэтому прежние правила записаны здесь заново, как они
/// стояли в `DashboardScreen._visibleTabs`, `MenuControlTabScreen` и
/// `StaffControlTabScreen` до перестройки, и новые сверяются с ними на всех
/// сочетаниях прав, от которых зависят переехавшие разделы.

AuthUser _user(Iterable<String> permissions) => AuthUser(
  id: 'u',
  phone: '+99365000000',
  username: 'Тест',
  roleId: 'r',
  roleName: 'ROLE',
  branchId: 'b',
  mustChangePin: false,
  permissions: permissions.toList(),
);

// ---------------------------------------------------------------- как было

/// Прежние разделы шторки, именами: так тест не зависит от нынешнего enum.
List<String> _oldTabs(AuthUser u) => [
  if (u.canViewReports) 'summary',
  if (u.canOpenReports) 'reports',
  if (u.canViewMenu) 'menu',
  if (u.canViewOrders) 'orders',
  if (u.canViewOrders) 'guests',
  if (u.canViewStock) 'stock',
  if (u.canOpenSettings) 'settings',
  if (u.canViewMenu || u.canManageSettings) 'printers',
  if (u.canManageStaff) 'staff',
  if (u.hasPermission('promotions.manage')) 'promotions',
  if (u.canSeeDebts) 'debts',
  if (u.canViewReports) 'review',
  if (u.canSeeAccounting) 'accounting',
];

/// Прежние вкладки «Управления» (`MenuControlTabScreen._visibleSections`).
List<String> _oldManageSections(AuthUser u) => [
  if (u.canManageMenu || u.canSetActive) 'categories',
  if (u.canManageMenu) 'extras',
  if (u.canManageMenu || u.canSetActive) 'combos',
];

/// Прежние вкладки «Сотрудников»: обе, без условий.
const _oldStaffSections = ['staff', 'halls'];

// ------------------------------------------------------------------ тесты

/// Права, от которых зависят переехавшие разделы и их соседи.
const _relevant = [
  AppPermissions.menuView,
  AppPermissions.ordersCreate,
  AppPermissions.menuManage,
  AppPermissions.menuSetActive,
  AppPermissions.tablesManage,
  AppPermissions.settingsManage,
  AppPermissions.iamManageUsers,
  AppPermissions.ordersView,
  AppPermissions.reportsView,
  AppPermissions.stockView,
];

Iterable<List<String>> _allCombinations() sync* {
  for (var mask = 0; mask < (1 << _relevant.length); mask++) {
    yield [
      for (var i = 0; i < _relevant.length; i++)
        if (mask & (1 << i) != 0) _relevant[i],
    ];
  }
}

List<String> _names(Iterable<Enum> values) => [for (final v in values) v.name];

void main() {
  group('кто что видит — на всех сочетаниях прав', () {
    test('«Управление» = прежний раздел «Сотрудники», с теми же вкладками', () {
      for (final perms in _allCombinations()) {
        final u = _user(perms);
        final hadStaff = _oldTabs(u).contains('staff');
        final tabs = visibleDashboardTabs(u);

        expect(
          tabs.contains(DashboardTab.settings),
          hadStaff,
          reason: 'права: $perms',
        );
        expect(
          _names(visibleManageSubsections(u)),
          hadStaff ? _oldStaffSections : isEmpty,
          reason: 'права: $perms',
        );
      }
    });

    test('вкладки настроек меню видны ровно тем, кому были видны '
        'в прежнем «Управлении»', () {
      for (final perms in _allCombinations()) {
        final u = _user(perms);
        final old = _oldTabs(u).contains('settings')
            ? _oldManageSections(u)
            : const <String>[];
        final now = _names(
          visibleMenuSubsections(u),
        ).where((s) => s != 'showcase').toList();

        expect(now, old, reason: 'права: $perms');
      }
    });

    test(
      '«Витрина» видна ровно тем, кому была видна прежняя вкладка «Меню»',
      () {
        for (final perms in _allCombinations()) {
          final u = _user(perms);
          expect(
            visibleMenuSubsections(u).contains(MenuSubsection.showcase),
            _oldTabs(u).contains('menu'),
            reason: 'права: $perms',
          );
        }
      },
    );

    test('раздел «Меню» есть тогда и только тогда, когда в нём есть '
        'хотя бы одна вкладка', () {
      for (final perms in _allCombinations()) {
        final u = _user(perms);
        expect(
          visibleDashboardTabs(u).contains(DashboardTab.menu),
          visibleMenuSubsections(u).isNotEmpty,
          reason: 'права: $perms',
        );
        // И «Меню» было у всякого, у кого была прежняя вкладка «Меню» или
        // непустое «Управление», — никто раздел не потерял.
        expect(
          visibleDashboardTabs(u).contains(DashboardTab.menu),
          _oldTabs(u).contains('menu') || _oldManageSections(u).isNotEmpty,
          reason: 'права: $perms',
        );
      }
    });

    test('остальные разделы — те же и в том же порядке', () {
      const moved = {'menu', 'settings', 'staff'};
      for (final perms in _allCombinations()) {
        final u = _user(perms);
        expect(
          _names(visibleDashboardTabs(u)).where((t) => !moved.contains(t)),
          _oldTabs(u).where((t) => !moved.contains(t)),
          reason: 'права: $perms',
        );
      }
    });

    test('раздела «Сотрудники» в шторке нет ни у кого', () {
      expect(_names(DashboardTab.values), isNot(contains('staff')));
    });

    test('единственное, что исчезло: пустое «Управление» у того, у кого '
        'нет прав на меню', () {
      // tables.manage или settings.manage без прав на меню открывали
      // прежнее «Управление», а в нём стояло «No settings available».
      for (final perms in _allCombinations()) {
        final u = _user(perms);
        final hadEmptyManage =
            _oldTabs(u).contains('settings') && _oldManageSections(u).isEmpty;
        if (!hadEmptyManage) continue;
        expect(
          _names(visibleMenuSubsections(u)).where((s) => s != 'showcase'),
          isEmpty,
          reason: 'права: $perms',
        );
      }
    });
  });

  group('по ролям', () {
    test('только сотрудники: «Управление» с вкладками сотрудников и залов, '
        'меню нет', () {
      final u = _user([AppPermissions.iamManageUsers]);
      expect(visibleDashboardTabs(u), [DashboardTab.settings]);
      expect(visibleManageSubsections(u), [
        ManageSubsection.staff,
        ManageSubsection.halls,
      ]);
      expect(visibleMenuSubsections(u), isEmpty);
    });

    test('только правка меню: «Меню» с категориями, добавками и комбо, '
        '«Управления» нет', () {
      final u = _user([AppPermissions.menuManage]);
      expect(visibleDashboardTabs(u), [DashboardTab.menu]);
      expect(visibleMenuSubsections(u), [
        MenuSubsection.categories,
        MenuSubsection.extras,
        MenuSubsection.combos,
      ]);
      expect(visibleManageSubsections(u), isEmpty);
    });

    test('только «в продаже / снято»: категории и комбо, добавок нет', () {
      final u = _user([AppPermissions.menuSetActive]);
      expect(visibleMenuSubsections(u), [
        MenuSubsection.categories,
        MenuSubsection.combos,
      ]);
    });

    test('кассир: «Меню» с одной витриной, «Управления» нет', () {
      final u = _user([
        AppPermissions.ordersCreate,
        AppPermissions.ordersView,
        AppPermissions.paymentsCapture,
        AppPermissions.shiftsOpen,
        AppPermissions.shiftsClose,
      ]);
      expect(visibleDashboardTabs(u), [
        DashboardTab.menu,
        DashboardTab.orders,
        DashboardTab.guests,
        DashboardTab.printers,
        DashboardTab.debts,
      ]);
      expect(visibleMenuSubsections(u), [MenuSubsection.showcase]);
      expect(visibleManageSubsections(u), isEmpty);
    });

    test('только просмотр меню: «Меню» с витриной и «Настройки системы»', () {
      final u = _user([AppPermissions.menuView]);
      expect(visibleDashboardTabs(u), [
        DashboardTab.menu,
        DashboardTab.printers,
      ]);
      expect(visibleMenuSubsections(u), [MenuSubsection.showcase]);
    });

    test('только залы и столы: как и раньше, ни «Управления» с залами, '
        'ни настроек меню', () {
      // Залы открывал раздел «Сотрудники» (iam.manage_users), а не
      // tables.manage; прежнее «Управление» у такого человека было пустым.
      final u = _user([AppPermissions.tablesManage]);
      expect(visibleDashboardTabs(u), isEmpty);
      expect(visibleManageSubsections(u), isEmpty);
    });

    test('владелец видит двенадцать разделов в порядке шторки', () {
      final u = _user([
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
        'promotions.manage',
        AppPermissions.paymentsCapture,
        AppPermissions.accountingView,
      ]);
      expect(visibleDashboardTabs(u), DashboardTab.values);
      expect(visibleMenuSubsections(u), MenuSubsection.values);
      expect(visibleManageSubsections(u), ManageSubsection.values);
    });

    test('без входа разделов нет', () {
      expect(visibleDashboardTabs(null), isEmpty);
      expect(visibleMenuSubsections(null), isEmpty);
      expect(visibleManageSubsections(null), isEmpty);
    });
  });

  group('загрузка данных при выборе раздела', () {
    /// Что прежний `_onTabSelected` запрашивал для «Управления»
    /// (`DashboardTab.settings`), в том же порядке.
    List<SectionLoad> oldManageLoads(AuthUser u) => [
      if (u.canManageMenu || u.canSetActive) SectionLoad.menuCategories,
      if (u.canManageMenu) SectionLoad.menuExtras,
      if (u.canManageMenu || u.canSetActive) SectionLoad.menuCombos,
      if (u.canManageTables) SectionLoad.tables,
    ];

    test('«Меню» грузит то же, что грузило прежнее «Управление»', () {
      for (final perms in _allCombinations()) {
        final u = _user(perms);
        expect(
          sectionLoadsFor(DashboardTab.menu, u),
          oldManageLoads(u),
          reason: 'права: $perms',
        );
      }
    });

    test(
      '«Управление» грузит сотрудников, как прежний раздел «Сотрудники»',
      () {
        for (final perms in _allCombinations()) {
          expect(sectionLoadsFor(DashboardTab.settings, _user(perms)), [
            SectionLoad.staff,
          ]);
        }
      },
    );

    test('«Заказы» и «Сводка» грузят то же, что раньше', () {
      final plain = _user([AppPermissions.ordersView]);
      expect(sectionLoadsFor(DashboardTab.orders, plain), [SectionLoad.tables]);

      final admin = _user([
        AppPermissions.iamManageUsers,
        AppPermissions.deliveryAssign,
      ]);
      expect(sectionLoadsFor(DashboardTab.orders, admin), [
        SectionLoad.tables,
        SectionLoad.staff,
        SectionLoad.couriers,
      ]);

      expect(sectionLoadsFor(DashboardTab.summary, plain), [
        SectionLoad.summaryReport,
      ]);
    });

    test('остальные разделы грузят себя сами', () {
      final u = _user(_relevant);
      for (final tab in const [
        DashboardTab.reports,
        DashboardTab.stock,
        DashboardTab.guests,
        DashboardTab.printers,
        DashboardTab.promotions,
        DashboardTab.debts,
        DashboardTab.review,
        DashboardTab.accounting,
      ]) {
        expect(sectionLoadsFor(tab, u), isEmpty, reason: tab.name);
      }
    });
  });
}

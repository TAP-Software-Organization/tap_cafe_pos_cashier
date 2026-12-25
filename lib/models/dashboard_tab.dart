import 'app_permissions.dart';
import 'auth_user.dart';

/// Разделы шторки кассы.
///
/// Состав пересобран 25 дек 2026 (решение Расула):
///
///  * [menu] — «Меню»: настройки меню (категории с блюдами, добавки, комбо),
///    то есть то, что раньше лежало в «Управлении», и рядом «Витрина» —
///    прежняя вкладка «Меню» с выбором блюд в корзину;
///  * [settings] — «Управление»: «Сотрудники» и «Залы и столы», то есть
///    прежний раздел «Сотрудники»;
///  * отдельного раздела «Сотрудники» больше нет.
///
/// Кто что видит, решают [visibleDashboardTabs], [visibleMenuSubsections] и
/// [visibleManageSubsections] — чистые функции от прав, чтобы матрицу
/// «право → раздел и вкладка» проверял тест, а не глаз.
enum DashboardTab {
  summary,
  reports,
  // «Меню»: настройки меню и витрина.
  menu,
  orders,
  // «Гости»: справочник филиала, он же питает подсказки в заказе.
  guests,
  stock,
  // «Управление»: сотрудники, залы и столы.
  settings,
  // «Настройки системы»: техника и настройки кафе.
  printers,
  promotions,
  debts,
  // «На проверке»: скидки, отмены, закрытые без оплаты — для админа.
  review,
  // «Бухгалтерия»: расходы, прибыль, зарплата — с бокса, без интернета.
  accounting,
}

/// Вкладки раздела «Меню».
enum MenuSubsection {
  /// Категории и блюда в них.
  categories,

  /// Добавки (экстра).
  extras,

  /// Комбо.
  combos,

  /// Прежняя вкладка «Меню»: блюда карточками, корзина, подробности блюда.
  showcase,
}

/// Вкладки раздела «Управление».
enum ManageSubsection { staff, halls }

/// Вкладки «Меню», которые видит этот человек.
///
/// Условия — те же, что были у прежних экранов:
///
///  * категории и комбо — `menu.manage` или `menu.set_active`
///    (`MenuControlTabScreen._visibleSections`);
///  * добавки — только `menu.manage`;
///  * витрина — тот, кто видел прежнюю вкладку «Меню»: `menu.view` или
///    `orders.create` ([AuthUserPermissionChecks.canViewMenu]).
List<MenuSubsection> visibleMenuSubsections(AuthUser? user) {
  final canManage = user?.canManageMenu ?? false;
  final canSetActive = user?.canSetActive ?? false;
  return [
    if (canManage || canSetActive) MenuSubsection.categories,
    if (canManage) MenuSubsection.extras,
    if (canManage || canSetActive) MenuSubsection.combos,
    if (user?.canViewMenu ?? false) MenuSubsection.showcase,
  ];
}

/// Вкладки «Управления», которые видит этот человек.
///
/// Прежний раздел «Сотрудники» открывался правом `iam.manage_users` и
/// показывал обе вкладки сразу — и людей, и залы со столами. Так и осталось:
/// ни одна вкладка не стала видна кому-то новому и ни у кого не пропала.
List<ManageSubsection> visibleManageSubsections(AuthUser? user) {
  final canManageStaff = user?.canManageStaff ?? false;
  return [
    if (canManageStaff) ManageSubsection.staff,
    if (canManageStaff) ManageSubsection.halls,
  ];
}

/// Разделы шторки, которые видит этот человек, в порядке показа.
List<DashboardTab> visibleDashboardTabs(AuthUser? user) {
  return [
    // The owner's screen, and only theirs: a cashier runs the floor.
    if (user?.canViewReports ?? false) DashboardTab.summary,
    // Every report of the cloud cabinet, from the box — there with the
    // internet down. Stock reports need a stock right, the rest reports.view.
    if (user?.canOpenReports ?? false) DashboardTab.reports,
    // «Меню» есть у того, кому в нём есть что открыть: настройки меню или
    // витрина.
    if (visibleMenuSubsections(user).isNotEmpty) DashboardTab.menu,
    if (user?.canViewOrders ?? false) DashboardTab.orders,
    // Справочник гостей читает тот же, кто видит заказы: он нужен тому,
    // кто принимает заказ, а не только админу.
    if (user?.canViewOrders ?? false) DashboardTab.guests,
    // Whoever may look at the shelf at all. What they can do once they are
    // there — move goods, name new ingredients — the screen itself decides
    // (card #134).
    if (user?.canViewStock ?? false) DashboardTab.stock,
    // «Управление» — прежний раздел «Сотрудники» целиком.
    if (visibleManageSubsections(user).isNotEmpty) DashboardTab.settings,
    // Kitchen stations come from /kitchen/stations, which needs menu.view —
    // without it the printers section could only ever show a permission
    // error. The cafe's own settings came over from Manage and answer to
    // settings.manage, so either right opens the tab now.
    if ((user?.canViewMenu ?? false) || (user?.canManageSettings ?? false))
      DashboardTab.printers,
    if (user?.hasPermission('promotions.manage') ?? false)
      DashboardTab.promotions,
    // «Долги»: who owes for bills closed «В долг», and taking it back.
    if (user?.canSeeDebts ?? false) DashboardTab.debts,
    // «На проверке»: что админу посмотреть после — тем, кто видит отчёты.
    if (user?.canViewReports ?? false) DashboardTab.review,
    // «Бухгалтерия»: accounting.view или .manage — кассиру её нет.
    if (user?.canSeeAccounting ?? false) DashboardTab.accounting,
  ];
}

/// Что касса запрашивает у бокса, когда раздел выбирают в шторке.
enum SectionLoad {
  summaryReport,
  menuCategories,
  menuExtras,
  menuCombos,
  tables,
  staff,
  couriers,
}

/// Запросы при выборе раздела, в порядке отправки.
///
/// Переехавшие подразделы грузятся так же, как грузились на прежнем месте:
///
///  * «Меню» — то, что запрашивало прежнее «Управление»: категории и комбо
///    при `menu.manage` или `menu.set_active`, добавки при `menu.manage`,
///    залы со столами при `tables.manage`;
///  * «Управление» — то, что запрашивал прежний раздел «Сотрудники»;
///  * прежняя вкладка «Меню» (витрина) не запрашивала ничего.
List<SectionLoad> sectionLoadsFor(DashboardTab tab, AuthUser? user) {
  final canManageMenu = user?.canManageMenu ?? false;
  final canSetActive = user?.canSetActive ?? false;
  switch (tab) {
    case DashboardTab.summary:
      return const [SectionLoad.summaryReport];
    case DashboardTab.menu:
      return [
        if (canManageMenu || canSetActive) SectionLoad.menuCategories,
        if (canManageMenu) SectionLoad.menuExtras,
        if (canManageMenu || canSetActive) SectionLoad.menuCombos,
        if (user?.canManageTables ?? false) SectionLoad.tables,
      ];
    case DashboardTab.settings:
      return const [SectionLoad.staff];
    case DashboardTab.orders:
      return [
        // The floor grid is the first level of this tab, and the table cards
        // name their waiters — both need loading before the tab is drawn.
        SectionLoad.tables,
        if (user?.canManageStaff ?? false) SectionLoad.staff,
        // The delivery cards say who is carrying the order, and offer to
        // hand it over — both read the couriers bloc.
        if (user?.canAssignDeliveries ?? false) SectionLoad.couriers,
      ];
    case DashboardTab.reports:
    // Each report loads itself for the period on screen.
    case DashboardTab.stock:
    // The screen loads its own list: what the kitchen can make changes with
    // the recipes, not with anything this dashboard already holds.
    case DashboardTab.guests:
    case DashboardTab.printers:
    case DashboardTab.promotions:
    case DashboardTab.debts:
    case DashboardTab.review:
    case DashboardTab.accounting:
      return const [];
  }
}

import 'auth_user.dart';

/// Canonical IAM permission names from the backend seed.
class AppPermissions {
  AppPermissions._();

  static const ordersCreate = 'orders.create';
  static const ordersView = 'orders.view';
  static const reportsView = 'reports.view';
  static const ordersCancel = 'orders.cancel';

  /// «По закупочной»: put the at-cost service on an order or take it off.
  static const ordersCostPrice = 'orders.cost_price';

  /// «В долг»: close a bill as owed by a customer or one of the staff.
  static const ordersDebt = 'orders.debt';
  // Время стола (13 дек 2026, бильярд): сеанс и его правка.
  static const ordersTableTime = 'orders.table_time';
  static const ordersTableTimeFix = 'orders.table_time_fix';

  static const paymentsCapture = 'payments.capture';
  static const paymentsRefund = 'payments.refund';
  static const paymentsVoid = 'payments.void';

  static const menuView = 'menu.view';
  static const menuManage = 'menu.manage';
  static const menuSetActive = 'menu.set_active';

  static const tablesView = 'tables.view';
  static const tablesManage = 'tables.manage';
  static const settingsManage = 'settings.manage';

  /// «Бухгалтерия»: take cash out of the drawer — an expense, an advance —
  /// not for an order. Owner, accountant, branch admin and assistant; not a
  /// cashier (Rasul, 8 Dec 2026).
  static const accountingTillCash = 'accounting.till_cash';

  /// «Бухгалтерия» on the till (box 1.1.26): reading it, and keeping the
  /// branch's expenses, recurring expenses and payouts.
  static const accountingView = 'accounting.view';
  static const accountingManage = 'accounting.manage';

  static const shiftsOpen = 'shifts.open';
  static const shiftsClose = 'shifts.close';

  static const iamManageUsers = 'iam.manage_users';

  /// The store room, split three ways (card #134): looking at it, moving
  /// goods through it, and naming what it holds.
  static const stockView = 'stock.view';
  static const stockMove = 'stock.move';
  static const stockManage = 'stock.manage';

  static const deliveryAssign = 'delivery.assign';
  static const deliveryUpdateStatus = 'delivery.update_status';
}

extension AuthUserPermissionChecks on AuthUser {
  bool get canViewMenu =>
      hasPermission(AppPermissions.menuView) ||
      hasPermission(AppPermissions.ordersCreate);

  bool get canCreateOrders => hasPermission(AppPermissions.ordersCreate);

  bool get canViewOrders => hasPermission(AppPermissions.ordersView);

  /// Открывает и закрывает сеанс стола: за стойкой бильярдной стоит он.
  bool get canSellTableTime => hasPermission(AppPermissions.ordersTableTime);

  /// Ставит время на паузу и правит его: по деньгам это ручная скидка,
  /// поэтому право отдельное и кассиру его не дают.
  bool get canFixTableTime => hasPermission(AppPermissions.ordersTableTimeFix);

  /// Whether this person is shown the takings. A cashier runs the floor; the
  /// summary is the owner's screen.
  bool get canViewReports => hasPermission(AppPermissions.reportsView);

  bool get canCancelOrders => hasPermission(AppPermissions.ordersCancel);

  /// Sees and ticks the «По закупочной» service — the box answers 403 to
  /// anyone else, so the till does not offer it.
  bool get canCostPrice => hasPermission(AppPermissions.ordersCostPrice);

  /// May close a bill «В долг».
  bool get canPutOnTab => hasPermission(AppPermissions.ordersDebt);

  /// Sees the «Долги» list and takes money towards a debt.
  bool get canSeeDebts => canPutOnTab || canCapturePayments;

  /// Sees «Расход из кассы» and «Аванс сотруднику». The box answers 403 to
  /// anyone else, so the till does not offer them.
  bool get canTillCash => hasPermission(AppPermissions.accountingTillCash);

  /// Opens «Бухгалтерия»: expenses, profit, payroll of this branch.
  bool get canSeeAccounting =>
      hasPermission(AppPermissions.accountingView) ||
      hasPermission(AppPermissions.accountingManage);

  /// Adds and changes the branch's expenses, recurring expenses and payouts.
  bool get canManageAccounting =>
      hasPermission(AppPermissions.accountingManage);

  bool get canCapturePayments => hasPermission(AppPermissions.paymentsCapture);

  /// May take money back — void a payment or refund it.
  bool get canReturnPayments =>
      hasPermission(AppPermissions.paymentsVoid) ||
      hasPermission(AppPermissions.paymentsRefund);

  /// May give a courier their money back when a failed delivery's food comes
  /// back, or hand it to another courier after a failure. Whoever takes the
  /// courier's money at the till may give it back (Rasul, 17 Oct 2026) — the
  /// box allows `courier-returned` to payments.capture as well as to
  /// payments.void / payments.refund.
  bool get canReturnCourierMoney => canCapturePayments || canReturnPayments;

  bool get canManageMenu => hasPermission(AppPermissions.menuManage);

  bool get canSetActive => hasPermission(AppPermissions.menuSetActive);

  bool get canManageTables => hasPermission(AppPermissions.tablesManage);

  bool get canManageSettings => hasPermission(AppPermissions.settingsManage);

  bool get canOpenSettings =>
      canManageMenu || canManageTables || canSetActive || canManageSettings;

  bool get canManageStaff => hasPermission(AppPermissions.iamManageUsers);

  /// Hands an order to a courier — and, with [canManageStaff], takes
  /// couriers on and lets them go.
  bool get canAssignDeliveries => hasPermission(AppPermissions.deliveryAssign);

  bool get canUpdateDeliveryStatus =>
      hasPermission(AppPermissions.deliveryUpdateStatus);

  /// Sees the shelf: balances, batches, the catalogue, a stocktake sheet.
  ///
  /// Only stock rights open it: `menu.manage` stopped counting (Rasul,
  /// 11 Dec 2026 — a branch admin edits the menu but does not see the store
  /// room). The box answers the same way from 1.1.33.
  bool get canViewStock =>
      hasPermission(AppPermissions.stockView) ||
      hasPermission(AppPermissions.stockMove) ||
      hasPermission(AppPermissions.stockManage);

  /// Takes a delivery in, writes a crate off, carries a sack to the bar,
  /// records a batch, counts the shelf.
  bool get canMoveStock => hasPermission(AppPermissions.stockMove);

  /// Names what the cafe holds: ingredients, batches and their tech cards.
  bool get canManageStock => hasPermission(AppPermissions.stockManage);

  /// Sees the stock reports — balances, movements, write-offs, the turnover
  /// sheet. The box's `/reports/stock/*` take stock.view or stock.manage;
  /// moving goods alone (stock.move) is not enough there.
  bool get canViewStockReports =>
      hasPermission(AppPermissions.stockView) ||
      hasPermission(AppPermissions.stockManage);

  /// The «Отчёты» tab: the cabinet's reports, read from the box.
  bool get canOpenReports => canViewReports || canViewStockReports;

  bool get canOpenShift => hasPermission(AppPermissions.shiftsOpen);

  bool get canCloseShift => hasPermission(AppPermissions.shiftsClose);
}

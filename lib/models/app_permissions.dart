import 'auth_user.dart';

/// Canonical IAM permission names from the backend seed.
class AppPermissions {
  AppPermissions._();

  static const ordersCreate = 'orders.create';
  static const ordersView = 'orders.view';
  static const reportsView = 'reports.view';
  static const ordersCancel = 'orders.cancel';

  static const paymentsCapture = 'payments.capture';
  static const paymentsRefund = 'payments.refund';
  static const paymentsVoid = 'payments.void';

  static const menuView = 'menu.view';
  static const menuManage = 'menu.manage';
  static const menuSetActive = 'menu.set_active';

  static const tablesView = 'tables.view';
  static const tablesManage = 'tables.manage';
  static const settingsManage = 'settings.manage';

  static const shiftsOpen = 'shifts.open';
  static const shiftsClose = 'shifts.close';

  static const iamManageUsers = 'iam.manage_users';

  static const deliveryAssign = 'delivery.assign';
  static const deliveryUpdateStatus = 'delivery.update_status';
}

extension AuthUserPermissionChecks on AuthUser {
  bool get canViewMenu =>
      hasPermission(AppPermissions.menuView) ||
      hasPermission(AppPermissions.ordersCreate);

  bool get canCreateOrders => hasPermission(AppPermissions.ordersCreate);

  bool get canViewOrders => hasPermission(AppPermissions.ordersView);

  /// Whether this person is shown the takings. A cashier runs the floor; the
  /// summary is the owner's screen.
  bool get canViewReports => hasPermission(AppPermissions.reportsView);

  bool get canCancelOrders => hasPermission(AppPermissions.ordersCancel);

  bool get canCapturePayments => hasPermission(AppPermissions.paymentsCapture);

  bool get canManageMenu => hasPermission(AppPermissions.menuManage);

  bool get canSetActive => hasPermission(AppPermissions.menuSetActive);

  bool get canManageTables => hasPermission(AppPermissions.tablesManage);

  bool get canManageSettings => hasPermission(AppPermissions.settingsManage);

  bool get canOpenSettings =>
      canManageMenu || canManageTables || canSetActive || canManageSettings;

  bool get canManageStaff => hasPermission(AppPermissions.iamManageUsers);

  /// Hands an order to a courier — and, with [canManageStaff], takes
  /// couriers on and lets them go.
  bool get canAssignDeliveries =>
      hasPermission(AppPermissions.deliveryAssign);

  bool get canUpdateDeliveryStatus =>
      hasPermission(AppPermissions.deliveryUpdateStatus);

  bool get canOpenShift => hasPermission(AppPermissions.shiftsOpen);

  bool get canCloseShift => hasPermission(AppPermissions.shiftsClose);
}

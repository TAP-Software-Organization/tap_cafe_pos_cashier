enum StaffRole {
  branchAdmin,
  cashier,
  waiter,
  kitchen,
  unknown;

  static StaffRole fromRoleName(String? roleName) {
    switch (roleName?.toUpperCase()) {
      case 'BRANCH_ADMIN':
        return StaffRole.branchAdmin;
      case 'CASHIER':
        return StaffRole.cashier;
      case 'WAITER':
        return StaffRole.waiter;
      case 'KITCHEN':
        return StaffRole.kitchen;
      default:
        return StaffRole.unknown;
    }
  }
}

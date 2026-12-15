import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/app_permissions.dart';
import 'package:tap_console/models/auth_user.dart';
import 'package:tap_console/services/debts_api_service.dart';
import 'package:tap_console/services/settings_api_service.dart';

AuthUser _user(List<String> permissions) => AuthUser(
  id: 'u1',
  phone: '+99312000001',
  username: 'cashier',
  roleId: 'r1',
  roleName: 'CASHIER',
  branchId: 'b1',
  mustChangePin: false,
  permissions: permissions,
);

void main() {
  test('a debt reads the box answer, money as text', () {
    final debt = Debt.fromJson({
      'id': 'd1',
      'orderId': 'o1',
      'orderNumber': 12,
      'debtorKind': 'STAFF',
      'debtorName': 'Waiter',
      'debtorPhone': '+99361000000',
      'amount': '20.00',
      'repaidAmount': '15.00',
      'remaining': '5.00',
      'note': 'до зарплаты',
      'createdAt': '2026-12-06T10:00:00.000Z',
      'closedAt': null,
      'payments': [
        {
          'type': 'CASH',
          'amount': '15.00',
          'createdAt': '2026-12-06T12:00:00.000Z',
        },
      ],
    });
    expect(debt.isStaff, isTrue);
    expect(debt.isOpen, isTrue);
    expect(debt.remaining, 5);
    expect(debt.payments.single.amount, 15);
  });

  test('«По закупочной» and «В долг» follow their own permissions', () {
    final cashier = _user([
      AppPermissions.paymentsCapture,
      AppPermissions.ordersDebt,
    ]);
    expect(cashier.canCostPrice, isFalse);
    expect(cashier.canPutOnTab, isTrue);
    expect(cashier.canSeeDebts, isTrue);

    final admin = _user([AppPermissions.ordersCostPrice]);
    expect(admin.canCostPrice, isTrue);
    expect(admin.canPutOnTab, isFalse);
  });

  test('a service row knows it is at cost; an old box says nothing', () {
    expect(
      ServiceChargeRow.fromJson({
        'id': 's1',
        'name': 'x',
        'amount': '0.00',
        'atCost': true,
      }).atCost,
      isTrue,
    );
    expect(
      ServiceChargeRow.fromJson({
        'id': 's1',
        'name': 'x',
        'amount': '0.00',
      }).atCost,
      isFalse,
    );
  });
}

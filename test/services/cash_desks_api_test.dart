import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/services/cash_movements_api_service.dart';

/// Кассы филиала и переводы (бокс 1.1.35, 11 Dec 2026).
void main() {
  test('касса указана — ключ cashDeskId есть; ящик смены — ключа нет', () {
    final drawer = CashMovementsApiService.buildCreateBody(
      id: 'x',
      type: CashMovementType.expense,
      amount: 10,
      comment: 'хлеб',
    );
    expect(drawer.containsKey('cashDeskId'), isFalse);
    final desk = CashMovementsApiService.buildCreateBody(
      id: 'x',
      type: CashMovementType.expense,
      amount: 10,
      comment: 'хлеб',
      cashDeskId: 'd1',
    );
    expect(desk['cashDeskId'], 'd1');
    expect(
      CashMovementsApiService.buildCreateBody(
        id: 'x',
        type: CashMovementType.cashIn,
        amount: 1,
        comment: 'x',
        cashDeskId: '',
      ).containsKey('cashDeskId'),
      isFalse,
    );
  });

  test('ответ бокса: ящик смены и кассы с балансом и «в пути»', () {
    final d = CashDesks.fromJson({
      'drawer': {
        'id': null,
        'balance': '120.50',
        'pendingIn': '0.00',
        'pendingInCount': 0,
      },
      'desks': [
        {
          'id': 'd1',
          'name': 'Сейф',
          'kind': 'CASH',
          'holderName': 'Мерет',
          'mine': true,
          'balance': '300.00',
          'pendingIn': '50.00',
          'pendingInCount': 1,
        },
        {'id': 'd2', 'name': 'Банк', 'kind': 'BANK', 'balance': '-5.00'},
      ],
    });
    expect(d.drawerBalance, 120.5);
    expect(d.desks.first.mine, isTrue);
    expect(d.desks.first.pendingIn, 50);
    expect(d.desks.last.isBank, isTrue);
    expect(d.desks.last.balance, -5);
    // Смена закрыта — у ящика нет цифры.
    expect(
      CashDesks.fromJson({
        'drawer': {'balance': null},
        'desks': [],
      }).drawerBalance,
      isNull,
    );
  });

  test('перевод: кнопки берутся из ответа бокса', () {
    final t = CashTransfer.fromJson({
      'id': 't1',
      'amount': '300.00',
      'status': 'PENDING',
      'toDeskId': 'd1',
      'toName': 'Сейф',
      'canDecide': true,
      'canCancel': false,
    });
    expect(t.pending, isTrue);
    expect(t.fromName, isNull); // ящик смены
    expect(t.canDecide, isTrue);
    expect(t.canCancel, isFalse);
  });
}

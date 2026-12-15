import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/pos_order.dart';

/// Правки Lounge Bar (6 дек 2026): кто добавил подзаказ, кто закрыл заказ,
/// и убранное официантом блюдо сразу не в счёте.
void main() {
  Map<String, dynamic> line(
    String id,
    int round, {
    Map<String, dynamic> extra = const {},
  }) => {
    'id': id,
    'itemType': 'DISH',
    'nameSnapshot': 'Palaw',
    'quantity': 1,
    'unitPrice': '10',
    'totalPrice': '10',
    'roundNumber': round,
    ...extra,
  };

  PosOrder order(
    List<Map<String, dynamic>> items, {
    Map<String, dynamic> extra = const {},
  }) => PosOrder.fromJson({
    'id': 'o1',
    'orderNumber': 1,
    'orderType': 'DINE_IN',
    'orderStatus': 'CLOSED',
    'total': '20',
    'items': items,
    ...extra,
  });

  test('reads who added each round and who closed the order', () {
    final o = order(
      [
        line('a', 1, extra: {'addedByName': 'Hatira'}),
        line('b', 2, extra: {'addedByName': 'Miyassar'}),
      ],
      extra: {'closedByName': 'Miyassar', 'closedAt': '2026-12-06T14:12:00Z'},
    );

    expect(PosOrder.roundAuthor(o.rounds[0].items), 'Hatira');
    expect(PosOrder.roundAuthor(o.rounds[1].items), 'Miyassar');
    expect(o.closedByName, 'Miyassar');
  });

  test('an older box without the names shows none', () {
    final o = order([line('a', 1)], extra: {'closedByName': null});
    expect(PosOrder.roundAuthor(o.rounds[0].items), isNull);
    expect(o.closedByName, isNull);
  });

  test(
    'a line the waiter removed is off the bill, with an explicit charge option',
    () {
      final removed = PosOrderItem.fromJson(
        line(
          'a',
          1,
          extra: {
            'status': 'CANCELLED',
            'billed': false,
            'cancelRequestedAt': '2026-12-06T14:00:00Z',
          },
        ),
      );
      expect(removed.removedByWaiter, isTrue);
      expect(removed.unbilledQuantity, 0);

      final charged = PosOrderItem.fromJson(
        line(
          'b',
          1,
          extra: {
            'status': 'CANCELLED',
            'billed': true,
            'cancelRequestedAt': '2026-12-06T14:00:00Z',
          },
        ),
      );
      expect(charged.removedByWaiter, isFalse);
      expect(charged.chargedAfterWaiterRemoval, isTrue);

      final byCashier = PosOrderItem.fromJson(
        line('c', 1, extra: {'status': 'CANCELLED', 'billed': false}),
      );
      expect(byCashier.removedByWaiter, isFalse);
    },
  );
}

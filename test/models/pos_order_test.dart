import 'package:baytown_admin/models/pos_order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PosOrder.fromJson', () {
    test('reads the table name the API sends alongside tableId', () {
      // Trimmed from a live GET /orders response.
      final order = PosOrder.fromJson(const {
        'id': '813fb842-558c-4ec5-be06-1ae21b7156aa',
        'orderNumber': 1,
        'orderType': 'DINE_IN',
        'orderStatus': 'OPEN',
        'tableId': '10000000-0000-4000-8000-000000000012',
        'table': {
          'id': '10000000-0000-4000-8000-000000000012',
          'name': 'Table 2',
        },
        'total': '26.4',
        'items': <Map<String, dynamic>>[],
      });

      expect(order.tableName, 'Table 2');
      expect(order.tableId, '10000000-0000-4000-8000-000000000012');
    });

    test('a takeaway order has no table', () {
      final order = PosOrder.fromJson(const {
        'id': 'o2',
        'orderNumber': 2,
        'orderType': 'TAKEAWAY',
        'orderStatus': 'OPEN',
        'tableId': null,
        'table': null,
        'total': '10',
        'items': <Map<String, dynamic>>[],
      });

      expect(order.tableName, isNull);
    });

    test('an older backend that omits the table still parses', () {
      // The admin ships separately from the backend, so a payload without the
      // new field must not throw — the card simply omits the label.
      final order = PosOrder.fromJson(const {
        'id': 'o3',
        'orderNumber': 3,
        'orderType': 'DINE_IN',
        'orderStatus': 'OPEN',
        'tableId': 'table-1',
        'total': '10',
        'items': <Map<String, dynamic>>[],
      });

      expect(order.tableName, isNull);
      expect(order.tableId, 'table-1');
    });

    test('items still parse with the table field present', () {
      final order = PosOrder.fromJson(const {
        'id': 'o4',
        'orderNumber': 4,
        'orderType': 'DINE_IN',
        'orderStatus': 'OPEN',
        'tableId': 'table-2',
        'table': {'id': 'table-2', 'name': 'Table 2'},
        'total': '33',
        'items': [
          {
            'id': 'i1',
            'itemType': 'DISH',
            'nameSnapshot': 'Latte',
            'quantity': 1,
            'unitPrice': '33',
            'totalPrice': '33',
            'extras': [
              {'id': 'e1', 'nameSnapshot': 'Extra Shot', 'price': '5'},
            ],
          },
        ],
      });

      expect(order.tableName, 'Table 2');
      expect(order.items.single.nameSnapshot, 'Latte');
    });
  });

  group('timestamps', () {
    test('updatedAt is parsed as the UTC instant the server sent', () {
      // The card used to print `toLocal().add(Duration(hours: 5))`, which put
      // every order five hours into the future on an Ashgabat machine —
      // toLocal() had already applied the offset.
      final order = PosOrder.fromJson(const {
        'id': 'o3',
        'orderNumber': 3,
        'orderType': 'DINE_IN',
        'orderStatus': 'OPEN',
        'total': '10',
        'updatedAt': '2026-08-26T09:15:00.000Z',
        'items': <Map<String, dynamic>>[],
      });

      expect(order.updatedAt!.isUtc, isTrue);
      expect(order.updatedAt!.toUtc().hour, 9);

      // toLocal() keeps the instant and only re-expresses the fields, so the
      // displayed hour is the UTC hour plus the machine's offset — no manual
      // addition belongs on top of it.
      final local = order.updatedAt!.toLocal();
      expect(local.isAtSameMomentAs(order.updatedAt!), isTrue);
      expect(local.hour, (9 + local.timeZoneOffset.inHours) % 24);
    });
  });

  group('items a guest added after acceptance', () {
    Map<String, dynamic> item(String id, {String? lockedAt}) => {
      'id': id,
      'itemType': 'DISH',
      'nameSnapshot': 'Latte',
      'quantity': 2,
      'unitPrice': '22.40',
      'totalPrice': '44.80',
      'lockedAt': lockedAt,
    };

    PosOrder order(String status, List<Map<String, dynamic>> items) =>
        PosOrder.fromJson({
          'id': 'o1',
          'orderNumber': 1,
          'orderType': 'DINE_IN',
          'orderStatus': status,
          'total': '44.80',
          'items': items,
        });

    test('an unlocked line on a sent order is waiting to be accepted', () {
      final o = order('SENT_TO_KITCHEN', [
        item('a', lockedAt: '2026-08-26T09:00:00.000Z'),
        item('b'),
      ]);

      expect(o.hasItemsAwaitingAcceptance, isTrue);
      expect(o.itemsAwaitingAcceptance.map((i) => i.id), ['b']);
    });

    test('a fully accepted order is not waiting on anything', () {
      final o = order('SENT_TO_KITCHEN', [
        item('a', lockedAt: '2026-08-26T09:00:00.000Z'),
      ]);

      expect(o.hasItemsAwaitingAcceptance, isFalse);
    });

    test('a PENDING order is covered by accepting the order itself', () {
      final o = order('PENDING', [item('a'), item('b')]);

      expect(o.hasItemsAwaitingAcceptance, isFalse);
    });

    test('an older payload without lockedAt does not read as waiting', () {
      // Guards against a backend that predates the field making every line
      // look unaccepted and blocking the bill.
      final o = PosOrder.fromJson(const {
        'id': 'o2',
        'orderNumber': 2,
        'orderType': 'DINE_IN',
        'orderStatus': 'SENT_TO_KITCHEN',
        'total': '10',
        'items': [
          {
            'id': 'x',
            'itemType': 'DISH',
            'nameSnapshot': 'Tea',
            'quantity': 1,
            'unitPrice': '10',
            'totalPrice': '10',
          },
        ],
      });

      expect(o.itemsAwaitingAcceptance, hasLength(1));
    });
  });

  group('delivery', () {
    PosOrder order(Map<String, dynamic> extra) => PosOrder.fromJson({
      'id': 'd1',
      'orderNumber': 5,
      'orderType': 'DELIVERY',
      'orderStatus': 'OPEN',
      'total': '36.40',
      'items': <Map<String, dynamic>>[],
      ...extra,
    });

    test('reads the address and the fee', () {
      final o = order({
        'deliveryAddress': 'Ashgabat, Garaşsyzlyk 15',
        'deliveryFee': '10.00',
      });

      expect(o.deliveryAddress, 'Ashgabat, Garaşsyzlyk 15');
      expect(o.deliveryFee, 10);
    });

    test('a fee alone is enough to show the money breakdown', () {
      // Without this the delivery line would be computed into the total but
      // never shown, and the figures would not add up on screen.
      final o = order({'deliveryFee': '10.00'});
      expect(o.hasMoneyBreakdown, isTrue);
    });

    test('a dine-in order has no address and no fee', () {
      final o = PosOrder.fromJson(const {
        'id': 'd2',
        'orderNumber': 6,
        'orderType': 'DINE_IN',
        'orderStatus': 'OPEN',
        'total': '10',
        'items': <Map<String, dynamic>>[],
      });

      expect(o.deliveryAddress, isNull);
      expect(o.deliveryFee, 0);
      expect(o.hasMoneyBreakdown, isFalse);
    });
  });

  group('a refused line', () {
    PosOrder order(List<Map<String, dynamic>> items) => PosOrder.fromJson({
      'id': 'c1',
      'orderNumber': 9,
      'orderType': 'DINE_IN',
      'orderStatus': 'SENT_TO_KITCHEN',
      'total': '10',
      'items': items,
    });

    Map<String, dynamic> line(String id, Map<String, dynamic> extra) => {
      'id': id,
      'itemType': 'DISH',
      'nameSnapshot': 'Latte',
      'quantity': 1,
      'unitPrice': '22.40',
      'totalPrice': '22.40',
      ...extra,
    };

    test('a pending refusal is surfaced for the cashier', () {
      final o = order([
        line('a', {'status': 'SENT'}),
        line('b', {
          'status': 'CANCEL_REQUESTED',
          'cancelReason': 'TOO_SLOW',
          'cancelNote': '40 minutes',
        }),
      ]);

      expect(o.hasItemsAwaitingCancelDecision, isTrue);
      expect(o.itemsAwaitingCancelDecision.map((i) => i.id), ['b']);
      expect(o.itemsAwaitingCancelDecision.single.cancelReason, 'TOO_SLOW');
      expect(o.itemsAwaitingCancelDecision.single.cancelNote, '40 minutes');
    });

    test('a settled refusal is no longer waiting on anyone', () {
      final o = order([
        line('a', {'status': 'CANCELLED', 'billed': false}),
      ]);

      expect(o.hasItemsAwaitingCancelDecision, isFalse);
      expect(o.items.single.isCancelled, isTrue);
      expect(o.items.single.billed, isFalse);
    });

    test('a refusal the cashier charged for stays billed', () {
      final o = order([
        line('a', {'status': 'CANCELLED', 'billed': true}),
      ]);

      expect(o.items.single.isCancelled, isTrue);
      expect(o.items.single.billed, isTrue);
    });

    test('an older payload reads as live and billed', () {
      // A backend without these fields must not make every line look
      // cancelled and unbilled.
      final o = order([line('a', {})]);
      expect(o.items.single.isCancelled, isFalse);
      expect(o.items.single.billed, isTrue);
      expect(o.hasItemsAwaitingCancelDecision, isFalse);
    });
  });

  group('line identity', () {
    test('a line carries the catalog id it came from', () {
      // Without it the cashier's editor cannot look up what extras the dish
      // offers, so changing a sent line would have nothing to offer.
      final o = PosOrder.fromJson(const {
        'id': 'e1',
        'orderNumber': 11,
        'orderType': 'DINE_IN',
        'orderStatus': 'SENT_TO_KITCHEN',
        'total': '10',
        'items': [
          {
            'id': 'x',
            'itemType': 'DISH',
            'dishId': '30000000-0000-4000-8000-000000000001',
            'nameSnapshot': 'Latte',
            'quantity': 2,
            'unitPrice': '10',
            'totalPrice': '20',
          },
        ],
      });

      expect(o.items.single.dishId, '30000000-0000-4000-8000-000000000001');
      expect(o.items.single.comboId, isNull);
    });

    test('a combo line carries a comboId instead', () {
      final o = PosOrder.fromJson(const {
        'id': 'e2',
        'orderNumber': 12,
        'orderType': 'DINE_IN',
        'orderStatus': 'OPEN',
        'total': '10',
        'items': [
          {
            'id': 'y',
            'itemType': 'COMBO',
            'comboId': '40000000-0000-4000-8000-000000000001',
            'nameSnapshot': 'Breakfast',
            'quantity': 1,
            'unitPrice': '10',
            'totalPrice': '10',
          },
        ],
      });

      expect(o.items.single.isCombo, isTrue);
      expect(o.items.single.comboId, isNotNull);
      expect(o.items.single.dishId, isNull);
    });
  });

  group('combo lines', () {
    PosOrder comboOrder(Map<String, dynamic> slot) => PosOrder.fromJson({
      'id': 'k1',
      'orderNumber': 13,
      'orderType': 'DINE_IN',
      'orderStatus': 'SENT_TO_KITCHEN',
      'total': '30',
      'items': [
        {
          'id': 'line',
          'itemType': 'COMBO',
          'comboId': 'combo-1',
          'nameSnapshot': 'Breakfast',
          'quantity': 1,
          'unitPrice': '30',
          'totalPrice': '30',
          'comboSlots': [slot],
        },
      ],
    });

    test('a slot carries the catalog slot it came from', () {
      // Without comboSlotId the editor cannot name the slot when it sends a
      // new selection, so the change would have nowhere to land.
      final o = comboOrder({
        'id': 'snapshot-1',
        'comboSlotId': 'catalog-slot-1',
        'nameSnapshot': 'Drink',
        'options': [
          {
            'id': 'opt-1',
            'dishId': 'dish-1',
            'nameSnapshot': 'Latte',
            'priceDelta': '0',
            'pick': 1,
          },
        ],
      });

      final slot = o.items.single.comboSlots.single;
      expect(slot.comboSlotId, 'catalog-slot-1');
      expect(slot.options.single.dishId, 'dish-1');
    });

    test('pick says how many portions of that dish the slot holds', () {
      final o = comboOrder({
        'id': 'snapshot-2',
        'comboSlotId': 'catalog-slot-2',
        'nameSnapshot': 'Sides',
        'options': [
          {
            'id': 'opt-2',
            'dishId': 'dish-2',
            'nameSnapshot': 'Fries',
            'priceDelta': '0',
            'pick': 2,
          },
        ],
      });

      expect(o.items.single.comboSlots.single.options.single.pick, 2);
    });

    test('an older payload without the ids still parses', () {
      final o = comboOrder({
        'id': 'snapshot-3',
        'nameSnapshot': 'Drink',
        'options': [
          {
            'id': 'opt-3',
            'nameSnapshot': 'Latte',
            'priceDelta': '0',
            'pick': 1,
          },
        ],
      });

      expect(o.items.single.comboSlots.single.comboSlotId, isNull);
      expect(o.items.single.comboSlots.single.options.single.dishId, isNull);
    });
  });

  group('paying in parts', () {
    PosOrder bill({required String total, String? paid}) => PosOrder.fromJson({
      'id': 'p1',
      'orderNumber': 20,
      'orderType': 'DINE_IN',
      'orderStatus': 'SENT_TO_KITCHEN',
      'total': total,
      if (paid != null) 'amountPaid': paid,
      'items': <Map<String, dynamic>>[],
    });

    test('nothing taken yet means the whole bill is due', () {
      final o = bill(total: '100.00');
      expect(o.amountPaid, 0);
      expect(o.amountDue, 100);
      expect(o.isPartlyPaid, isFalse);
    });

    test('half taken leaves half due', () {
      final o = bill(total: '100.00', paid: '50.00');
      expect(o.amountDue, 50);
      expect(o.isPartlyPaid, isTrue);
    });

    test('a settled bill owes nothing and is not "partly" paid', () {
      final o = bill(total: '100.00', paid: '100.00');
      expect(o.amountDue, 0);
      expect(o.isPartlyPaid, isFalse);
    });

    test('due never goes negative', () {
      // The server refuses an overpayment, but a rounding drift must not turn
      // the due figure into a negative number on screen.
      final o = bill(total: '100.00', paid: '100.01');
      expect(o.amountDue, 0);
    });

    test('an older payload without amountPaid reads as unpaid', () {
      final o = bill(total: '100.00');
      expect(o.amountDue, 100);
    });
  });

  group('an order line\'s extras', () {
    PosOrder withExtra(Map<String, dynamic> extra) => PosOrder.fromJson({
      'id': 'x1',
      'orderNumber': 30,
      'orderType': 'DINE_IN',
      'orderStatus': 'OPEN',
      'total': '42.00',
      'items': [
        {
          'id': 'line',
          'itemType': 'DISH',
          'dishId': 'dish-1',
          'nameSnapshot': 'Flat White',
          'quantity': 1,
          'unitPrice': '36.00',
          'totalPrice': '36.00',
          'extras': [extra],
        },
      ],
    });

    test('keeps the catalog id apart from the line\'s own row id', () {
      // Sending the row id back is what made the server answer "one or more
      // extras are not offered on this dish", and what left every checkbox
      // in the picker unticked.
      final o = withExtra(const {
        'id': 'order-item-extra-row-id',
        'extraId': 'catalog-extra-id',
        'nameSnapshot': 'Extra Shot',
        'priceDelta': '6.00',
      });

      final extra = o.items.single.extras.single;
      expect(extra.id, 'order-item-extra-row-id');
      expect(extra.extraId, 'catalog-extra-id');
      expect(extra.extraId, isNot(extra.id));
    });

    test('an extra deleted from the menu keeps its snapshot and no id', () {
      // The server nulls extraId on delete; the line still has to render.
      final o = withExtra(const {
        'id': 'row',
        'extraId': null,
        'nameSnapshot': 'Discontinued syrup',
        'priceDelta': '4.00',
      });

      final extra = o.items.single.extras.single;
      expect(extra.extraId, isNull);
      expect(extra.nameSnapshot, 'Discontinued syrup');
    });

    test('an older payload without extraId still parses', () {
      final o = withExtra(const {
        'id': 'row',
        'nameSnapshot': 'Bacon',
        'priceDelta': '12.00',
      });

      expect(o.items.single.extras.single.extraId, isNull);
      expect(o.items.single.extras.single.priceDelta, 12);
    });
  });
}

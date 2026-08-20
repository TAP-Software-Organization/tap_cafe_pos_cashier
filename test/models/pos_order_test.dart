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
}

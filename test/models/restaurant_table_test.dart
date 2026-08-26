import 'package:baytown_admin/models/restaurant_table.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RestaurantTable.fromJson', () {
    test('reads what the floor grid needs', () {
      // The tables API used to report only how many orders were waiting to be
      // accepted, which said nothing about whether a table had a live bill.
      final table = RestaurantTable.fromJson(const {
        'id': 't1',
        'hallId': 'h1',
        'name': 'Table 1',
        'maxPeople': 4,
        'pendingOrdersCount': 0,
        'openOrdersCount': 1,
        'dueTotal': '44.88',
      });

      expect(table.openOrdersCount, 1);
      expect(table.dueTotal, 44.88);
      expect(table.isBusy, isTrue);
    });

    test('a table with no live order is free', () {
      final table = RestaurantTable.fromJson(const {
        'id': 't2',
        'hallId': 'h1',
        'name': 'Table 2',
        'openOrdersCount': 0,
        'dueTotal': '0.00',
      });

      expect(table.isBusy, isFalse);
      expect(table.dueTotal, 0);
    });

    test('an order waiting to be accepted still makes the table busy', () {
      // pendingOrdersCount counts a subset of openOrdersCount; a guest order
      // nobody has taken yet is still a bill on that table.
      final table = RestaurantTable.fromJson(const {
        'id': 't3',
        'hallId': 'h1',
        'name': 'Table 3',
        'pendingOrdersCount': 1,
        'openOrdersCount': 1,
        'dueTotal': '12.00',
      });

      expect(table.pendingOrdersCount, 1);
      expect(table.isBusy, isTrue);
    });

    test('an older backend without the new fields reads as free', () {
      // Better a quiet floor than every table wrongly marked busy.
      final table = RestaurantTable.fromJson(const {
        'id': 't4',
        'hallId': 'h1',
        'name': 'Table 4',
      });

      expect(table.openOrdersCount, 0);
      expect(table.dueTotal, 0);
      expect(table.isBusy, isFalse);
    });

    test('copyWith keeps the floor figures', () {
      final table = RestaurantTable.fromJson(const {
        'id': 't5',
        'hallId': 'h1',
        'name': 'Table 5',
        'openOrdersCount': 2,
        'dueTotal': '30.00',
      });

      final renamed = table.copyWith(name: 'Table 5A');
      expect(renamed.openOrdersCount, 2);
      expect(renamed.dueTotal, 30);
    });
  });
}

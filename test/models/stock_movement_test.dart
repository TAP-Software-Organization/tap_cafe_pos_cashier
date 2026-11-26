import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/stock_movement.dart';

/// Reading the ledger back.
///
/// The box sends decimals as strings and moments as UTC; both have to come
/// out of here as numbers a screen can do arithmetic on and a time in the
/// cafe's own clock, or a delivery taken at eight in the morning is shown at
/// three.
void main() {
  Map<String, dynamic> row(Map<String, dynamic> over) => {
    'id': 'm-1',
    'occurredAt': '2026-11-10T08:30:00.000Z',
    'qtyDelta': '-4000.000000',
    'valueDelta': '-18.50',
    'reason': 'WASTE',
    'wasteReason': 'SPOILED',
    'note': 'fridge was off',
    'sourceKind': 'WASTE',
    'product': {
      'id': 'p-1',
      'nameEn': 'Mince',
      'nameRu': 'Фарш',
      'baseUnit': 'G',
    },
    'storagePlace': {'id': 'pl-1', 'nameEn': 'Store room', 'nameRu': 'Склад'},
    'createdByUser': {'id': 'u-1', 'username': 'aman', 'phone': '+99361000000'},
    ...over,
  };

  group('one movement', () {
    test('reads the decimals the box sends as strings', () {
      final m = StockMovement.fromJson(row({}));

      expect(m.qtyDelta, -4000);
      expect(m.valueDelta, -18.5);
    });

    test('puts the moment in the cafe’s own clock', () {
      final m = StockMovement.fromJson(row({}));

      expect(m.occurredAt.isUtc, isFalse);
      expect(
        m.occurredAt,
        DateTime.parse('2026-11-10T08:30:00.000Z').toLocal(),
      );
    });

    test('carries why it went, and whose hands it was in', () {
      final m = StockMovement.fromJson(row({}));

      expect(m.reason, 'WASTE');
      expect(m.wasteReason, 'SPOILED');
      expect(m.note, 'fridge was off');
      expect(m.who, 'aman');
      expect(m.productName('ru'), 'Фарш');
      expect(m.placeName('ru'), 'Склад');
    });

    test('falls back to the phone when a till login has no name', () {
      final m = StockMovement.fromJson(
        row({
          'createdByUser': {
            'id': 'u-2',
            'username': null,
            'phone': '+99361000001',
          },
        }),
      );

      expect(m.who, '+99361000001');
    });

    test('survives a row nobody signed', () {
      // A sale deducts itself, and a person who has left takes their name
      // with them. Neither is a reason to lose the movement.
      final m = StockMovement.fromJson(
        row({'createdByUser': null, 'storagePlace': null}),
      );

      expect(m.who, isNull);
      expect(m.placeName('ru'), isNull);
      expect(m.qtyDelta, -4000);
    });
  });

  group('a page of them', () {
    test('keeps the count behind the page', () {
      final page = StockHistory.fromJson({
        'total': 312,
        'rows': [row({})],
        'totals': {
          'in': '50000',
          'out': '12000.5',
          'waste': '4000',
          'wasteValue': '18.50',
        },
      });

      expect(page.total, 312);
      expect(page.rows, hasLength(1));
      expect(page.totals!.inward, 50000);
      expect(page.totals!.outward, 12000.5);
      expect(page.totals!.waste, 4000);
      expect(page.totals!.wasteValue, 18.5);
    });

    test('accepts a list with no totals at all', () {
      // Grams and millilitres do not add up, so the box sends null rather
      // than a number in no unit.
      final page = StockHistory.fromJson({
        'total': 2,
        'rows': [],
        'totals': null,
      });

      expect(page.totals, isNull);
      expect(page.rows, isEmpty);
    });
  });
}

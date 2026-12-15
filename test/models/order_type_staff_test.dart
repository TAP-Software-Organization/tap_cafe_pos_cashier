import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/order_type.dart';

/// «Персонал» (8 дек 2026) и вид заказа, которого касса ещё не знает.
void main() {
  test('STAFF reads as staff and goes back as STAFF', () {
    expect(OrderType.fromString('STAFF'), OrderType.staff);
    expect(OrderType.fromJson('Staff'), OrderType.staff);
    expect(OrderType.staff.apiValue, 'STAFF');
    expect(OrderType.staff.isTableLess, isTrue);
    expect(OrderType.dineIn.isTableLess, isFalse);
  });

  test(
    'a kind from a newer box does not crash the till: it reads as takeaway',
    () {
      expect(OrderType.fromString('SOMETHING_NEW'), OrderType.takeaway);
    },
  );
}

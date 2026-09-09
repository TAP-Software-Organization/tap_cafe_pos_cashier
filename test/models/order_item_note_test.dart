import 'package:baytown_admin/models/pos_order.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the guest asked for about one dish. The kitchen ticket has printed it
/// for months; the console could not read it back off the order until now.
void main() {
  PosOrderItem line({String? note}) => PosOrderItem.fromJson({
    'id': 'i1',
    'itemType': 'DISH',
    'nameSnapshot': 'Beef Steak',
    'quantity': 1,
    'unitPrice': '95',
    'totalPrice': '95',
    'note': note,
  });

  test('reads the note the kitchen was given', () {
    expect(line(note: 'medium rare').note, 'medium rare');
  });

  test('a dish nobody asked anything of has none', () {
    expect(line().note, isNull);
  });
}

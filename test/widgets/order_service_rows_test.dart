import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/widgets/order_service_picker.dart';

// Brew Coffee, 13 Dec 2026: «сервис» stood once per table (Stol 1–10) and
// «кабина» once per cabin, and the picker listed every row — the same name
// over and over.
ServiceChargeRow _row(
  String id,
  String name, {
  String? table,
  double amount = 8,
  String type = 'PERCENT',
}) => ServiceChargeRow(
  id: id,
  name: name,
  chargeType: type,
  amount: amount,
  tableId: table,
  isAuto: table != null,
);

void main() {
  final rows = [
    _row('staff', 'staff', amount: 20),
    _row('cab1', 'кабина', table: 'k1', amount: 25, type: 'FIXED'),
    _row('cab2', 'кабина', table: 'k2', amount: 25, type: 'FIXED'),
    _row('srvA', 'сервис'),
    _row('srvB', 'сервис'),
    _row('srv1', 'сервис', table: 't1'),
    _row('srv2', 'сервис', table: 't2'),
  ];

  test('one shared service over many tables is one line', () {
    final out = serviceRowsForOrder(rows, null, const {});
    expect(out.map((r) => r.id), ['staff', 'cab1', 'srvA']);
  });

  test('the copy for this order\'s table is the one shown', () {
    final out = serviceRowsForOrder(rows, 't2', const {});
    expect(out.map((r) => r.id), ['staff', 'cab1', 'srv2']);
  });

  test('every service can still be added, whatever the table', () {
    final out = serviceRowsForOrder(rows, 'k2', const {});
    expect(out.map((r) => r.id), ['staff', 'cab2', 'srvA']);
  });

  test('what already stands on the order is shown, and only once', () {
    final out = serviceRowsForOrder(rows, 't2', const {'srv1'});
    expect(out.map((r) => r.id), ['staff', 'cab1', 'srv1']);
  });
}

import 'package:baytown_admin/models/printer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Printer.fromJson', () {
    test('reads a kitchen station as the server sends it', () {
      // Trimmed from GET /kitchen/stations. Ids are UUIDs, not ints — the old
      // model declared `int? id` and could never have parsed this.
      final printer = Printer.fromJson(const {
        'id': '20000000-0000-4000-8000-000000000001',
        'name': 'Hot line',
        'printerIp': '192.168.2.50',
        'printerPort': 9100,
        'isActive': true,
      });

      expect(printer.id, '20000000-0000-4000-8000-000000000001');
      expect(printer.name, 'Hot line');
      expect(printer.hasPrinter, isTrue);
      expect(printer.address, '192.168.2.50:9100');
    });

    test('a station with no printer parses and says so', () {
      final printer = Printer.fromJson(const {
        'id': 's2',
        'name': 'Bar',
        'printerIp': null,
        'isActive': true,
      });

      expect(printer.hasPrinter, isFalse);
      expect(printer.address, isEmpty);
      expect(printer.printerPort, Printer.defaultPort);
    });

    test('an inactive station keeps its flag', () {
      final printer = Printer.fromJson(const {
        'id': 's3',
        'name': 'Pastry',
        'printerIp': '10.0.0.9',
        'printerPort': 9100,
        'isActive': false,
      });

      expect(printer.isActive, isFalse);
    });

    test('whitespace does not count as an address', () {
      final printer = Printer.fromJson(const {
        'id': 's4',
        'name': 'Grill',
        'printerIp': '   ',
      });

      expect(printer.hasPrinter, isFalse);
    });
  });

  group('serialisation', () {
    test('creating omits an empty printer rather than sending a blank', () {
      // The create DTO validates printerIp when present, so an empty string
      // would be rejected where omitting the field is fine.
      const printer = Printer(name: 'Bar', printerIp: '');
      expect(printer.toCreateJson(), {'name': 'Bar'});
    });

    test('creating trims the address', () {
      const printer = Printer(name: 'Bar', printerIp: '  10.0.0.5  ');
      expect(printer.toCreateJson()['printerIp'], '10.0.0.5');
    });

    test('updating always sends every field so a value can be cleared', () {
      const printer = Printer(
        id: 's1',
        name: 'Bar',
        printerIp: '',
        isActive: false,
      );

      expect(printer.toUpdateJson(), {
        'name': 'Bar',
        'printerIp': '',
        'printerPort': Printer.defaultPort,
        'isActive': false,
      });
    });
  });

  test('copyWith keeps the id', () {
    const printer = Printer(id: 's1', name: 'Bar', printerIp: '10.0.0.5');
    expect(printer.copyWith(name: 'Bar 2').id, 's1');
    expect(printer.copyWith(name: 'Bar 2').printerIp, '10.0.0.5');
  });
}

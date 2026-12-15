import 'package:tap_console/models/printer.dart';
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
      expect(printer.toCreateJson(), {
        'name': 'Bar',
        'isActive': true,
        'language': 'en',
        'ticketMode': 'PRINTER',
      });
    });

    test('creating carries isActive so the form switch is not ignored', () {
      const printer = Printer(name: 'Bar', printerIp: '', isActive: false);
      expect(printer.toCreateJson()['isActive'], isFalse);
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

      // An empty address goes as null, the one value the server stores for
      // "no printer" — '' would be a third state nothing else understands.
      expect(printer.toUpdateJson(), {
        'name': 'Bar',
        'printerIp': null,
        'printerPort': Printer.defaultPort,
        'isActive': false,
        'language': 'en',
        'ticketMode': 'PRINTER',
      });
    });
  });

  test('copyWith keeps the id', () {
    const printer = Printer(id: 's1', name: 'Bar', printerIp: '10.0.0.5');
    expect(printer.copyWith(name: 'Bar 2').id, 's1');
    expect(printer.copyWith(name: 'Bar 2').printerIp, '10.0.0.5');
  });

  group('dishCount', () {
    test('is read off the station listing', () {
      final printer = Printer.fromJson(const {
        'id': 's1',
        'name': 'Grill',
        'dishCount': 7,
      });
      expect(printer.dishCount, 7);
    });

    test('defaults to zero when the server does not send it', () {
      final printer = Printer.fromJson(const {'id': 's1', 'name': 'Grill'});
      expect(printer.dishCount, 0);
    });

    test('survives copyWith, which never edits it', () {
      final printer = Printer.fromJson(const {
        'id': 's1',
        'name': 'Grill',
        'dishCount': 3,
      });
      expect(printer.copyWith(name: 'Grill 2').dishCount, 3);
    });
  });

  group('PrinterAddress', () {
    test('accepts a LAN address', () {
      expect(PrinterAddress.isValidIp('192.168.2.111'), isTrue);
      expect(PrinterAddress.isValidIp('  10.0.0.5  '), isTrue);
    });

    test('rejects what the server would reject', () {
      expect(PrinterAddress.isValidIp('999.999.1.1'), isFalse);
      expect(PrinterAddress.isValidIp('192.168.2'), isFalse);
      expect(PrinterAddress.isValidIp('не-ip'), isFalse);
      expect(PrinterAddress.isValidIp(''), isFalse);
    });

    test('holds the port to the TCP range', () {
      expect(PrinterAddress.isValidPort('9100'), isTrue);
      expect(PrinterAddress.isValidPort('1'), isTrue);
      expect(PrinterAddress.isValidPort('65535'), isTrue);
      expect(PrinterAddress.isValidPort('0'), isFalse);
      expect(PrinterAddress.isValidPort('65536'), isFalse);
      expect(PrinterAddress.isValidPort('порт'), isFalse);
      expect(PrinterAddress.isValidPort(''), isFalse);
    });
  });

  group('language', () {
    test('is read off the station listing', () {
      final printer = Printer.fromJson(const {
        'id': 's1',
        'name': 'Bar',
        'language': 'ru',
      });
      expect(printer.language, 'ru');
    });

    test('defaults to English where the server does not say', () {
      final printer = Printer.fromJson(const {'id': 's1', 'name': 'Bar'});
      expect(printer.language, 'en');
    });

    test('travels on both create and update', () {
      const printer = Printer(name: 'Bar', printerIp: '', language: 'tm');
      expect(printer.toCreateJson()['language'], 'tm');
      expect(printer.toUpdateJson()['language'], 'tm');
    });

    test('survives copyWith, and can be changed by it', () {
      const printer = Printer(name: 'Bar', printerIp: '', language: 'ru');
      expect(printer.copyWith(name: 'Bar 2').language, 'ru');
      expect(printer.copyWith(language: 'en').language, 'en');
    });
  });

  /// Where a station's tickets go. A kitchen worked off a tablet has no
  /// printer to be missing.
  group('ticket mode', () {
    test('reads what the server sends', () {
      final printer = Printer.fromJson(const {
        'id': 's1',
        'name': 'Grill',
        'ticketMode': 'SCREEN',
      });

      expect(printer.ticketMode, TicketMode.screen);
      expect(printer.onScreen, isTrue);
      expect(printer.prints, isFalse);
    });

    test('a station from an older server prints, as it always did', () {
      final printer = Printer.fromJson(const {'id': 's1', 'name': 'Bar'});

      expect(printer.ticketMode, TicketMode.printer);
      expect(printer.prints, isTrue);
      expect(printer.onScreen, isFalse);
    });

    test('a station on both is read and printed', () {
      final printer = Printer.fromJson(const {
        'id': 's1',
        'name': 'Bar',
        'ticketMode': 'BOTH',
      });

      expect(printer.prints, isTrue);
      expect(printer.onScreen, isTrue);
    });

    test('travels on both create and update', () {
      const printer = Printer(
        name: 'Grill',
        printerIp: '',
        ticketMode: TicketMode.screen,
      );

      expect(printer.toCreateJson()['ticketMode'], 'SCREEN');
      expect(printer.toUpdateJson()['ticketMode'], 'SCREEN');
    });

    test('survives copyWith, and can be changed by it', () {
      const printer = Printer(
        name: 'Grill',
        printerIp: '',
        ticketMode: TicketMode.screen,
      );

      expect(printer.copyWith(name: 'Grill 2').ticketMode, TicketMode.screen);
      expect(
        printer.copyWith(ticketMode: TicketMode.both).ticketMode,
        TicketMode.both,
      );
    });
  });

  group('paper width', () {
    test('is read from the box, and absent from a box that predates it', () {
      expect(
        Printer.fromJson({'name': 'Mangal', 'paperWidth': 58}).paperWidth,
        58,
      );
      expect(Printer.fromJson({'name': 'Mangal'}).paperWidth, isNull);
    });

    test(
      'is sent only when known, so an older box does not refuse the save',
      () {
        const narrow = Printer(
          name: 'Mangal',
          printerIp: '192.168.1.29',
          paperWidth: 58,
        );
        expect(narrow.toCreateJson()['paperWidth'], 58);
        expect(narrow.toUpdateJson()['paperWidth'], 58);

        const old = Printer(name: 'Mangal', printerIp: '192.168.1.29');
        expect(old.toCreateJson().containsKey('paperWidth'), isFalse);
        expect(old.toUpdateJson().containsKey('paperWidth'), isFalse);
      },
    );

    test('survives copyWith', () {
      const narrow = Printer(name: 'Mangal', printerIp: '', paperWidth: 58);
      expect(narrow.copyWith(name: 'Mangal 2').paperWidth, 58);
    });
  });

  group('printer model', () {
    test('is read from the box, and absent from a box that predates it', () {
      expect(
        Printer.fromJson({
          'name': 'Mangal',
          'printerModel': 'zywell',
        }).printerModel,
        'zywell',
      );
      expect(Printer.fromJson({'name': 'Mangal'}).printerModel, isNull);
    });

    test(
      'is sent only when known, so an older box does not refuse the save',
      () {
        const zywell = Printer(
          name: 'Mangal',
          printerIp: '192.168.1.4',
          printerModel: 'zywell',
        );
        expect(zywell.toCreateJson()['printerModel'], 'zywell');
        expect(zywell.toUpdateJson()['printerModel'], 'zywell');

        const old = Printer(name: 'Mangal', printerIp: '192.168.1.4');
        expect(old.toCreateJson().containsKey('printerModel'), isFalse);
        expect(old.toUpdateJson().containsKey('printerModel'), isFalse);
      },
    );

    test('survives copyWith', () {
      const zywell = Printer(
        name: 'Mangal',
        printerIp: '',
        printerModel: 'zywell',
      );
      expect(zywell.copyWith(name: 'Mangal 2').printerModel, 'zywell');
    });
  });

  // «Стол раздачи»: станция, на которую печатаются все блюда заказа.
  group('printsAll', () {
    test('читается из ответа бокса и уходит обратно', () {
      final station = Printer.fromJson({
        'id': 's1',
        'name': 'Раздача',
        'printerIp': '192.168.1.60',
        'printsAll': true,
      });
      expect(station.printsAll, isTrue);
      expect(station.toCreateJson()['printsAll'], isTrue);
      expect(station.toUpdateJson()['printsAll'], isTrue);

      final off = Printer.fromJson({
        'id': 's2',
        'name': 'Гриль',
        'printsAll': false,
      });
      expect(off.printsAll, isFalse);
      expect(off.toUpdateJson()['printsAll'], isFalse);
    });

    test('старый бокс поле не отдаёт — и не получает', () {
      final station = Printer.fromJson({'id': 's1', 'name': 'Гриль'});
      expect(station.printsAll, isNull);
      expect(station.toCreateJson().containsKey('printsAll'), isFalse);
      expect(station.toUpdateJson().containsKey('printsAll'), isFalse);
    });

    test('copyWith сохраняет и меняет флаг', () {
      const station = Printer(name: 'Раздача', printerIp: '', printsAll: true);
      expect(station.copyWith(name: 'Раздача 2').printsAll, isTrue);
      expect(station.copyWith(printsAll: false).printsAll, isFalse);
    });
  });
}

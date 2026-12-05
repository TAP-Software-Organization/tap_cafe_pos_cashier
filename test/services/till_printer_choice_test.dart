import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/models/receipt_printer.dart';
import 'package:tap_console/services/till_printer_choice.dart';

const _p1 = ReceiptPrinter(id: 'p1', name: 'Касса 1');
const _p2 = ReceiptPrinter(id: 'p2', name: 'Касса 2');

void main() {
  group('какой printerId слать со счётом', () {
    test('ничего не выбрано — не слать', () {
      expect(
        choosePrinterIdForBill(selectedId: null, printers: const [_p1]),
        isNull,
      );
    });

    test('выбран и есть в списке — слать', () {
      expect(
        choosePrinterIdForBill(selectedId: 'p2', printers: const [_p1, _p2]),
        'p2',
      );
    });

    test('выбранного больше нет — не слать', () {
      expect(
        choosePrinterIdForBill(selectedId: 'p9', printers: const [_p1]),
        isNull,
      );
    });

    test('старый бокс без списка — не слать', () {
      expect(choosePrinterIdForBill(selectedId: 'p1', printers: null), isNull);
    });
  });

  group('выбор хранится на устройстве', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('сохраняется и читается заново', () async {
      final choice = TillPrinterChoice(fetch: () async => const [_p1]);
      await choice.select('p1');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(TillPrinterChoice.prefsKey), 'p1');

      final later = TillPrinterChoice(fetch: () async => const [_p1]);
      await later.load();
      expect(later.selectedId, 'p1');
    });

    test('«по умолчанию» убирает ключ', () async {
      SharedPreferences.setMockInitialValues({
        TillPrinterChoice.prefsKey: 'p1',
      });
      final choice = TillPrinterChoice(fetch: () async => const []);
      await choice.select(null);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(TillPrinterChoice.prefsKey), isFalse);
    });

    test('счёт: выбранный есть — уходит его id', () async {
      SharedPreferences.setMockInitialValues({
        TillPrinterChoice.prefsKey: 'p2',
      });
      final choice = TillPrinterChoice(fetch: () async => const [_p1, _p2]);
      expect(await choice.printerIdForBill(), 'p2');
    });

    test('счёт: ничего не выбрано — бокс даже не спрашиваем', () async {
      var asked = 0;
      final choice = TillPrinterChoice(
        fetch: () async {
          asked++;
          return const [_p1];
        },
      );
      expect(await choice.printerIdForBill(), isNull);
      expect(asked, 0);
    });

    test('счёт: принтер удалили — не слать и сбросить выбор', () async {
      SharedPreferences.setMockInitialValues({
        TillPrinterChoice.prefsKey: 'p2',
      });
      final choice = TillPrinterChoice(fetch: () async => const [_p1]);
      expect(await choice.printerIdForBill(), isNull);
      expect(choice.selectedId, isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(TillPrinterChoice.prefsKey), isFalse);
    });

    test('счёт: старый бокс (404) — не слать', () async {
      SharedPreferences.setMockInitialValues({
        TillPrinterChoice.prefsKey: 'p1',
      });
      final choice = TillPrinterChoice(fetch: () async => null);
      expect(await choice.printerIdForBill(), isNull);
    });

    test('счёт: бокс не ответил — решаем по прошлому списку', () async {
      SharedPreferences.setMockInitialValues({
        TillPrinterChoice.prefsKey: 'p1',
      });
      var fail = false;
      final choice = TillPrinterChoice(
        fetch: () async {
          if (fail) throw Exception('timeout');
          return const [_p1];
        },
      );
      expect(await choice.printerIdForBill(), 'p1');
      fail = true;
      expect(await choice.printerIdForBill(), 'p1');
    });
  });
}

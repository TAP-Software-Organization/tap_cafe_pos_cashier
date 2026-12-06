import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/receipt_printer.dart';

void main() {
  test('читает принтер кассы так, как его отдаёт бокс', () {
    final p = ReceiptPrinter.fromJson({
      'id': 'p1',
      'branchId': 'b1',
      'name': 'Касса 2',
      'printerIp': '192.168.1.22',
      'printerPort': 9101,
      'printerModel': 'zywell',
      'paperWidth': 58,
      'language': 'tm',
      'isCourier': true,
      'isActive': false,
      'createdAt': '2026-12-05T10:00:00Z',
    });
    expect(p.id, 'p1');
    expect(p.name, 'Касса 2');
    expect(p.address, '192.168.1.22:9101');
    expect(p.printerModel, 'zywell');
    expect(p.paperWidth, 58);
    expect(p.language, 'tm');
    expect(p.isCourier, isTrue);
    expect(p.isActive, isFalse);
  });

  test('недостающее заполняется как у бокса по умолчанию', () {
    final p = ReceiptPrinter.fromJson({'id': 'p1', 'name': 'Бар'});
    expect(p.hasPrinter, isFalse);
    expect(p.printerPort, 9100);
    expect(p.printerModel, 'xprinter');
    expect(p.paperWidth, 80);
    expect(p.isCourier, isFalse);
    expect(p.isActive, isTrue);
  });

  test('тело запроса: туда и обратно, пустой адрес — null', () {
    const p = ReceiptPrinter(
      name: ' Касса 3 ',
      printerIp: '10.0.0.5',
      printerModel: 'zywell',
      paperWidth: 58,
      language: 'en',
      isCourier: true,
    );
    final json = p.toJson();
    expect(json['name'], 'Касса 3');
    expect(json.containsKey('id'), isFalse);
    final back = ReceiptPrinter.fromJson(json);
    expect(back.address, '10.0.0.5:9100');
    expect(back.printerModel, 'zywell');
    expect(back.paperWidth, 58);
    expect(back.isCourier, isTrue);

    expect(const ReceiptPrinter(name: 'x').toJson()['printerIp'], isNull);
  });
}

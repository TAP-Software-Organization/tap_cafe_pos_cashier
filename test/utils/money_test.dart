import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/utils/money.dart';

void main() {
  group('Money: показ суммы', () {
    test('нулевые копейки не пишутся', () {
      expect(Money.amount(0), '0');
      expect(Money.amount(12), '12');
      expect(Money.amount(12.0), '12');
      expect(Money.amount(1284), '1284');
      expect(Money.format(12), '12 m');
    });

    test('ненулевые копейки — всегда два знака', () {
      expect(Money.amount(12.5), '12.50');
      expect(Money.amount(12.50), '12.50');
      expect(Money.amount(1284.05), '1284.05');
      expect(Money.amount(0.1), '0.10');
      expect(Money.format(12.5), '12.50 m');
    });

    test('округление до копеек делается до решения о копейках', () {
      expect(Money.amount(11.999), '12');
      expect(Money.amount(12.004), '12');
      expect(Money.amount(12.005 + 0.0001), '12.01');
    });

    test('отрицательные', () {
      expect(Money.amount(-12), '-12');
      expect(Money.amount(-12.5), '-12.50');
      expect(Money.amount(-0.001), '0');
    });

    test('очень большие', () {
      expect(Money.amount(123456789), '123456789');
      expect(Money.amount(123456789.9), '123456789.90');
    });

    test('прибавка', () {
      expect(Money.addition(3), '+3 m');
      expect(Money.addition(3.5), '+3.50 m');
    });

    test('поле ввода получает два знака всегда', () {
      expect(Money.input(12), '12.00');
      expect(Money.input(12.5), '12.50');
    });

    test('сумма строкой от бокса', () {
      expect(Money.amountOf('12.00'), '12');
      expect(Money.amountOf('12.50'), '12.50');
      expect(Money.amountOf(' 0.00 '), '0');
      expect(Money.amountOf('—'), '—');
    });
  });
}

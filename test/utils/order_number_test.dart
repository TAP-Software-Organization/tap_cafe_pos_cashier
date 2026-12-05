import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/screens/orders_control_tab_screen.dart';
import 'package:tap_console/utils/order_number.dart';

/// Короткий номер заказа — тот же, что бокс печатает на чеках.
void main() {
  group('publicOrderNumber', () {
    test('1…100 остаются собой', () {
      expect(publicOrderNumber(1), 1);
      expect(publicOrderNumber(42), 42);
      expect(publicOrderNumber(100), 100);
    });

    test('после сотни начинается снова с единицы', () {
      expect(publicOrderNumber(101), 1);
      expect(publicOrderNumber(200), 100);
      expect(publicOrderNumber(201), 1);
      expect(publicOrderNumber(2318), 18);
    });

    test('ноль и отрицательные не трогаются', () {
      expect(publicOrderNumber(0), 0);
      expect(publicOrderNumber(-5), -5);
    });
  });

  group('publicOrderNumberText', () {
    test('число из оповещения — строкой или числом', () {
      expect(publicOrderNumberText(2318), '18');
      expect(publicOrderNumberText('215'), '15');
    });

    test('не число и пусто', () {
      expect(publicOrderNumberText('A-1'), 'A-1');
      expect(publicOrderNumberText(null), '—');
    });
  });

  group('поиск по номеру с чека', () {
    test('знак номера отбрасывается', () {
      expect(normalizeOrderQuery('#18'), '18');
      expect(normalizeOrderQuery('№ 18'), '18');
      expect(normalizeOrderQuery('18'), '18');
    });
  });
}

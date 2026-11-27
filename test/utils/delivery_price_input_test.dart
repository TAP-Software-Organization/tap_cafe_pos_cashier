import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/utils/delivery_price_input.dart';

/// Поле цены поездки держит текст, а не число, и у пустого поля есть
/// собственный смысл.
void main() {
  test('пусто — цену назначает филиал', () {
    expect(priceOrNull(''), isNull);
    expect(priceOrNull('   '), isNull);
  });

  test('ноль — не пусто: эту поездку везут бесплатно', () {
    expect(priceOrNull('0'), 0);
  });

  test('запятая считается за точку', () {
    expect(priceOrNull('12,5'), 12.5);
    expect(priceOrNull('12.5'), 12.5);
  });

  test('недонабранное не роняет и не врёт', () {
    expect(priceOrNull('15.'), 15);
    expect(priceOrNull('.'), isNull);
    expect(priceOrNull('-5'), isNull);
  });

  test('в поле ноль показывается нулём, а пусто — пустотой', () {
    expect(deliveryPriceText(null), '');
    expect(deliveryPriceText(0), '0');
    expect(deliveryPriceText(35), '35');
    expect(deliveryPriceText(12.5), '12.50');
  });
}

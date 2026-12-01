import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/screens/orders_control_tab_screen.dart';

/// Телефон, набранный так, как его произносят.
///
/// В базе он лежит сплошняком — `+99365289020`, — а кассир повторяет за
/// гостем «65 28-90-20». Поиск по подстроке такое не находил, и экран
/// отвечал «ничего не найдено» на верный номер.
void main() {
  group('что уходит в поиск', () {
    test('из телефона убираются пробелы и чёрточки', () {
      expect(normalizeOrderQuery('65 28-90-20'), '65289020');
      expect(normalizeOrderQuery('+993 65 289020'), '+99365289020');
      expect(normalizeOrderQuery('(65) 289-020'), '65289020');
    });

    test('номер заказа остаётся номером заказа', () {
      expect(normalizeOrderQuery('42'), '42');
    });

    test('слова не трогаются: это может быть блюдо, имя или комментарий', () {
      expect(normalizeOrderQuery('Сырная тарелка'), 'Сырная тарелка');
      expect(normalizeOrderQuery('  без лука '), 'без лука');
      // Дефис внутри названия — часть слова, а не разделитель номера.
      expect(normalizeOrderQuery('Чи-борек'), 'Чи-борек');
    });

    test('пустая строка остаётся пустой', () {
      expect(normalizeOrderQuery('   '), '');
    });
  });
}

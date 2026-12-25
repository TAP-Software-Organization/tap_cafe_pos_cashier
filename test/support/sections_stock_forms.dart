import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Формы склада в облике «Стекло» набирают не в строке таблицы, а в карточке
// выбранной строки (цифровой панелью или с клавиатуры). Тесты делают то же:
// касаются строки и пишут в поля карточки.

Finder _field(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(TextField),
);

/// Приход: выбрать строку [product] и набрать количество и цену.
Future<void> typeReceiving(
  WidgetTester tester,
  String product, {
  String? qty,
  String? price,
}) async {
  await tester.tap(find.text(product).first);
  await tester.pump();
  if (qty != null) await tester.enterText(_field('rcv_qty'), qty);
  if (price != null) await tester.enterText(_field('rcv_price'), price);
  await tester.pump();
}

/// Пересчёт: выбрать строку [product] и набрать, сколько насчитали.
Future<void> typeCount(WidgetTester tester, String product, String qty) async {
  await tester.tap(find.text(product).first);
  await tester.pump();
  await tester.enterText(_field('count_qty'), qty);
  await tester.pump();
}

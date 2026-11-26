// Карточка ростом с то, что в ней лежит.
//
// Подвал закладывал худший случай: две строки имени и две состава, у всех
// одинаково. Блюдо, которое зовётся «Латте» и состава не имеет, держало под
// собой пустоту в три строки — на экране кассы это половина подвала, отданная
// ни за что.
//
// Строки считаются по разделу: самое длинное имя и самый длинный состав
// задают высоту всем карточкам раздела, поэтому ряд остаётся ровным.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/utils/menu_grid.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/utils/text_lines.dart';

void main() {
  const scaler = TextScaler.noScaling;
  final nameStyle = AppStyle.b1Semibold.copyWith(height: 22 / 16);

  group('сколько строк занимает текст', () {
    test('пусто — ноль строк, а не одна пустая', () {
      expect(linesOf(null, nameStyle, 200, maxLines: 2), 0);
      expect(linesOf('   ', nameStyle, 200, maxLines: 2), 0);
    });

    test('короткое имя — одна строка, длинное — две', () {
      expect(linesOf('Латте', nameStyle, 200, maxLines: 2), 1);
      expect(
        linesOf(
          'Дальневосточный салат с мидиями 300гр',
          nameStyle,
          200,
          maxLines: 2,
        ),
        2,
      );
    });

    test('больше отведённого не считается', () {
      final many = List.filled(40, 'слово').join(' ');
      expect(linesOf(many, nameStyle, 120, maxLines: 2), 2);
    });

    test('раздел берёт самое длинное из своих', () {
      final lines = maxLinesOf(
        ['Латте', 'Дальневосточный салат с мидиями 300гр'],
        nameStyle,
        200,
        maxLines: 2,
      );
      expect(lines, 2);
    });

    test('раздел из одних коротких — одна строка', () {
      expect(
        maxLinesOf(['Латте', 'Кола', 'Чай'], nameStyle, 200, maxLines: 2),
        1,
      );
    });
  });

  group('высота подвала', () {
    test('раздел без состава и с короткими именами ниже худшего случая', () {
      final full = MenuGrid.regular.footerHeight(scaler);
      final lean = MenuGrid.regular.footerHeight(
        scaler,
        nameLines: 1,
        partsLines: 0,
      );

      // Экономия — строка имени, отступ и две строки состава.
      expect(full - lean, 22 + MenuGrid.regular.partsGap + 16 * 2);
      expect(lean, lessThan(full));
    });

    test('состав есть — его строки считаются с отступом над ними', () {
      final without = MenuGrid.regular.footerHeight(
        scaler,
        nameLines: 1,
        partsLines: 0,
      );
      final withOne = MenuGrid.regular.footerHeight(
        scaler,
        nameLines: 1,
        partsLines: 1,
      );

      expect(withOne - without, MenuGrid.regular.partsGap + 16);
    });

    test('ниже одной строки имени подвал не опускается', () {
      // Имя есть всегда: блюдо без названия — это не блюдо.
      expect(
        MenuGrid.regular.footerHeight(scaler, nameLines: 0, partsLines: 0),
        MenuGrid.regular.footerHeight(scaler, nameLines: 1, partsLines: 0),
      );
    });

    test('больше двух строк не закладывается, сколько ни проси', () {
      expect(
        MenuGrid.regular.footerHeight(scaler, nameLines: 5, partsLines: 5),
        MenuGrid.regular.footerHeight(scaler),
      );
    });
  });

  test('ширина текста — ячейка без боковых полей', () {
    expect(MenuGrid.regular.textWidth(232), 232 - 14 * 2);
    expect(MenuGrid.regular.textWidth(10), 0);
  });
}

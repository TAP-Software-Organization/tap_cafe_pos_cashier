import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/theme/app_theme.dart';
import 'package:tap_console/utils/style.dart';
// Поле со своей клавиатурой берётся из набора компонентов — одним импортом.
import 'package:tap_console/widgets/ds/ds.dart';
// Прежний путь остаётся рабочим: по нему импортируют экраны оплаты и смены.
import 'package:tap_console/widgets/glass_text_field.dart' as legacy;

/// Номер глифа знака [codePoint] в таблице cmap файла шрифта; 0 — знака нет.
int _glyphOf(String path, int codePoint) {
  final bytes = File(path).readAsBytesSync();
  final d = ByteData.sublistView(Uint8List.fromList(bytes));
  final tables = d.getUint16(4);
  for (var i = 0; i < tables; i++) {
    final rec = 12 + 16 * i;
    final tag = String.fromCharCodes(bytes.sublist(rec, rec + 4));
    if (tag != 'cmap') continue;
    final cmap = d.getUint32(rec + 8);
    final subtables = d.getUint16(cmap + 2);
    for (var j = 0; j < subtables; j++) {
      final s = cmap + d.getUint32(cmap + 4 + 8 * j + 4);
      final format = d.getUint16(s);
      if (format == 4) {
        final segX2 = d.getUint16(s + 6);
        final ends = s + 14;
        final starts = ends + segX2 + 2;
        final deltas = starts + segX2;
        final offsets = deltas + segX2;
        for (var k = 0; k < segX2; k += 2) {
          final start = d.getUint16(starts + k);
          final end = d.getUint16(ends + k);
          if (codePoint < start || codePoint > end) continue;
          final delta = d.getInt16(deltas + k);
          final offset = d.getUint16(offsets + k);
          if (offset == 0) return (codePoint + delta) & 0xFFFF;
          final glyph = d.getUint16(
            offsets + k + offset + 2 * (codePoint - start),
          );
          return glyph == 0 ? 0 : (glyph + delta) & 0xFFFF;
        }
        return 0;
      }
      if (format == 12) {
        final groups = d.getUint32(s + 12);
        for (var k = 0; k < groups; k++) {
          final g = s + 16 + 12 * k;
          final start = d.getUint32(g);
          final end = d.getUint32(g + 4);
          if (codePoint >= start && codePoint <= end) {
            return d.getUint32(g + 8) + codePoint - start;
          }
        }
        return 0;
      }
    }
  }
  return 0;
}

void main() {
  group('Запасной шрифт для стрелки «→»', () {
    const arrow = 0x2192;

    test('в Nunito стрелки нет, в InterDisplay — есть во всех весах', () {
      for (final w in const ['SemiBold', 'Bold', 'ExtraBold', 'Black']) {
        expect(
          _glyphOf('assets/fonts/nunito/Nunito-$w.ttf', arrow),
          0,
          reason: 'Nunito-$w: если стрелка появилась, запасной шрифт не нужен',
        );
        expect(
          _glyphOf('assets/fonts/inter/InterDisplay-$w.ttf', arrow),
          isNot(0),
          reason: 'InterDisplay-$w',
        );
      }
      // Разбор таблицы сам себя проверяет на знаке, который есть в обоих.
      expect(_glyphOf('assets/fonts/nunito/Nunito-Bold.ttf', 0x416), isNot(0));
    });

    test('стили кассы и тема называют InterDisplay запасным', () {
      expect(AppStyle.fontFamilyFallback, contains('InterDisplay'));
      for (final style in [
        AppStyle.body,
        AppStyle.caption,
        AppStyle.title,
        AppStyle.b2Regular,
        AppStyle.h3Bold,
        AppStyle.subXs,
      ]) {
        expect(style.fontFamilyFallback, AppStyle.fontFamilyFallback);
      }
      final theme = AppTheme.light;
      expect(
        theme.textTheme.bodyMedium!.fontFamilyFallback,
        AppStyle.fontFamilyFallback,
      );
    });

    testWidgets('текст без своего стиля наследует запасной шрифт', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: Text(
              'папка → категория',
              style: TextStyle(fontFamily: AppStyle.fontFamily),
            ),
          ),
        ),
      );
      final rich = tester.widget<RichText>(find.byType(RichText).first);
      expect(rich.text.style!.fontFamilyFallback, AppStyle.fontFamilyFallback);
    });
  });

  group('Контурные значки: дополнения', () {
    test('у значков Material, которых не хватало группам, есть пары', () {
      final pairs = <IconData, GlassIcons>{
        Icons.visibility: GlassIcons.eye,
        Icons.visibility_outlined: GlassIcons.eye,
        Icons.visibility_off: GlassIcons.eyeOff,
        Icons.visibility_off_outlined: GlassIcons.eyeOff,
        Icons.photo_camera: GlassIcons.camera,
        Icons.camera_alt: GlassIcons.camera,
        Icons.drag_indicator: GlassIcons.grip,
        Icons.drag_handle: GlassIcons.grip,
        Icons.arrow_forward: GlassIcons.forward,
        Icons.east: GlassIcons.forward,
      };
      pairs.forEach((material, glass) {
        expect(GlassGlyph.pairOf(material), glass, reason: '$material');
      });
    });

    testWidgets('каждый значок набора рисуется', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Wrap(
              children: [for (final g in GlassIcons.values) GlassGlyph(g)],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byType(GlassGlyph), findsNWidgets(GlassIcons.values.length));
    });
  });

  test('поле со своей клавиатурой экспортируется из ds.dart', () {
    // Один и тот же класс по обоим путям — иначе экраны, которые берут его
    // по-разному, получили бы две несовместимые клавиатуры.
    expect(
      GlassKeyboardController.instance,
      same(legacy.GlassKeyboardController.instance),
    );
    expect(GlassTextField, legacy.GlassTextField);
    expect(GlassKeyboardAvoider, legacy.GlassKeyboardAvoider);
    expect(GlassKeyboardLift, legacy.GlassKeyboardLift);
    expect(GlassFieldKeyboard.inline, legacy.GlassFieldKeyboard.inline);
  });
}

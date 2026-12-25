import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/utils/style.dart';

/// Грузит в тест настоящие шрифты кассы — для снимков экранов
/// (`test/preview`). Без этого `flutter test` рисует текст квадратиками
/// шрифта Ahem, а значки Material — пустыми рамками.
///
/// Обычным тестам это не нужно: раскладку они проверяют и на Ahem.
Future<void> loadPreviewFonts() async {
  final loader = FontLoader(AppStyle.fontFamily);
  for (final path in const [
    'assets/fonts/nunito/Nunito-SemiBold.ttf',
    'assets/fonts/nunito/Nunito-Bold.ttf',
    'assets/fonts/nunito/Nunito-ExtraBold.ttf',
    'assets/fonts/nunito/Nunito-Black.ttf',
  ]) {
    loader.addFont(
      File(path).readAsBytes().then((b) => ByteData.view(b.buffer)),
    );
  }
  await loader.load();

  // Запасной шрифт: знаки, которых в Nunito нет (стрелка «→»).
  final fallback = FontLoader(AppStyle.fontFamilyFallback.first);
  for (final path in const [
    'assets/fonts/inter/InterDisplay-SemiBold.ttf',
    'assets/fonts/inter/InterDisplay-Bold.ttf',
    'assets/fonts/inter/InterDisplay-ExtraBold.ttf',
    'assets/fonts/inter/InterDisplay-Black.ttf',
  ]) {
    fallback.addFont(
      File(path).readAsBytes().then((b) => ByteData.view(b.buffer)),
    );
  }
  await fallback.load();

  // Значки Material лежат рядом с движком Flutter, а не в проекте.
  for (
    var dir = File(Platform.resolvedExecutable).parent;
    dir.path != dir.parent.path;
    dir = dir.parent
  ) {
    final icons = File('${dir.path}/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final glyphs = FontLoader('MaterialIcons');
      glyphs.addFont(icons.readAsBytes().then((b) => ByteData.view(b.buffer)));
      await glyphs.load();
      break;
    }
  }
}

@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/theme/app_theme.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/preview_fonts.dart';

/// Сведение «Стекла» картинками: дополненные значки, стрелка «→» запасным
/// шрифтом, общее окно подтверждения, системные дата и время.
///
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens
Future<void> _size(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  debugDisableShadows = false;
}

Future<void> _snap(String file) async {
  try {
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  } finally {
    debugDisableShadows = true;
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  testWidgets('значки-дополнения и стрелка', (tester) async {
    await _size(tester, const Size(760, 300));
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: Scaffold(
          backgroundColor: Colors.transparent,
          body: GlassBackground(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (final icon in const [
                        Icons.visibility_outlined,
                        Icons.visibility_off_outlined,
                        Icons.photo_camera,
                        Icons.drag_indicator,
                        Icons.arrow_forward,
                        // Соседи из макета — для сравнения толщины линии.
                        Icons.lock_outline,
                        Icons.print,
                        Icons.arrow_back,
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: GlassIconButton(
                            icon: icon,
                            tooltip: '',
                            blur: false,
                            onPressed: () {},
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Папки идут одним уровнем: папка → категория → блюда',
                    style: AppStyle.caption.copyWith(color: AppColors.ink2),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Бухгалтерия → Кассы',
                    style: AppStyle.body.copyWith(color: AppColors.ink),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Касса 1 → Сейф',
                    style: AppStyle.title.copyWith(color: AppColors.ink),
                  ),
                  const SizedBox(height: 8),
                  // Стиль, собранный на месте: запасной шрифт приходит из темы.
                  const Text(
                    'блюдо 20 мин → гость видит 30 мин',
                    style: TextStyle(
                      fontFamily: AppStyle.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await _snap('glass_integrate_icons.png');
  });
}

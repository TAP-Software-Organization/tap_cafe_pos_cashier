@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/models/dashboard_tab.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/theme/app_theme.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/glass_gallery.dart';
import '../support/glass_shell.dart';
import '../support/preview_fonts.dart';

/// Основа стиля «Стекло» картинками: оболочка (шторка закрыта и раскрыта),
/// все новые компоненты и клавиатура — на обоих экранах кассы.
///
/// Это снимки, чтобы посмотреть глазами и сравнить с макетами
/// (`GlassHall.png`, `GlassDrawer.png`, `GlassKbSearch.png`), а не проверки:
/// поведение держат `glass_kit_test`, `glass_keyboard_test` и
/// `glass_shell_test`.
///
///   Посмотреть:   flutter test --tags preview --run-skipped
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens
const _wide = Size(1366, 768);
const _narrow = Size(1024, 768);

Future<void> _size(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  // В тестах Flutter рисует тени без размытия — сплошной копией фигуры,
  // чтобы снимки не зависели от машины. Здесь снимок нужен, чтобы
  // посмотреть, а стекло без мягкой тени не похоже на себя.
  debugDisableShadows = false;
}

/// Снимает экран в файл и возвращает тени как были: тест, который оставил
/// отладочную переменную изменённой, Flutter считает упавшим.
Future<void> _snap(String file) async {
  try {
    await expectLater(find.byType(MaterialApp), matchesGoldenFile(file));
  } finally {
    debugDisableShadows = true;
  }
}

Widget _page(Widget child, {required bool blur}) {
  final prefs = GlassPrefs();
  prefs.setBlur(blur);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    builder: (context, page) => GlassScope(prefs: prefs, child: page!),
    home: Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(child: child),
    ),
  );
}

/// То, что стоит в середине раздела: карточки и строки прежнего набора,
/// чтобы было видно, как выглядит ещё не переложенный экран в новой теме.
class _SectionBody extends StatelessWidget {
  const _SectionBody();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: DsPanel(
              title: 'Позиции склада',
              subtitle: 'Панель и строки прежнего набора в новой теме',
              trailing: DsButton.primary(
                label: 'Приход',
                icon: Icons.add,
                onPressed: () {},
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (name, left, tone, state) in const [
                    ('Баранина, корейка', '12,4 кг', DsTone.success, 'В норме'),
                    ('Лук репчатый', '3,0 кг', DsTone.warning, 'Мало'),
                    ('Лаваш', '0 шт', DsTone.error, 'Закончился'),
                    ('Чай зелёный', '1,8 кг', DsTone.neutral, 'Без нормы'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: DsRow(
                        onTap: () {},
                        children: [
                          const DsIconTile(icon: Icons.inventory_2_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  name,
                                  style: AppStyle.labelSm.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Остаток $left',
                                  style: AppStyle.paraXs.copyWith(
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DsBadge(label: state, tone: tone, showDot: true),
                          const SizedBox(width: 12),
                          DsButton(label: 'Списать', onPressed: () {}),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 128,
            child: GlassActionColumn(
              children: [
                GlassActionTile.wide(
                  label: 'Приход',
                  icon: Icons.south_west,
                  tone: GlassTileTone.primary,
                  onPressed: () {},
                ),
                GlassActionTile.wide(
                  label: 'Списание',
                  icon: Icons.north_east,
                  onPressed: () {},
                ),
                GlassActionTile.wide(
                  label: 'Пересчёт',
                  icon: Icons.fact_check_outlined,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void main() {
  setUpAll(loadPreviewFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  for (final (size, tag) in const [(_wide, '1366'), (_narrow, '1024')]) {
    testWidgets('оболочка, шторка закрыта, $tag', (tester) async {
      await _size(tester, size);
      await tester.pumpWidget(
        shellApp(
          home: const GlassShellDemo(
            selected: DashboardTab.stock,
            ordersBadge: 2,
            basket: 3,
            body: _SectionBody(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await _snap('glass_shell_rail_$tag.png');
    });

    testWidgets('оболочка, шторка раскрыта, $tag', (tester) async {
      await _size(tester, size);
      await tester.pumpWidget(
        shellApp(
          home: const GlassShellDemo(
            expanded: true,
            selected: DashboardTab.orders,
            ordersBadge: 2,
            basket: 3,
            body: _SectionBody(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await _snap('glass_shell_drawer_$tag.png');
    });

    testWidgets('компоненты, $tag', (tester) async {
      await _size(tester, size);
      await tester.pumpWidget(_page(const GlassGallery(), blur: false));
      await tester.pump();
      await _snap('glass_kit_$tag.png');
    });
  }

  testWidgets('компоненты с размытием фона', (tester) async {
    await _size(tester, _wide);
    await tester.pumpWidget(_page(const GlassGallery(), blur: true));
    await tester.pump();
    await _snap('glass_kit_1366_blur.png');
  });

  for (final (layout, text, label, file) in const [
    (GlassKeyboardLayout.ru, 'шаш', 'Найти блюдо', 'glass_keyboard_ru.png'),
    (GlassKeyboardLayout.tm, 'Aýg', 'Имя гостя', 'glass_keyboard_tm.png'),
    (
      GlassKeyboardLayout.en,
      'No onion, well d',
      'Заметка',
      'glass_keyboard_en.png',
    ),
  ]) {
    testWidgets('клавиатура ${layout.name}', (tester) async {
      await _size(tester, _wide);
      await tester.pumpWidget(
        _page(
          GlassKeyboardGallery(layout: layout, text: text, label: label),
          blur: false,
        ),
      );
      await tester.pump();
      await _snap(file);
    });
  }

  testWidgets('клавиатура на 1024', (tester) async {
    await _size(tester, _narrow);
    await tester.pumpWidget(_page(const GlassKeyboardGallery(), blur: false));
    await tester.pump();
    await _snap('glass_keyboard_ru_1024.png');
  });
}

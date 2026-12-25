@Tags(['preview'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/theme/app_theme.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/widgets/confirm_dialog.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/pay_glass_support.dart';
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

  // Окно открывается поверх стеклянного фона — как поверх экрана кассы.
  Future<void> open(
    WidgetTester tester,
    Size size,
    Future<void> Function(BuildContext context) show,
  ) async {
    await _size(tester, size);
    await tester.pumpWidget(
      glassApp(
        home: Scaffold(
          backgroundColor: Colors.transparent,
          body: GlassBackground(
            child: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () => show(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  for (final size in const [Size(1366, 768), Size(1024, 768)]) {
    final tag = size.width.toInt();

    testWidgets('окно подтверждения: деньги от курьера, $tag', (tester) async {
      await open(
        tester,
        size,
        (context) => showConfirmDialog(
          context: context,
          title: 'Принять 1 250.00 m от курьера?',
          message:
              'Заказ № 1048 · Огулджерен Бердымухамедова · '
              'мкр. Парахат 7/3, дом 12, подъезд 4, кв. 187\n'
              'Курьер: Довлетгельды Аннамухаммедов\n'
              'Наличными, в текущую смену. Довлетгельды Аннамухаммедов '
              'возьмёт с гостя 1 250.00 m.',
          cancelLabel: 'Отмена',
          confirmLabel: 'Принять 1 250.00 m',
        ),
      );
      await _snap('glass_integrate_confirm_$tag.png');
    });

    testWidgets('окно подтверждения: опасное действие, $tag', (tester) async {
      await open(
        tester,
        size,
        (context) => showConfirmDialog(
          context: context,
          title: 'Отменить заказ?',
          message:
              'Заказ № 1048 · Огулджерен Бердымухамедова\n'
              'Гость уже оплатил 1 250.00 m — деньги нужно вернуть.',
          cancelLabel: 'Отмена',
          confirmLabel: 'Отменить заказ',
          confirmIsDestructive: true,
        ),
      );
      await _snap('glass_integrate_confirm_danger_$tag.png');
    });

    testWidgets('системный выбор даты, $tag', (tester) async {
      await open(
        tester,
        size,
        (context) => showDatePicker(
          context: context,
          initialDate: DateTime(2026, 12, 25),
          currentDate: DateTime(2026, 12, 21),
          firstDate: DateTime(2026, 12, 10),
          lastDate: DateTime(2027, 12, 31),
        ),
      );
      await _snap('glass_integrate_date_$tag.png');
    });

    testWidgets('системный выбор времени, $tag', (tester) async {
      await open(
        tester,
        size,
        (context) => showTimePicker(
          context: context,
          initialTime: const TimeOfDay(hour: 18, minute: 30),
        ),
      );
      await _snap('glass_integrate_time_$tag.png');
    });

    testWidgets('системный выбор периода, $tag', (tester) async {
      await open(
        tester,
        size,
        (context) => showDateRangePicker(
          context: context,
          initialDateRange: DateTimeRange(
            start: DateTime(2026, 12, 14),
            end: DateTime(2026, 12, 25),
          ),
          currentDate: DateTime(2026, 12, 25),
          firstDate: DateTime(2026, 1, 1),
          lastDate: DateTime(2027, 12, 31),
        ),
      );
      await _snap('glass_integrate_range_$tag.png');
    });
  }
}

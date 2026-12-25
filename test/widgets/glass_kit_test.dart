import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/theme/app_theme.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/glass_layout.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/utils/tokens.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/glass_gallery.dart';

/// Компоненты стиля «Стекло»: рисуются на обоих экранах кассы без
/// переполнений, держат размеры из дизайн-системы и делают то, что на них
/// написано.

const _wide = Size(1366, 768);
const _narrow = Size(1024, 768);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = _wide,
  GlassPrefs? prefs,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, page) => GlassScope(prefs: prefs, child: page!),
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: GlassBackground(child: child),
      ),
    ),
  );
  await tester.pump();
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
  });

  group('все компоненты разом', () {
    for (final size in const [_wide, _narrow]) {
      for (final blur in const [false, true]) {
        testWidgets(
          'помещаются на ${size.width.toInt()}×'
          '${size.height.toInt()}, размытие ${blur ? 'включено' : 'выключено'}',
          (tester) async {
            final prefs = GlassPrefs();
            await prefs.setBlur(blur);

            await _pump(tester, const GlassGallery(), size: size, prefs: prefs);

            expect(tester.takeException(), isNull);
            expect(find.byType(GlassPrimaryButton), findsWidgets);
            expect(find.byType(GlassNumpad), findsOneWidget);
            expect(
              find.byType(BackdropFilter),
              blur ? findsWidgets : findsNothing,
            );
          },
        );
      }
    }
  });

  group('размытие с выключателем', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    testWidgets('на Windows выключено, пока не включат', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final prefs = GlassPrefs();

      await _pump(
        tester,
        const Center(
          child: GlassSurface(width: 200, height: 100, child: Text('стекло')),
        ),
        prefs: prefs,
      );

      expect(prefs.blur, isFalse);
      expect(find.byType(BackdropFilter), findsNothing);
      // Запасной вариант: белая заливка 0,86, раскладка та же.
      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(GlassSurface),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((box.decoration as BoxDecoration).color, AppColors.glassFallback);
      expect(tester.getSize(find.byType(GlassSurface)), const Size(200, 100));

      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('щелчок выключателя перестраивает стекло и запоминается', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final prefs = GlassPrefs();

      await _pump(
        tester,
        const Center(
          child: GlassSurface(width: 200, height: 100, child: Text('стекло')),
        ),
        prefs: prefs,
      );
      expect(find.byType(BackdropFilter), findsNothing);

      await prefs.setBlur(true);
      await tester.pump();

      final filter = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
      expect(filter.filter, ImageFilter.blur(sigmaX: 22, sigmaY: 22));
      expect(tester.getSize(find.byType(GlassSurface)), const Size(200, 100));

      final stored = await SharedPreferences.getInstance();
      expect(stored.getBool(GlassPrefs.blurKey), isTrue);

      // Другая касса на том же устройстве после перезапуска читает выбор.
      final again = GlassPrefs();
      await again.load();
      expect(again.blur, isTrue);

      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('не на Windows — включено по умолчанию', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(GlassPrefs().blur, isTrue);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('строке длинного списка размытие запрещают на месте', (
      tester,
    ) async {
      final prefs = GlassPrefs();
      await prefs.setBlur(true);

      await _pump(
        tester,
        const Center(child: GlassSurface(blur: false, width: 200, height: 60)),
        prefs: prefs,
      );

      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('плотное стекло своего размытия не имеет', (tester) async {
      final prefs = GlassPrefs();
      await prefs.setBlur(true);

      await _pump(
        tester,
        const Center(
          child: GlassSurface(level: GlassLevel.strong, width: 200, height: 60),
        ),
        prefs: prefs,
      );

      expect(find.byType(BackdropFilter), findsNothing);
    });

    test('шторка разделов закрыта по умолчанию, выбор запоминается', () async {
      final prefs = GlassPrefs();
      await prefs.load();
      expect(prefs.navExpanded, isFalse);

      await prefs.setNavExpanded(true);

      final again = GlassPrefs();
      await again.load();
      expect(again.navExpanded, isTrue);
    });
  });

  group('размеры из дизайн-системы', () {
    test('кнопка под палец — 48, меньше 44 не бывает', () {
      expect(AppLayout.touchTarget, 48);
      expect(AppLayout.touchMin, 44);
      expect(AppLayout.buttonPrimary, 64);
      expect(AppLayout.key, 52);
      expect(AppLayout.headerHeight, 60);
      expect(AppLayout.sidebarRailWidth, 88);
    });

    test('читаемого текста мельче 13 px в шкале нет', () {
      final styles = <String, TextStyle>{
        'b3Regular': AppStyle.b3Regular,
        'b3Medium': AppStyle.b3Medium,
        'b4Regular': AppStyle.b4Regular,
        'b4Medium': AppStyle.b4Medium,
        'b4Semibold': AppStyle.b4Semibold,
        'labelXs': AppStyle.labelXs,
        'paraXs': AppStyle.paraXs,
        'subXs': AppStyle.subXs,
        'sub2xs': AppStyle.sub2xs,
        'caption': AppStyle.caption,
        'label': AppStyle.label,
        'body': AppStyle.body,
      };
      for (final entry in styles.entries) {
        expect(
          entry.value.fontSize,
          greaterThanOrEqualTo(13),
          reason: entry.key,
        );
        expect(entry.value.fontFamily, AppStyle.fontFamily, reason: entry.key);
      }
      // Единственное исключение — подпись в цветном блоке и под значком
      // шторки.
      expect(AppStyle.tag.fontSize, 12);
    });

    test('тонкого текста нет: обычный вес — 600', () {
      expect(AppStyle.b2Regular.fontWeight, FontWeight.w600);
      expect(AppStyle.b2Medium.fontWeight, FontWeight.w600);
      expect(AppStyle.b2Bold.fontWeight, FontWeight.w800);
      expect(AppStyle.tableNumber.fontWeight, FontWeight.w900);
    });

    testWidgets('главная кнопка 64 px, в строке — 48 px', (tester) async {
      await _pump(
        tester,
        Center(
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassPrimaryButton(
                  key: const Key('big'),
                  label: 'На кухню',
                  sub: '250,00',
                  icon: Icons.send_outlined,
                  onPressed: () {},
                ),
                const SizedBox(height: 20),
                GlassPrimaryButton.compact(
                  key: const Key('small'),
                  label: 'Оплатить',
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.getSize(find.byKey(const Key('big'))), const Size(360, 64));
      final small = tester.getSize(find.byKey(const Key('small')));
      expect(small.height, 48);
      expect(small.width, lessThan(360), reason: 'по ширине подписи');
      expect(tester.takeException(), isNull);
    });

    testWidgets('плитка действия 108×86 и 128×86', (tester) async {
      await _pump(
        tester,
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassActionTile(
                key: const Key('order'),
                label: 'Пересадить',
                icon: Icons.swap_horiz,
                onPressed: () {},
              ),
              const SizedBox(width: 12),
              GlassActionTile.wide(
                key: const Key('section'),
                label: 'Доставка',
                icon: Icons.local_shipping_outlined,
                alert: '2',
                onPressed: () {},
              ),
            ],
          ),
        ),
      );

      expect(
        tester.getSize(find.byKey(const Key('order'))),
        const Size(108, 86),
      );
      expect(
        tester.getSize(
          find.descendant(
            of: find.byKey(const Key('section')),
            matching: find.byType(GlassSurface),
          ),
        ),
        const Size(128, 86),
      );
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('таблетка 48 px, круглая кнопка 48×48, чип 24 px', (
      tester,
    ) async {
      await _pump(
        tester,
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassPill(
                key: const Key('pill'),
                label: 'Занятые',
                onPressed: () {},
              ),
              const SizedBox(width: 8),
              GlassIconButton(
                key: const Key('icon'),
                icon: Icons.search,
                tooltip: 'Поиск',
                onPressed: () {},
              ),
              const SizedBox(width: 8),
              const GlassChip(
                key: Key('chip'),
                label: 'Просит счёт',
                kind: GlassChipKind.wait,
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 300,
                child: GlassInfoRow(
                  key: const Key('info'),
                  icon: Icons.phone_outlined,
                  title: '+993 65 12-34-56',
                  subtitle: 'Aýgül Annaýewa',
                  onTap: () {},
                ),
              ),
            ],
          ),
        ),
      );

      expect(tester.getSize(find.byKey(const Key('pill'))).height, 48);
      expect(
        tester.getSize(
          find.descendant(
            of: find.byKey(const Key('icon')),
            matching: find.byType(GlassSurface),
          ),
        ),
        const Size(48, 48),
      );
      expect(tester.getSize(find.byKey(const Key('chip'))).height, 24);
      expect(
        tester.getSize(find.byKey(const Key('info'))),
        const Size(300, 46),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('чип состояния', () {
    test('каждый вид читается на своей подложке', () {
      for (final kind in GlassChipKind.values) {
        final (bg, fg) = GlassChip.colorsOf(kind);
        expect(
          _contrast(fg, bg),
          greaterThanOrEqualTo(4.5),
          reason: 'вид $kind',
        );
      }
    });
  });

  group('главная кнопка', () {
    testWidgets('нажатие доходит; выключенная и занятая молчат', (
      tester,
    ) async {
      var taps = 0;
      Widget buttons({VoidCallback? onPressed, bool busy = false}) => Center(
        child: SizedBox(
          width: 320,
          child: GlassPrimaryButton(
            label: 'Принять',
            sub: '900,00',
            onPressed: onPressed,
            busy: busy,
          ),
        ),
      );

      await _pump(tester, buttons(onPressed: () => taps++));
      await tester.tap(find.text('Принять'));
      expect(taps, 1);

      await _pump(tester, buttons());
      await tester.tap(find.text('Принять'));
      expect(taps, 1);

      await _pump(tester, buttons(onPressed: () => taps++, busy: true));
      await tester.tap(find.text('Принять'));
      expect(taps, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('длинная подпись ужимается, а не переполняет', (tester) async {
      await _pump(
        tester,
        Center(
          child: SizedBox(
            width: 180,
            child: GlassPrimaryButton(
              label: 'Sargydy kabul etmek we aşhana ibermek',
              sub: '1 284,50',
              icon: Icons.check,
              onPressed: () {},
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('ряд вкладок', () {
    testWidgets('выбранная чёрная; касание сообщает значение', (tester) async {
      String value = 'main';
      await _pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => Align(
            alignment: Alignment.topLeft,
            child: GlassTabs<String>(
              height: 56,
              value: value,
              onChanged: (v) => setState(() => value = v),
              tabs: const [
                GlassTab(value: 'all', label: 'Все залы', count: '14 / 48'),
                GlassTab(value: 'main', label: 'Основной', count: '9 / 20'),
                GlassTab(value: 'vip', label: 'VIP', alert: '2'),
              ],
            ),
          ),
        ),
      );

      GlassLevel levelOf(String label) => tester
          .widget<GlassSurface>(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(GlassSurface),
            ),
          )
          .level;

      expect(levelOf('Основной'), GlassLevel.selected);
      expect(levelOf('Все залы'), GlassLevel.glass);
      expect(find.text('9 / 20'), findsOneWidget);
      expect(find.text('2'), findsOneWidget, reason: 'красный кружок');
      expect(
        tester
            .getSize(
              find
                  .ancestor(
                    of: find.text('VIP'),
                    matching: find.byType(GlassSurface),
                  )
                  .first,
            )
            .height,
        56,
      );

      await tester.tap(find.text('Все залы'));
      await tester.pump();

      expect(value, 'all');
      expect(levelOf('Все залы'), GlassLevel.selected);
      expect(levelOf('Основной'), GlassLevel.glass);
    });

    testWidgets('семь категорий делят узкую ширину без переполнения', (
      tester,
    ) async {
      await _pump(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 520,
            child: GlassTabs<int>(
              fill: true,
              value: 1,
              onChanged: (_) {},
              tabs: [
                for (final (i, name) in const [
                  'Частое',
                  'Шашлыки',
                  'Горячее',
                  'Супы',
                  'Салаты',
                  'Напитки',
                  'Ещё',
                ].indexed)
                  GlassTab(value: i, label: name),
              ],
            ),
          ),
        ),
        size: _narrow,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('не вошедшие вкладки уходят в «Ещё», ряд не выходит за край', (
      tester,
    ) async {
      int value = 0;
      await _pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 420,
              child: GlassTabs<int>(
                value: value,
                onChanged: (v) => setState(() => value = v),
                tabs: [
                  for (var i = 0; i < 8; i++)
                    GlassTab(value: i, label: 'Зал $i'),
                ],
              ),
            ),
          ),
        ),
        size: _narrow,
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsNothing);
      expect(find.text('Ещё'), findsOneWidget);
      expect(find.text('Зал 0'), findsOneWidget);
      expect(find.text('Зал 7'), findsNothing, reason: 'ушла в «Ещё»');
      final row = tester.getRect(find.byType(GlassTabs<int>));
      expect(row.width, lessThanOrEqualTo(420));
      expect(
        tester.getRect(find.text('Ещё')).right,
        lessThanOrEqualTo(row.right),
      );

      // Касание открывает ушедшие списком; выбор доходит до экрана.
      await tester.tap(find.text('Ещё'));
      await tester.pumpAndSettle();
      expect(find.text('Зал 7'), findsOneWidget);
      await tester.tap(find.text('Зал 7'));
      await tester.pumpAndSettle();

      expect(value, 7);
      // Выбранная среди ушедших: «Ещё» чёрная и названа её именем.
      expect(find.text('Ещё'), findsNothing);
      final more = tester.widget<GlassSurface>(
        find.ancestor(
          of: find.text('Зал 7'),
          matching: find.byType(GlassSurface),
        ),
      );
      expect(more.level, GlassLevel.selected);
      expect(tester.takeException(), isNull);
    });

    testWidgets('когда всё входит, таблетки «Ещё» нет', (tester) async {
      await _pump(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: GlassTabs<int>(
            value: 0,
            onChanged: (_) {},
            tabs: const [
              GlassTab(value: 0, label: 'Зал'),
              GlassTab(value: 1, label: 'VIP'),
            ],
          ),
        ),
      );
      expect(find.text('Ещё'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('даже в щели в 120 px ряд не переполняется', (tester) async {
      await _pump(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 120,
            child: GlassTabs<int>(
              value: 3,
              onChanged: (_) {},
              tabs: [
                for (var i = 0; i < 6; i++)
                  GlassTab(value: i, label: 'Основной зал $i'),
              ],
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('узкий экран, 1024×768', () {
    test('порог 1200: размеры берутся из GlassLayout', () {
      final wide = GlassLayout.forWidth(1366);
      final narrow = GlassLayout.forWidth(1024);
      expect(GlassLayout.breakpoint, 1200);
      expect(GlassLayout.forWidth(1200).narrow, isFalse);
      expect(GlassLayout.forWidth(1199).narrow, isTrue);

      expect((wide.railWidth, narrow.railWidth), (88, 72));
      expect((wide.actionTileWidth, narrow.actionTileWidth), (108, 96));
      expect((wide.actionTileWideWidth, narrow.actionTileWideWidth), (128, 96));
      expect((wide.actionTileHeight, narrow.actionTileHeight), (86, 80));
      expect((wide.checkWidth, narrow.checkWidth), (372, 320));
      expect((wide.dishColumns, narrow.dishColumns), (5, 4));
      expect((wide.tableColumns, narrow.tableColumns), (4, 3));
      expect((wide.pillPadding, narrow.pillPadding), (18, 12));
      expect((wide.tabPadding, narrow.tabPadding), (16, 12));
    });

    test('высоты под палец от ширины не зависят', () {
      expect(AppLayout.touchMin, 44);
      expect(AppLayout.control, 48);
      expect(AppLayout.buttonPrimary, 64);
    });

    testWidgets('плитки действий 96×80, кнопки той же высоты', (tester) async {
      await _pump(
        tester,
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassActionTile(
                key: const Key('order'),
                label: 'Пересадить',
                icon: Icons.swap_horiz,
                onPressed: () {},
              ),
              const SizedBox(height: 8),
              GlassActionTile.wide(
                key: const Key('section'),
                label: 'Доставка',
                icon: Icons.local_shipping_outlined,
                count: '14 / 48',
                onPressed: () {},
              ),
              const SizedBox(height: 8),
              GlassPill(
                key: const Key('pill'),
                label: 'Занятые',
                onPressed: () {},
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: 320,
                child: GlassPrimaryButton(
                  key: const Key('main'),
                  label: 'Оплатить',
                  sub: '845,50',
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
        size: _narrow,
      );

      expect(tester.takeException(), isNull);
      Size tile(String key) => tester.getSize(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(GlassSurface),
        ),
      );
      expect(tile('order'), const Size(96, 80));
      expect(tile('section'), const Size(96, 80));
      expect(tester.getSize(find.byKey(const Key('pill'))).height, 48);
      expect(tester.getSize(find.byKey(const Key('main'))).height, 64);
    });

    testWidgets('у таблетки на узком экране поля 12 px вместо 18', (
      tester,
    ) async {
      Future<double> widthAt(Size size) async {
        await _pump(
          tester,
          Center(
            child: GlassPill(
              key: const Key('pill'),
              label: 'Соединить',
              onPressed: () {},
            ),
          ),
          size: size,
        );
        return tester.getSize(find.byKey(const Key('pill'))).width;
      }

      final wide = await widthAt(_wide);
      final narrow = await widthAt(_narrow);
      expect(wide - narrow, 12);
    });

    testWidgets('плитку можно растянуть на ячейку сетки', (tester) async {
      await _pump(
        tester,
        Center(
          child: SizedBox(
            width: 200,
            child: GlassActionTile(
              key: const Key('cell'),
              label: 'Наличные',
              icon: Icons.payments_outlined,
              expand: true,
              height: 84,
              onPressed: () {},
            ),
          ),
        ),
        size: _narrow,
      );
      expect(
        tester.getSize(
          find.descendant(
            of: find.byKey(const Key('cell')),
            matching: find.byType(GlassSurface),
          ),
        ),
        const Size(200, 84),
      );
    });
  });

  group('правая колонка действий', () {
    testWidgets('возврат прижат к низу; лишние плитки листаются', (
      tester,
    ) async {
      await _pump(
        tester,
        Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: 108,
            height: 400,
            child: GlassActionColumn(
              bottom: GlassActionTile(
                key: const Key('back'),
                label: 'К столам',
                icon: Icons.arrow_back,
                onPressed: () {},
              ),
              children: [
                for (final name in const [
                  'Счёт',
                  'Разделить',
                  'Пересадить',
                  'Услуга',
                  'Заметка',
                ])
                  GlassActionTile(
                    label: name,
                    icon: Icons.circle_outlined,
                    onPressed: () {},
                  ),
                GlassActionTile(
                  label: 'Отменить',
                  icon: Icons.close,
                  tone: GlassTileTone.danger,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final column = tester.getRect(find.byType(GlassActionColumn));
      final back = tester.getRect(find.byKey(const Key('back')));
      expect(back.bottom, column.bottom);
    });
  });

  group('цифровая панель', () {
    testWidgets('дописывает и стирает в контроллере', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final keys = <String>[];

      await _pump(
        tester,
        Center(
          child: SizedBox(
            width: 360,
            child: GlassNumpad(
              controller: controller,
              onKey: keys.add,
              maxLength: 6,
            ),
          ),
        ),
      );

      for (final key in ['9', '0', '00', '5']) {
        await tester.tap(find.text(key));
      }
      expect(controller.text, '90005');
      expect(keys, ['9', '0', '00', '5']);

      await tester.tap(find.byIcon(Icons.backspace_outlined));
      expect(controller.text, '9000');

      // Больше шести знаков панель не принимает.
      await tester.tap(find.text('00'));
      await tester.tap(find.text('7'));
      expect(controller.text, '900000');

      await tester.longPress(find.byIcon(Icons.backspace_outlined));
      expect(controller.text, isEmpty);
    });

    testWidgets('левая клавиша — запятая или пусто; клавиши 86 px', (
      tester,
    ) async {
      final typed = <String>[];
      var erased = 0;

      await _pump(
        tester,
        Center(
          child: SizedBox(
            width: 360,
            child: GlassNumpad(
              leftKey: ',',
              onKey: typed.add,
              onBackspace: () => erased++,
            ),
          ),
        ),
      );

      await tester.tap(find.text('1'));
      await tester.tap(find.text(','));
      await tester.tap(find.byIcon(Icons.backspace_outlined));
      expect(typed, ['1', ',']);
      expect(erased, 1);
      expect(
        tester
            .getSize(
              find.ancestor(
                of: find.text('1'),
                matching: find.byType(GlassSurface),
              ),
            )
            .height,
        86,
      );
      // Четыре ряда по 86 и три зазора по 10.
      expect(tester.getSize(find.byType(GlassNumpad)).height, 4 * 86 + 3 * 10);
    });
  });

  group('верхняя полоса', () {
    testWidgets('60 px; длинный подзаголовок обрезается', (tester) async {
      var back = 0;
      await _pump(
        tester,
        Align(
          alignment: Alignment.topCenter,
          child: GlassTopBar(
            title: 'Стол 7',
            subtitle:
                'Основной зал · Мерген · 4 гостя · 1 ч 12 мин · '
                'очень длинное пояснение, которое не помещается в строку',
            backLabel: 'Столы',
            onBack: () => back++,
            actions: [
              GlassPill(label: 'Гость: Аман', height: 44, onPressed: () {}),
              const GlassStatusDot(label: 'На связи', color: AppColors.ok),
              GlassClock(now: () => DateTime(2026, 12, 25, 19, 54)),
            ],
          ),
        ),
        size: _narrow,
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(GlassTopBar)).height, 60);
      expect(find.text('19:54'), findsOneWidget);

      await tester.tap(find.text('Столы'));
      expect(back, 1);
    });
  });
}

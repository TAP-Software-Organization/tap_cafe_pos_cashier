import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/models/dashboard_tab.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/utils/tokens.dart';
import 'package:tap_console/widgets/console_header.dart';
import 'package:tap_console/widgets/console_sidebar.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_look_panel.dart';

import '../support/glass_shell.dart';

/// Оболочка кассы в стиле «Стекло»: шторка разделов, верхняя полоса и
/// выключатель размытия в настройках устройства.

const _wide = Size(1366, 768);
const _narrow = Size(1024, 768);

/// Самое низкое окно, в котором касса открывается на Windows при масштабе
/// экрана 125–150 %.
const _short = Size(1138, 710);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
    LanguageProvider.instance.setLanguage('ru');
  });

  group('шторка разделов', () {
    testWidgets('закрытая — полоса 88 px со значком и подписью под ним', (
      tester,
    ) async {
      await pumpShell(tester, size: _wide);

      expect(tester.takeException(), isNull);
      final rail = tester.getSize(
        find
            .descendant(
              of: find.byType(ConsoleSidebar),
              matching: find.byType(GlassSurface),
            )
            .first,
      );
      expect(rail.width, AppLayout.sidebarRailWidth);
      // Поле экрана 12 px сверху и снизу.
      expect(rail.height, 768 - 24);

      // Подпись под значком, и у «Настроек системы» она короткая.
      expect(find.text('Заказы'), findsOneWidget);
      expect(find.text('Настройки'), findsOneWidget);
      expect(find.text('Настройки системы'), findsNothing);
      expect(find.text('Zakazet'), findsNothing);
    });

    testWidgets('на узком экране закрытая шторка — 72 px', (tester) async {
      await pumpShell(tester, size: _narrow);

      expect(tester.takeException(), isNull);
      final rail = tester.getSize(
        find
            .descendant(
              of: find.byType(ConsoleSidebar),
              matching: find.byType(GlassSurface),
            )
            .first,
      );
      expect(rail.width, 72);
      // Содержимому раздела остаётся 1024 − 12 − 72 = 940 px.
      expect(tester.getSize(find.byType(ConsoleHeader)).width, 940);
      expect(find.text('Заказы'), findsOneWidget);
    });

    testWidgets('выбранный пункт — белая плашка, остальные без заливки', (
      tester,
    ) async {
      await pumpShell(tester, size: _wide, selected: DashboardTab.stock);

      BoxDecoration plate(String label) =>
          tester
                  .widget<Container>(
                    find
                        .ancestor(
                          of: find.text(label),
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration!
              as BoxDecoration;

      expect(plate('Склад').color, Colors.white);
      expect(plate('Склад').boxShadow, AppShadow.railItem);
      expect(plate('Меню').color, isNull);
    });

    for (final size in const [_wide, _narrow, _short]) {
      for (final expanded in const [false, true]) {
        testWidgets('все двенадцать разделов входят без прокрутки: '
            '${size.width.toInt()}×${size.height.toInt()}, '
            '${expanded ? 'раскрыта' : 'закрыта'}', (tester) async {
          await pumpShell(tester, size: size, expanded: expanded);

          expect(tester.takeException(), isNull);
          final list = tester.state<ScrollableState>(
            find.descendant(
              of: find.byType(ConsoleSidebar),
              matching: find.byType(Scrollable),
            ),
          );
          // Раскрытый список на самом низком окне — единственный случай,
          // когда двенадцать пунктов по 44 px не входят: там он листается.
          if (!(expanded && size == _short)) {
            expect(
              list.position.maxScrollExtent,
              0,
              reason: 'список разделов не должен листаться',
            );
          }
          // Пункты не ниже 44 px, как бы тесно ни было.
          final item = tester.getSize(
            find
                .ancestor(
                  of: find.text('Сводка'),
                  matching: find.byType(InkWell),
                )
                .first,
          );
          expect(item.height, greaterThanOrEqualTo(AppLayout.touchMin));
        });
      }
    }

    testWidgets('на трёх языках подписи закрытой шторки не переполняют её', (
      tester,
    ) async {
      for (final lang in const ['ru', 'tm', 'en']) {
        LanguageProvider.instance.setLanguage(lang);
        await pumpShell(tester, size: _narrow);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: lang);
      }
    });

    testWidgets('состав: «Меню», «Управление» — и никаких «Сотрудников»', (
      tester,
    ) async {
      await pumpShell(tester, size: _wide, expanded: true);

      expect(find.text('Меню'), findsOneWidget);
      expect(find.text('Управление'), findsOneWidget);
      expect(find.text('Сотрудники'), findsNothing);
      // Порядок — как на макете GlassDrawer.
      final labels = [
        'Сводка',
        'Отчёты',
        'Меню',
        'Заказы',
        'Гости',
        'Склад',
        'Управление',
        'Настройки системы',
        'Акции',
        'Долги',
        'На проверке',
        'Бухгалтерия',
      ];
      expect(DashboardTab.values, hasLength(labels.length));
      var last = -1.0;
      for (final label in labels) {
        final y = tester.getTopLeft(find.text(label)).dy;
        expect(y, greaterThan(last), reason: label);
        last = y;
      }
    });

    testWidgets('«Управление» открывает раздел сотрудников и залов', (
      tester,
    ) async {
      final shell = await pumpShell(tester, size: _wide);

      await tester.tap(find.text('Управление'));
      await tester.pump();
      expect(shell.selected, DashboardTab.settings);
      // Подзаголовок полосы говорит, что внутри.
      expect(
        find.textContaining('Люди, роли, залы и столы', findRichText: true),
        findsOneWidget,
      );

      await tester.tap(find.text('Меню'));
      await tester.pump();
      expect(shell.selected, DashboardTab.menu);
      expect(
        find.textContaining(
          'Категории, блюда, добавки и комбо',
          findRichText: true,
        ),
        findsOneWidget,
      );
    });

    testWidgets('раскрытая — список с полными названиями и тем, кто вошёл', (
      tester,
    ) async {
      await pumpShell(tester, size: _wide, expanded: true);

      expect(tester.takeException(), isNull);
      final sheet = tester.getSize(
        find
            .descendant(
              of: find.byType(ConsoleSidebar),
              matching: find.byType(GlassSurface),
            )
            .first,
      );
      expect(sheet.width, AppLayout.sidebarWidth);
      expect(find.text('Zakazet'), findsOneWidget);
      expect(find.text('Настройки системы'), findsOneWidget);
      expect(find.text('Айна'), findsOneWidget);
      expect(find.textContaining('+99365000001'), findsOneWidget);
    });

    testWidgets('кнопка сверху раскрывает и сворачивает', (tester) async {
      final shell = await pumpShell(tester, size: _wide);

      await tester.tap(find.byTooltip('Раскрыть меню'));
      await tester.pumpAndSettle();
      expect(shell.expanded, isTrue);
      expect(find.text('Zakazet'), findsOneWidget);

      await tester.tap(find.byTooltip('Свернуть меню'));
      await tester.pumpAndSettle();
      expect(shell.expanded, isFalse);
      expect(find.text('Zakazet'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('касание пункта выбирает раздел, в обоих видах', (
      tester,
    ) async {
      final shell = await pumpShell(tester, size: _wide);

      await tester.tap(find.text('Склад'));
      await tester.pump();
      expect(shell.selected, DashboardTab.stock);

      await tester.tap(find.byTooltip('Раскрыть меню'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Долги'));
      await tester.pump();
      expect(shell.selected, DashboardTab.debts);
    });

    testWidgets('непринятые заказы — красным кружком на «Заказах»', (
      tester,
    ) async {
      await pumpShell(tester, size: _wide, ordersBadge: 2);
      expect(find.byType(GlassCountBadge), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      await pumpShell(tester, size: _wide, ordersBadge: 120, expanded: true);
      expect(find.text('99+'), findsOneWidget);

      await pumpShell(tester, size: _wide, ordersBadge: 0);
      expect(find.byType(GlassCountBadge), findsNothing);
    });

    testWidgets('выход есть в обоих видах', (tester) async {
      final shell = await pumpShell(tester, size: _wide);

      await tester.tap(find.text('Выйти'));
      expect(shell.logouts, 1);

      await tester.tap(find.byTooltip('Раскрыть меню'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Выйти'));
      expect(shell.logouts, 2);
    });
  });

  group('верхняя полоса', () {
    testWidgets('60 px: заголовок, подзаголовок, смена, связь, часы', (
      tester,
    ) async {
      await pumpShell(tester, size: _wide, selected: DashboardTab.stock);

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(ConsoleHeader)).height, 60);
      expect(find.textContaining('Склад', findRichText: true), findsWidgets);
      expect(find.text('Смена открыта'), findsOneWidget);
      expect(find.text('Синхронизация'), findsOneWidget);
      expect(find.byType(GlassClock), findsOneWidget);
    });

    for (final lang in const ['ru', 'tm', 'en']) {
      testWidgets('узкий экран с раскрытой шторкой не переполняется: $lang', (
        tester,
      ) async {
        LanguageProvider.instance.setLanguage(lang);
        await pumpShell(
          tester,
          size: _narrow,
          expanded: true,
          selected: DashboardTab.printers,
          basket: 3,
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        // Часы уступают место кнопкам.
        expect(find.byType(GlassClock), findsNothing);
      });
    }

    testWidgets('нет связи — слово красное, плашки нет', (tester) async {
      await pumpShell(tester, size: _wide, online: false);
      expect(find.text('Нет связи с сервером'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('вид на этом устройстве', () {
    testWidgets('выключатель размытия щёлкает настройку и подписан', (
      tester,
    ) async {
      final prefs = GlassPrefs();
      await prefs.setBlur(false);

      await pumpLookPanel(tester, prefs: prefs);

      expect(find.text('Вид на этом устройстве'), findsOneWidget);
      expect(find.text('Размытие фона под стеклом'), findsOneWidget);
      expect(tester.widget<DsSwitch>(find.byType(DsSwitch)).value, isFalse);

      await tester.tap(find.byType(DsSwitch));
      await tester.pumpAndSettle();

      expect(prefs.blur, isTrue);
      expect(tester.widget<DsSwitch>(find.byType(DsSwitch)).value, isTrue);
      final stored = await SharedPreferences.getInstance();
      expect(stored.getBool(GlassPrefs.blurKey), isTrue);

      // И вся строка нажимается, не только сам выключатель.
      await tester.tap(find.text('Размытие фона под стеклом'));
      await tester.pumpAndSettle();
      expect(prefs.blur, isFalse);
    });

    testWidgets('подписи есть на туркменском и английском', (tester) async {
      LanguageProvider.instance.setLanguage('tm');
      await pumpLookPanel(tester, prefs: GlassPrefs());
      expect(find.text('Aýnanyň aňyrsyny bulaşdyrmak'), findsOneWidget);

      LanguageProvider.instance.setLanguage('en');
      await pumpLookPanel(tester, prefs: GlassPrefs());
      await tester.pump();
      expect(find.text('Blur behind glass'), findsOneWidget);
      expect(find.byType(GlassLookPanel), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

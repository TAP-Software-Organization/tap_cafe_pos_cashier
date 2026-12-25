import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/screens/stock/counts_history_sheet.dart';
import 'package:tap_console/screens/stock/receiving_sheet.dart';
import 'package:tap_console/screens/stock/stock_move_sheet.dart';
import 'package:tap_console/screens/stock/stocktake_sheet.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_form_screen.dart';
import 'package:tap_console/widgets/glass_section_scaffold.dart';

import '../preview/glass_stock_forms_preview_test.dart'
    show FormsStock, fillReceiving, fillStocktake, formBalances, formPlaces;
import '../support/sections_preview.dart';

/// Формы склада во весь экран в облике «Стекло»: раскладка в трёх окнах
/// кассы. Что формы считают и отправляют, держат receiving_sheet_test и
/// stocktake_sheet_test; здесь — что лист, плитки и возврат стоят на местах
/// и ничего не переполняется.

/// Открывает форму так же, как склад: поверх страницы, и запоминает, с чем
/// она закрылась.
Future<List<Object?>> _open(
  WidgetTester tester,
  Size size,
  WidgetBuilder form,
) async {
  final closed = <Object?>[];
  await pumpBare(
    tester,
    size: size,
    home: Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () async => closed.add(
            await showDsFullScreen<Object?>(context: context, builder: form),
          ),
          child: const Text('открыть'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('открыть'));
  await tester.pumpAndSettle();
  return closed;
}

GlassSectionAction _tile(WidgetTester tester, String label) =>
    tester.widget<GlassSectionAction>(
      find.ancestor(
        of: find.text(label),
        matching: find.byType(GlassSectionAction),
      ),
    );

void main() {
  for (final size in sectionSizes) {
    group(sizeTag(size), () {
      testWidgets('приход: лист в карточке, плитки справа, итог внизу', (
        tester,
      ) async {
        await _open(tester, size, (_) => ReceivingSheet(api: FormsStock()));
        expect(tester.takeException(), isNull);

        await fillReceiving(tester);
        expect(tester.takeException(), isNull);

        // Лист накладной — первая карточка, карточка строки с цифровой
        // панелью — вторая; плитки правее обеих.
        final card = tester.getRect(find.byType(GlassCard).last);
        var last = 0.0;
        for (final label in const [
          'Принять',
          'Печать накладной',
          'Прошлые приходы',
          'К складу',
        ]) {
          final rect = tester.getRect(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(GlassSectionAction),
            ),
          );
          expect(rect.left, greaterThan(card.right), reason: label);
          expect(rect.top, greaterThan(last), reason: label);
          expect(rect.bottom, lessThanOrEqualTo(size.height), reason: label);
          last = rect.top;
        }
        // Красное одно — «Принять».
        expect(_tile(tester, 'Принять').tone, GlassTileTone.primary);
        expect(
          tester
              .widgetList<GlassSectionAction>(find.byType(GlassSectionAction))
              .where((t) => t.tone == GlassTileTone.primary),
          hasLength(1),
        );
        expect(find.byType(GlassPrimaryButton), findsNothing);

        // Итог прижат к низу карточки строки и виден, сколько бы строк ни
        // было.
        final total = tester.getRect(find.text('Итого по накладной'));
        expect(total.bottom, lessThanOrEqualTo(card.bottom));
        expect(find.byType(GlassFormTotal), findsOneWidget);
        // Выбранный поставщик — чёрная таблетка, не красная кнопка.
        expect(
          tester
              .widget<GlassChoicePill>(
                find.ancestor(
                  of: find.text('Мясной двор'),
                  matching: find.byType(GlassChoicePill),
                ),
              )
              .selected,
          isTrue,
        );
      });

      testWidgets('приход: печатать нечего, пока ничего не набрано', (
        tester,
      ) async {
        await _open(tester, size, (_) => ReceivingSheet(api: FormsStock()));

        expect(_tile(tester, 'Печать накладной').onPressed, isNull);
        expect(_tile(tester, 'Принять').onPressed, isNotNull);
        expect(_tile(tester, 'Прошлые приходы').onPressed, isNotNull);

        await fillReceiving(tester);
        expect(_tile(tester, 'Печать накладной').onPressed, isNotNull);
      });

      testWidgets('приход: возврат есть слева вверху и плиткой внизу, '
          'оба закрывают без проведения', (tester) async {
        final closed = await _open(
          tester,
          size,
          (_) => ReceivingSheet(api: FormsStock()),
        );
        await tester.tap(find.text('К складу'));
        await tester.pumpAndSettle();
        expect(closed, [false]);
        expect(find.byType(ReceivingSheet), findsNothing);

        await tester.tap(find.text('открыть'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(GlassBackButton));
        await tester.pumpAndSettle();
        expect(closed, [false, false]);
      });

      for (final move in StockMove.values) {
        testWidgets('${move.name}: экраном — склад слева, форма и цифровая '
            'панель, красная плитка справа', (tester) async {
          final closed = await _open(
            tester,
            size,
            (_) => StockMoveSheet(
              api: FormsStock(),
              move: move,
              balances: formBalances,
              places: formPlaces,
            ),
          );
          expect(tester.takeException(), isNull);
          // Не боковая панель: свой экран с возвратом слева вверху.
          expect(find.byType(DsDrawerSheet), findsNothing);
          expect(find.byType(GlassBackButton), findsOneWidget);
          expect(find.byType(GlassNumpad), findsOneWidget);

          final post = move == StockMove.writeOff ? 'Списать' : 'Переместить';
          expect(_tile(tester, post).tone, GlassTileTone.primary);
          expect(
            tester
                .widgetList<GlassSectionAction>(find.byType(GlassSectionAction))
                .where((t) => t.tone == GlassTileTone.primary),
            hasLength(1),
          );

          // Выбранная позиция — чёрная строка слева; цифровая панель пишет
          // в «Сколько».
          await tester.tap(find.text('Баранина корейка'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            tester
                .widget<GlassMasterRow>(
                  find.widgetWithText(GlassMasterRow, 'Баранина корейка'),
                )
                .selected,
            isTrue,
          );
          await tester.tap(
            find.descendant(
              of: find.byType(GlassNumpad),
              matching: find.text('7'),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.widgetWithText(TextField, '7'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.tap(find.text('К складу'));
          await tester.pumpAndSettle();
          expect(closed, [false]);
        });
      }

      testWidgets('приход: цифровая панель пишет в выбранную ячейку', (
        tester,
      ) async {
        await _open(tester, size, (_) => ReceivingSheet(api: FormsStock()));
        await tester.tap(find.text('Говядина вырезка'));
        await tester.pumpAndSettle();

        Future<void> key(String label) async {
          await tester.tap(
            find.descendant(
              of: find.byType(GlassNumpad),
              matching: find.text(label),
            ),
          );
          await tester.pump();
        }

        await key('8');
        // В таблице — с единицей, в карточке строки — в поле.
        expect(find.text('8 кг'), findsOneWidget);
        // Касание ячейки цены переводит панель на неё.
        await tester.tap(find.byType(GlassFormCell).at(1));
        await tester.pump();
        await key('1');
        await key('0');
        await key('0');
        await tester.pumpAndSettle();
        expect(find.text('800.00 m'), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('пересчёт: плитки справа, расхождения внизу, причина '
          'чёрной таблеткой', (tester) async {
        final closed = await _open(
          tester,
          size,
          (_) => StocktakeSheet(api: FormsStock(), places: formPlaces),
        );
        expect(tester.takeException(), isNull);
        await fillStocktake(tester);
        expect(tester.takeException(), isNull);

        final card = tester.getRect(find.byType(GlassCard).last);
        for (final label in const [
          'Провести',
          'Печать ведомости',
          'Прошлые пересчёты',
          'К складу',
        ]) {
          final rect = tester.getRect(
            find.ancestor(
              of: find.text(label),
              matching: find.byType(GlassSectionAction),
            ),
          );
          expect(rect.left, greaterThan(card.right), reason: label);
          expect(rect.bottom, lessThanOrEqualTo(size.height), reason: label);
        }
        expect(_tile(tester, 'Провести').tone, GlassTileTone.primary);
        expect(find.text('Строк с расхождением'), findsOneWidget);
        expect(
          tester.widget<GlassFormTotal>(find.byType(GlassFormTotal)).value,
          '1',
        );

        // Причина расхождения: выбрали — чёрная, нажали ещё раз — снята.
        GlassChoicePill reason() => tester.widget<GlassChoicePill>(
          find.ancestor(
            of: find.text('Усушка'),
            matching: find.byType(GlassChoicePill),
          ),
        );
        expect(reason().selected, isFalse);
        await tester.ensureVisible(find.text('Усушка'));
        await tester.tap(find.text('Усушка'));
        await tester.pumpAndSettle();
        expect(reason().selected, isTrue);
        await tester.tap(find.text('Усушка'));
        await tester.pumpAndSettle();
        expect(reason().selected, isFalse);

        await tester.tap(find.text('К складу'));
        await tester.pumpAndSettle();
        expect(closed, [false]);
      });

      testWidgets('прошлые пересчёты открываются поверх и возвращают '
          'к пересчёту', (tester) async {
        await _open(
          tester,
          size,
          (_) => StocktakeSheet(api: FormsStock(), places: formPlaces),
        );
        await tester.tap(find.text('Прошлые пересчёты'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(CountsHistorySheet), findsOneWidget);

        await tester.tap(find.text('К пересчёту'));
        await tester.pumpAndSettle();
        expect(find.byType(CountsHistorySheet), findsNothing);
        expect(find.byType(StocktakeSheet), findsOneWidget);
      });
    });
  }
}

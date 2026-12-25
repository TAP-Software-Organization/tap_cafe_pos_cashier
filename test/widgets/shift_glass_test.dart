import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/shift/shift_event.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_text_field.dart';

import '../support/pay_glass_support.dart';
import '../support/shift_glass_support.dart';

/// Открытие и закрытие смены в «Стекле»: что уходит смене, не изменилось —
/// сумма из поля, заметка, итог терминала.

Finder _numKey(String label) =>
    find.descendant(of: find.byType(GlassNumpad), matching: find.text(label));

Future<void> _type(WidgetTester tester, String keys) async {
  for (final k in keys.split('')) {
    await tester.tap(_numKey(k));
  }
  await tester.pumpAndSettle();
}

void main() {
  for (final size in glassSizes) {
    testWidgets('оба диалога помещаются в ${sizeTag(size)}', (tester) async {
      await pumpShiftDialogs(tester, size, shift: shiftWithDrawer());

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Наличные на открытие'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('close'));
      await tester.pumpAndSettle();
      expect(find.text('Ожидается в кассе'), findsOneWidget);
      expect(find.text('Ожидается по терминалу'), findsOneWidget);
      // Раскрытая расшифровка — самый высокий случай.
      await tester.tap(find.text('Ожидается в кассе'));
      await tester.pumpAndSettle();
      expect(find.text('Изъятия'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  group('открыть смену', () {
    testWidgets('сумма с панели уходит смене; ноль заменяется первой цифрой', (
      tester,
    ) async {
      final bloc = await pumpShiftDialogs(tester, glassWide);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await _type(tester, '1380.5');
      await tester.tap(find.text('Открыть смену').last);
      await tester.pumpAndSettle();

      final event = bloc.events.single as ShiftOpen;
      expect(event.openingCash, 1380.5);
      expect(find.byType(GlassNumpad), findsNothing);
    });

    testWidgets('ничего не набрали — открывается с нулём, как раньше', (
      tester,
    ) async {
      final bloc = await pumpShiftDialogs(tester, glassWide);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Открыть смену').last);
      await tester.pumpAndSettle();
      expect((bloc.events.single as ShiftOpen).openingCash, 0);
    });

    testWidgets('с настоящей клавиатуры — то же поле', (tester) async {
      final bloc = await pumpShiftDialogs(tester, glassWide);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '250');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Открыть смену').last);
      await tester.pumpAndSettle();
      expect((bloc.events.single as ShiftOpen).openingCash, 250);
    });

    testWidgets('«Отмена» ничего не открывает', (tester) async {
      final bloc = await pumpShiftDialogs(tester, glassWide);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await _type(tester, '500');
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(bloc.events, isEmpty);
    });

    testWidgets('пока смена сохраняется, кнопка не срабатывает', (
      tester,
    ) async {
      final bloc = await pumpShiftDialogs(tester, glassWide, saving: true);
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Открыть смену').last, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(bloc.events, isEmpty);
      expect(find.byType(GlassNumpad), findsOneWidget);
    });
  });

  group('закрыть смену', () {
    testWidgets('наличные, итог терминала и заметка уходят смене', (
      tester,
    ) async {
      final bloc = await pumpShiftDialogs(
        tester,
        glassWide,
        shift: shiftWithDrawer(),
      );
      await tester.tap(find.text('close'));
      await tester.pumpAndSettle();

      await _type(tester, '5360');
      expect(find.text('Недостача -20.00 m'), findsOneWidget);

      // Касание поля терминала переводит панель на него.
      await tester.tap(find.byKey(const ValueKey('counted-card')));
      await tester.pumpAndSettle();
      await _type(tester, '4730');
      expect(find.text('Сходится'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'Мелочь ушла');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Закрыть смену').last);
      await tester.pumpAndSettle();

      final event = bloc.events.single as ShiftClose;
      expect(event.closingCash, 5360);
      expect(event.countedCard, 4730);
      expect(event.notes, 'Мелочь ушла');
    });

    testWidgets('терминал не набрали — его итог не уходит', (tester) async {
      final bloc = await pumpShiftDialogs(
        tester,
        glassWide,
        shift: shiftWithDrawer(),
      );
      await tester.tap(find.text('close'));
      await tester.pumpAndSettle();
      await _type(tester, '5380');
      await tester.tap(find.text('Закрыть смену').last);
      await tester.pumpAndSettle();

      final event = bloc.events.single as ShiftClose;
      expect(event.closingCash, 5380);
      expect(event.countedCard, isNull);
      expect(event.notes, isNull);
    });

    testWidgets('старый бокс: сверки нет, поле наличных есть', (tester) async {
      final bloc = await pumpShiftDialogs(
        tester,
        glassWide,
        shift: shiftOfOldBox(),
      );
      await tester.tap(find.text('close'));
      await tester.pumpAndSettle();

      expect(find.text('Наличные на закрытие'), findsOneWidget);
      expect(find.text('Ожидается в кассе'), findsNothing);
      expect(find.byKey(const ValueKey('counted-card')), findsNothing);

      await _type(tester, '700');
      await tester.tap(find.text('Закрыть смену').last);
      await tester.pumpAndSettle();
      expect((bloc.events.single as ShiftClose).closingCash, 700);
    });

    testWidgets('заметку набирают своей клавиатурой', (tester) async {
      final bloc = await pumpShiftDialogs(
        tester,
        glassWide,
        shift: shiftWithDrawer(card: false),
      );
      addTearDown(GlassKeyboardController.instance.hide);
      await tester.tap(find.text('close'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(GlassTextField).last);
      await tester.pumpAndSettle();
      expect(find.byType(GlassKeyboard), findsOneWidget);
      final key = find
          .descendant(of: find.byType(GlassKeyboard), matching: find.text('ф'))
          .last;
      await tester.tap(key);
      await tester.tap(find.text('Готово'));
      await tester.pumpAndSettle();
      expect(find.byType(GlassKeyboard), findsNothing);

      await tester.tap(find.text('Закрыть смену').last);
      await tester.pumpAndSettle();
      expect((bloc.events.single as ShiftClose).notes, 'ф');
    });
  });

  testWidgets('закрыть смену: сверка пришла во время набора — поле наличных '
      'то же, фокус и набранное на месте', (tester) async {
    final api = SlowShiftApi();
    await pumpShiftDialogs(tester, glassWide, api: api);
    await tester.tap(find.text('close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // Сверки ещё нет: одно поле наличных. Кассир уже печатает в нём.
    expect(find.byKey(const ValueKey('cash-difference')), findsNothing);
    final cash = find.byType(TextField).first;
    await tester.enterText(cash, '53');
    await tester.pump();
    final stateBefore = tester.state(find.byType(GlassTextField).first);
    final focusBefore = FocusManager.instance.primaryFocus;
    expect(
      focusBefore?.context?.findAncestorWidgetOfExactType<EditableText>(),
      isNotNull,
    );

    api.answer.complete(shiftWithDrawer());
    await tester.pumpAndSettle();
    // Сверка встала вокруг поля, а поле не пересоздано.
    expect(find.byKey(const ValueKey('cash-difference')), findsOneWidget);
    expect(
      identical(tester.state(find.byType(GlassTextField).first), stateBefore),
      isTrue,
    );
    expect(identical(FocusManager.instance.primaryFocus, focusBefore), isTrue);
    expect(focusBefore!.hasFocus, isTrue);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      '53',
    );
    // И набор продолжается с того же места.
    tester.testTextInput.enterText('536');
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      '536',
    );
  });

  testWidgets('настоящая клавиатура после касания поля пишет как панель: '
      'открытие и закрытие смены', (tester) async {
    addTearDown(GlassKeyboardController.instance.hide);
    final bloc = await pumpShiftDialogs(
      tester,
      glassWide,
      shift: shiftWithDrawer(),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(GlassTextField).first);
    await tester.pumpAndSettle();
    expect(GlassKeyboardController.instance.isShown, isFalse);
    // Подставленный ноль первая цифра заменяет — как на панели.
    for (final d in ['2', '5', '0']) {
      await tester.sendKeyEvent(
        LogicalKeyboardKey(0x30 + int.parse(d)),
        character: d,
      );
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Открыть смену').last);
    await tester.pumpAndSettle();
    expect((bloc.events.single as ShiftOpen).openingCash, 250);
    bloc.events.clear();

    await tester.tap(find.text('close'));
    await tester.pumpAndSettle();
    // Итог терминала: коснулись его поля — клавиатура пишет туда.
    await tester.tap(find.byKey(const ValueKey('counted-card')));
    await tester.pumpAndSettle();
    for (final d in ['4', '7', '3', '0']) {
      await tester.sendKeyEvent(
        LogicalKeyboardKey(0x30 + int.parse(d)),
        character: d,
      );
    }
    await tester.tap(find.byType(GlassTextField).first);
    await tester.pumpAndSettle();
    for (final d in ['5', '3', '6', '0']) {
      await tester.sendKeyEvent(
        LogicalKeyboardKey(0x30 + int.parse(d)),
        character: d,
      );
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Закрыть смену').last);
    await tester.pumpAndSettle();
    final close = bloc.events.single as ShiftClose;
    expect(close.closingCash, 536);
    expect(close.countedCard, 4730);
  });
}

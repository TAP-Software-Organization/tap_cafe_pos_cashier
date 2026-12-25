// Пункт 4 сведения не закончен: окно подтверждения ещё прежнее, эти проверки
// написаны под новый вид. Снять @Skip вместе с правкой confirm_dialog.dart.
@Skip('окно подтверждения ещё не переложено в «Стекло» (сведение, пункт 4)')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/tokens.dart';
import 'package:tap_console/widgets/confirm_dialog.dart';

import '../support/pay_glass_support.dart';

/// Общее окно подтверждения в «Стекле»: карточка, заголовок, текст и две
/// кнопки-таблетки. Подпись функции и результат прежние: `true` — да,
/// `false` — нет, `null` — закрыли мимо.

const _card = ValueKey('confirm-dialog-card');
const _yes = ValueKey('confirm-dialog-confirm');
const _no = ValueKey('confirm-dialog-cancel');

class _Asked {
  bool? result;
  bool answered = false;
  int confirmed = 0;
}

Future<_Asked> _open(
  WidgetTester tester,
  Size size, {
  bool destructive = false,
  String title = 'Убрать правило?',
  String message = 'Правило «Вечер» перестанет действовать.',
  String? confirmLabel = 'Убрать',
  String? cancelLabel = 'Отмена',
}) async {
  final asked = _Asked();
  await setGlassSize(tester, size);
  await tester.pumpWidget(
    glassApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              asked.result = await showConfirmDialog(
                context: context,
                title: title,
                message: message,
                confirmLabel: confirmLabel,
                cancelLabel: cancelLabel,
                confirmIsDestructive: destructive,
                onConfirm: () => asked.confirmed++,
              );
              asked.answered = true;
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return asked;
}

Color _fill(WidgetTester tester, Key key) => tester
    .widget<Material>(
      find.descendant(of: find.byKey(key), matching: find.byType(Material)),
    )
    .color!;

Color _ink(WidgetTester tester, Key key) => tester
    .widget<Text>(
      find.descendant(of: find.byKey(key), matching: find.byType(Text)),
    )
    .style!
    .color!;

void main() {
  for (final size in glassSizes) {
    testWidgets('помещается в ${sizeTag(size)}, даже с длинным текстом', (
      tester,
    ) async {
      await _open(
        tester,
        size,
        destructive: true,
        title: 'Снять со счёта плату за обслуживание и плату за бронь?',
        message:
            'Гость уже получил напечатанный счёт. После снятия счёт придётся '
                'напечатать заново, а кухня увидит изменение сразу. ' *
            3,
        confirmLabel: 'Снять плату за обслуживание со счёта',
        cancelLabel: 'Оставить как есть и вернуться к заказу',
      );
      expect(tester.takeException(), isNull);
      final card = tester.getRect(find.byKey(_card));
      expect(card.left, greaterThanOrEqualTo(0));
      expect(card.right, lessThanOrEqualTo(size.width));
      expect(card.top, greaterThanOrEqualTo(0));
      expect(card.bottom, lessThanOrEqualTo(size.height));
    });
  }

  testWidgets('вид «Стекла»: карточка 30, заголовок 21/800, текст 15/600, '
      'без круга со значком', (tester) async {
    await _open(tester, glassWide);

    final card = tester.widget<Material>(find.byKey(_card));
    expect(card.color, AppColors.solid);
    expect(
      (card.shape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(AppRadius.card),
    );

    final title = tester.widget<Text>(find.text('Убрать правило?'));
    expect(title.style!.fontSize, 21);
    expect(title.style!.fontWeight, FontWeight.w800);
    expect(title.style!.color, AppColors.ink);

    final message = tester.widget<Text>(
      find.text('Правило «Вечер» перестанет действовать.'),
    );
    expect(message.style!.fontSize, 15);
    expect(message.style!.fontWeight, FontWeight.w600);
    expect(message.style!.color, AppColors.ink2);

    // Прежнего круга со значком нет.
    expect(
      find.descendant(of: find.byKey(_card), matching: find.byType(Icon)),
      findsNothing,
    );

    // Кнопки — таблетки одной высоты, в один ряд.
    final yes = tester.getRect(find.byKey(_yes));
    final no = tester.getRect(find.byKey(_no));
    expect(yes.height, AppLayout.control);
    expect(no.height, AppLayout.control);
    expect(yes.top, no.top);
    expect(no.right, lessThan(yes.left));
  });

  testWidgets('главное действие — чёрная таблетка', (tester) async {
    await _open(tester, glassWide);
    expect(_fill(tester, _yes), AppColors.selected);
    expect(_ink(tester, _yes), AppColors.onSelected);
    expect(_ink(tester, _no), AppColors.ink);
  });

  testWidgets('опасное действие — красный текст на светлом', (tester) async {
    await _open(tester, glassWide, destructive: true);
    expect(_fill(tester, _yes), AppColors.soft);
    expect(_ink(tester, _yes), AppColors.tintInk);
    // Красной заливки нет: красная кнопка на кассе одна — главная.
    expect(_fill(tester, _no), AppColors.soft);
    expect(_ink(tester, _no), AppColors.ink);
  });

  testWidgets('«да» возвращает true и зовёт onConfirm', (tester) async {
    final asked = await _open(tester, glassWide, destructive: true);
    await tester.tap(find.byKey(_yes));
    await tester.pumpAndSettle();
    expect(asked.result, isTrue);
    expect(asked.confirmed, 1);
    expect(find.byKey(_card), findsNothing);
  });

  testWidgets('«нет» возвращает false и onConfirm не зовёт', (tester) async {
    final asked = await _open(tester, glassWide);
    await tester.tap(find.byKey(_no));
    await tester.pumpAndSettle();
    expect(asked.result, isFalse);
    expect(asked.confirmed, 0);
  });

  testWidgets('касание мимо закрывает без ответа (null), как раньше', (
    tester,
  ) async {
    final asked = await _open(tester, glassWide);
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(asked.answered, isTrue);
    expect(asked.result, isNull);
    expect(asked.confirmed, 0);
  });

  testWidgets('подписи по умолчанию прежние', (tester) async {
    await _open(tester, glassWide, confirmLabel: null, cancelLabel: null);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });
}

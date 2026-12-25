import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/setup_status.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_text_field.dart';

import '../support/login_glass_support.dart';
import '../support/pay_glass_support.dart';

/// Вход в «Стекле»: одна цифровая панель на телефон и PIN. Что уходит на
/// сервер — в `login_screen_test.dart`, тот не менялся.

Future<void> _digits(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(find.widgetWithText(InkWell, d).first);
    await tester.pump();
  }
}

String _phoneText(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField).first).controller!.text;

void main() {
  for (final size in glassSizes) {
    testWidgets('первый запуск помещается в ${sizeTag(size)}', (tester) async {
      await pumpFirstRun(tester, size);
      expect(tester.takeException(), isNull);
      // Та же стеклянная карточка, что у входа; красная кнопка одна.
      expect(find.byType(GlassCard), findsOneWidget);
      expect(find.byType(GlassPrimaryButton), findsOneWidget);
      expect(find.textContaining('записей: 12'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('setup-understood')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in glassSizes) {
    testWidgets('помещается в ${sizeTag(size)}: PIN, пароль, стоп-плашка', (
      tester,
    ) async {
      await pumpLogin(
        tester,
        size,
        status: const SetupStatus(
          provisioned: true,
          branchName: 'Main Branch',
          suspended: 'Another device is registered for this branch',
          handoverNeedsManager: true,
        ),
      );
      expect(find.text('Касса не синхронизируется с сервером'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Войти')); // телефон пуст — подсказка
      await tester.pumpAndSettle();
      await tester.tap(find.text('Войти по паролю'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('панель набирает телефон, а потом сама переходит на PIN', (
    tester,
  ) async {
    final auth = await pumpLogin(tester, glassWide);

    await _digits(tester, '65123456');
    expect(_phoneText(tester), '65 123456');

    // Номер полный — следующие цифры идут в PIN, а не в телефон.
    await _digits(tester, '1234');
    expect(_phoneText(tester), '65 123456');

    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();
    expect(auth.phone, '+99365123456');
    expect(auth.credential, '1234');
    expect(auth.method, LoginMethod.pin);
  });

  testWidgets('касание поля телефона возвращает панель к нему', (tester) async {
    final auth = await pumpLogin(tester, glassWide);
    await _digits(tester, '65123456');
    await _digits(tester, '12');

    await tester.tap(find.byType(GlassTextField).first);
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Удалить цифру'));
    await tester.pump();
    expect(_phoneText(tester), '65 12345');
    await _digits(tester, '7');
    expect(_phoneText(tester), '65 123457');

    // PIN, набранный раньше, никуда не делся; панель снова на нём.
    await _digits(tester, '34');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();
    expect(auth.phone, '+99365123457');
    expect(auth.credential, '1234');
  });

  testWidgets('«стереть всё» чистит то поле, в которое пишет панель', (
    tester,
  ) async {
    await pumpLogin(tester, glassWide);
    await _digits(tester, '6512');
    await tester.tap(find.bySemanticsLabel('Стереть'));
    await tester.pump();
    expect(_phoneText(tester), '');
  });

  testWidgets('пароль набирают своей клавиатурой, телефон — панелью', (
    tester,
  ) async {
    final auth = await pumpLogin(tester, glassWide);
    addTearDown(GlassKeyboardController.instance.hide);
    await tester.tap(find.text('Войти по паролю'));
    await tester.pumpAndSettle();
    await _digits(tester, '65123456');

    await tester.tap(find.byType(GlassTextField).last);
    await tester.pumpAndSettle();
    expect(find.byType(GlassKeyboard), findsOneWidget);
    Finder key(String ch) => find
        .descendant(of: find.byType(GlassKeyboard), matching: find.text(ch))
        .last;
    await tester.tap(key('1'));
    await tester.tap(key('2'));
    // «Готово» отправляет форму, как Enter.
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();

    expect(auth.phone, '+99365123456');
    expect(auth.credential, '12');
    expect(auth.method, LoginMethod.password);
  });
}

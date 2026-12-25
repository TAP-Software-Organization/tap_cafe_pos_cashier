import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/theme/app_theme.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_text_field.dart';
import 'package:windows_osk_guard/windows_osk_guard.dart';

/// Поле со своей экранной клавиатурой: палец открывает `GlassKeyboard`, а
/// мышь и настоящая клавиатура работают как в обычном поле.

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(1366, 768),
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  addTearDown(GlassKeyboardController.instance.hide);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(width: 360, child: child),
          ),
        ),
      ),
    ),
  );
}

/// Клавиша клавиатуры с такой буквой (а не та же буква в её строке ввода).
Finder _key(String ch) => find
    .descendant(of: find.byType(GlassKeyboard), matching: find.text(ch))
    .last;

/// Что сторож системной клавиатуры решил бы про касание в этой точке.
bool _guardSeesText(WidgetTester tester, Offset at) {
  final result = tester.hitTestOnBinding(at);
  var editable = false;
  final types = <String>{};
  for (final entry in result.path) {
    final target = entry.target;
    if (target is RenderEditable) editable = true;
    if (target is RenderObject) {
      final creator = target.debugCreator;
      if (creator is DebugCreator) {
        types.add(creator.element.widget.runtimeType.toString());
        creator.element.visitAncestorElements((parent) {
          types.add(parent.widget.runtimeType.toString());
          return true;
        });
      }
    }
  }
  return tapLandedOnText(
    hitTestEditable: editable,
    widgetTypes: types.toList(),
  );
}

void main() {
  group('касание пальцем', () {
    testWidgets('показывает свою клавиатуру и не ставит фокус', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      await _pump(tester, GlassTextField(label: 'Имя гостя', controller: c));

      expect(find.byType(GlassKeyboard), findsNothing);
      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();

      expect(find.byType(GlassKeyboard), findsOneWidget);
      expect(GlassKeyboardController.instance.isShown, isTrue);
      // Фокуса нет — значит, системной клавиатуре не с чего появляться.
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.focusNode!.hasFocus, isFalse);
      // В строке клавиатуры написано, что вводим.
      expect(
        find.descendant(
          of: find.byType(GlassKeyboard),
          matching: find.text('Имя гостя'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('сторож системной клавиатуры не считает его касанием текста', (
      tester,
    ) async {
      final c = TextEditingController(text: 'Айна');
      addTearDown(c.dispose);
      await _pump(tester, GlassTextField(label: 'Имя', controller: c));

      final at = tester.getCenter(find.byType(TextField));
      expect(_guardSeesText(tester, at), isFalse);

      // И обычное поле для сравнения: его сторож узнаёт.
      await _pump(tester, TextField(controller: c));
      expect(
        _guardSeesText(tester, tester.getCenter(find.byType(TextField))),
        isTrue,
      );
    });

    testWidgets('клавиши пишут в контроллер и зовут onChanged', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      final seen = <String>[];
      await _pump(
        tester,
        GlassTextField(label: 'Имя', controller: c, onChanged: seen.add),
      );
      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();

      await tester.tap(_key('ш'));
      await tester.tap(_key('а'));
      await tester.pump();
      expect(c.text, 'ша');
      expect(seen, ['ш', 'ша']);

      await tester.tap(find.bySemanticsLabel('Стереть'));
      await tester.pump();
      expect(c.text, 'ш');
      expect(seen.last, 'ш');
    });

    testWidgets('первая буква имени заглавная', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      await _pump(
        tester,
        GlassTextField(label: 'Имя', controller: c, capitalizeFirst: true),
      );
      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();

      await tester.tap(_key('А'));
      await tester.pump();
      await tester.tap(_key('й'));
      await tester.pump();
      expect(c.text, 'Ай');
    });

    testWidgets('форматтеры и длина действуют и на свою клавиатуру', (
      tester,
    ) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      final seen = <String>[];
      await _pump(
        tester,
        GlassTextField(
          label: 'Код',
          controller: c,
          keyboard: GlassFieldKeyboard.text,
          maxLength: 3,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: seen.add,
        ),
      );
      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();

      await tester.tap(_key('ф')); // буква — не пройдёт
      await tester.tap(_key('1'));
      await tester.tap(_key('2'));
      await tester.tap(_key('3'));
      await tester.tap(_key('4')); // четвёртая — не поместится
      await tester.pump();
      expect(c.text, '123');
      expect(seen, ['1', '12', '123']);
    });

    testWidgets('«Готово» отдаёт текст и убирает клавиатуру', (tester) async {
      final c = TextEditingController(text: 'плов');
      addTearDown(c.dispose);
      String? submitted;
      await _pump(
        tester,
        GlassTextField(
          label: 'Поиск',
          controller: c,
          onSubmitted: (v) => submitted = v,
        ),
      );
      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Готово'));
      await tester.pumpAndSettle();
      expect(submitted, 'плов');
      expect(find.byType(GlassKeyboard), findsNothing);
      expect(GlassKeyboardController.instance.height, 0);
    });

    testWidgets('«Скрыть» и касание мимо убирают клавиатуру', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      await _pump(tester, GlassTextField(label: 'Имя', controller: c));

      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Скрыть клавиатуру'));
      await tester.pumpAndSettle();
      expect(find.byType(GlassKeyboard), findsNothing);

      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();
      expect(find.byType(GlassKeyboard), findsOneWidget);
      await tester.tapAt(const Offset(900, 60));
      await tester.pumpAndSettle();
      expect(find.byType(GlassKeyboard), findsNothing);
    });

    testWidgets('второе поле забирает клавиатуру себе', (tester) async {
      final a = TextEditingController();
      final b = TextEditingController();
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      await _pump(
        tester,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassTextField(key: const Key('a'), label: 'Имя', controller: a),
            const SizedBox(height: 12),
            GlassTextField(key: const Key('b'), label: 'Адрес', controller: b),
          ],
        ),
      );

      await tester.tap(find.byKey(const Key('a')));
      await tester.pumpAndSettle();
      await tester.tap(_key('ф'));
      await tester.tap(find.byKey(const Key('b')));
      await tester.pumpAndSettle();
      expect(find.byType(GlassKeyboard), findsOneWidget);
      await tester.tap(_key('ы'));
      await tester.pump();

      expect(a.text, 'ф');
      expect(b.text, 'ы');
    });

    testWidgets('клавиатура уходит вместе с полем', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      await _pump(tester, GlassTextField(label: 'Имя', controller: c));
      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();
      expect(find.byType(GlassKeyboard), findsOneWidget);

      await _pump(tester, const Text('другой экран'));
      await tester.pumpAndSettle();
      expect(find.byType(GlassKeyboard), findsNothing);
      expect(GlassKeyboardController.instance.isShown, isFalse);
    });

    testWidgets('выключенное поле клавиатуру не открывает', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      await _pump(
        tester,
        GlassTextField(label: 'Имя', controller: c, enabled: false),
      );
      await tester.tap(find.byType(GlassTextField), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(GlassKeyboard), findsNothing);
    });

    testWidgets('пароль: строки с набранным у клавиатуры нет', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      await _pump(
        tester,
        GlassTextField(label: 'Пароль', controller: c, obscureText: true),
      );
      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();

      expect(
        tester.widget<GlassKeyboard>(find.byType(GlassKeyboard)).showField,
        isFalse,
      );
      await tester.tap(_key('ф'));
      await tester.pump();
      expect(c.text, 'ф');
      expect(
        find.descendant(
          of: find.byType(GlassKeyboard),
          matching: find.text('ф'),
        ),
        findsOneWidget, // только сама клавиша
      );
    });
  });

  group('цифровое поле', () {
    testWidgets('открывает цифровую панель, а не буквы', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      final seen = <String>[];
      await _pump(
        tester,
        GlassTextField(
          label: 'Телефон',
          controller: c,
          keyboardType: TextInputType.phone,
          onChanged: seen.add,
        ),
      );
      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();

      expect(find.byType(GlassKeyboard), findsNothing);
      expect(find.byType(GlassNumpad), findsOneWidget);

      final pad = find.byType(GlassNumpad);
      await tester.tap(find.descendant(of: pad, matching: find.text('6')));
      await tester.tap(find.descendant(of: pad, matching: find.text('5')));
      await tester.pump();
      expect(c.text, '65');
      expect(seen, ['6', '65']);

      await tester.tap(find.bySemanticsLabel('Стереть'));
      await tester.pump();
      expect(c.text, '6');

      await tester.tap(find.text('Готово'));
      await tester.pumpAndSettle();
      expect(find.byType(GlassNumpad), findsNothing);
    });

    testWidgets('у суммы с копейками есть точка', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      await _pump(
        tester,
        GlassTextField(
          label: 'Сумма',
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
      );
      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();

      final pad = find.byType(GlassNumpad);
      await tester.tap(find.descendant(of: pad, matching: find.text('1')));
      await tester.tap(find.descendant(of: pad, matching: find.text('.')));
      await tester.tap(find.descendant(of: pad, matching: find.text('5')));
      await tester.pump();
      expect(c.text, '1.5');
    });
  });

  group('мышь и настоящая клавиатура', () {
    testWidgets('набор с клавиатуры работает как в обычном поле', (
      tester,
    ) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      final seen = <String>[];
      await _pump(
        tester,
        GlassTextField(label: 'Имя', controller: c, onChanged: seen.add),
      );

      await tester.enterText(find.byType(TextField), 'Мерген');
      await tester.pump();
      expect(c.text, 'Мерген');
      expect(seen, ['Мерген']);
      expect(find.byType(GlassKeyboard), findsNothing);
    });

    testWidgets('щелчок мышью ставит фокус и клавиатуру не показывает', (
      tester,
    ) async {
      final c = TextEditingController(text: 'Айна');
      addTearDown(c.dispose);
      await _pump(tester, GlassTextField(label: 'Имя', controller: c));

      final at = tester.getCenter(find.byType(TextField));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: at);
      await mouse.moveTo(at);
      await tester.pump();
      // Под наведённой мышью поле настоящее: сторож видит текст и сам
      // решает, что мыши клавиатура не нужна.
      expect(_guardSeesText(tester, at), isTrue);

      await mouse.down(at);
      await mouse.up();
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.focusNode!.hasFocus, isTrue);
      expect(find.byType(GlassKeyboard), findsNothing);
    });

    testWidgets('keyboardOnMouse показывает клавиатуру и по щелчку', (
      tester,
    ) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      await _pump(
        tester,
        GlassTextField(label: 'Имя', controller: c, keyboardOnMouse: true),
      );

      final at = tester.getCenter(find.byType(TextField));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: at);
      await mouse.moveTo(at);
      await tester.pump();
      await mouse.down(at);
      await mouse.up();
      await tester.pumpAndSettle();

      expect(find.byType(GlassKeyboard), findsOneWidget);
    });

    testWidgets(
      'коснулись пальцем, печатают на подключённой клавиатуре — текст в поле',
      (tester) async {
        final c = TextEditingController();
        addTearDown(c.dispose);
        final seen = <String>[];
        String? submitted;
        await _pump(
          tester,
          GlassTextField(
            label: 'Имя',
            controller: c,
            onChanged: seen.add,
            onSubmitted: (v) => submitted = v,
          ),
        );
        await tester.tap(find.byType(GlassTextField));
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.keyA, character: 'a');
        await tester.sendKeyEvent(LogicalKeyboardKey.keyB, character: 'b');
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();
        expect(c.text, 'a');
        expect(seen, ['a', 'ab', 'a']);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(submitted, 'a');
        expect(find.byType(GlassKeyboard), findsNothing);
      },
    );

    testWidgets('Escape убирает свою клавиатуру', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      await _pump(tester, GlassTextField(label: 'Имя', controller: c));
      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(GlassKeyboard), findsNothing);
    });
  });

  group('поиск', () {
    testWidgets('крестик стирает и сообщает экрану', (tester) async {
      final c = TextEditingController(text: 'шаш');
      addTearDown(c.dispose);
      final seen = <String>[];
      await _pump(
        tester,
        GlassTextField.search(
          controller: c,
          hintText: 'Найти блюдо',
          onChanged: seen.add,
        ),
      );
      expect(find.byIcon(Icons.search), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      expect(c.text, isEmpty);
      expect(seen, ['']);
      expect(find.byIcon(Icons.close), findsNothing);
      // Крестик — не поле: клавиатуру он не открывает.
      expect(find.byType(GlassKeyboard), findsNothing);
    });
  });

  group('в форме', () {
    testWidgets('validator работает как у TextFormField', (tester) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      final form = GlobalKey<FormState>();
      await _pump(
        tester,
        Form(
          key: form,
          child: GlassTextField(
            label: 'Название',
            controller: c,
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Нужно название' : null,
          ),
        ),
      );
      expect(find.text('Нужно название'), findsNothing);

      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Нужно название'), findsOneWidget);

      // Набрали своей клавиатурой — проверка видит новый текст.
      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();
      await tester.tap(_key('ф'));
      await tester.pump();
      expect(form.currentState!.validate(), isTrue);
      await tester.pump();
      expect(find.text('Нужно название'), findsNothing);
    });

    testWidgets('явный errorText важнее проверки', (tester) async {
      final c = TextEditingController(text: 'x');
      addTearDown(c.dispose);
      await _pump(
        tester,
        Form(
          child: GlassTextField(
            label: 'Название',
            controller: c,
            errorText: 'Занято',
            validator: (_) => null,
          ),
        ),
      );
      expect(find.text('Занято'), findsOneWidget);
    });
  });

  group('место под клавиатуру', () {
    testWidgets('GlassKeyboardAvoider отдаёт её высоту как viewInsets', (
      tester,
    ) async {
      final c = TextEditingController();
      addTearDown(c.dispose);
      double? inset;
      await _pump(
        tester,
        GlassKeyboardAvoider(
          child: Builder(
            builder: (context) {
              inset = MediaQuery.viewInsetsOf(context).bottom;
              return GlassTextField(label: 'Имя', controller: c);
            },
          ),
        ),
      );
      expect(inset, 0);

      await tester.tap(find.byType(GlassTextField));
      await tester.pumpAndSettle();
      expect(inset, GlassKeyboardController.instance.height);
      expect(inset, greaterThan(300));

      GlassKeyboardController.instance.hide();
      await tester.pumpAndSettle();
      expect(inset, 0);
    });

    for (final size in const [
      Size(1366, 768),
      Size(1138, 710),
      Size(1024, 768),
    ]) {
      testWidgets('клавиатура и панель входят в ${size.width.toInt()}', (
        tester,
      ) async {
        final a = TextEditingController(text: 'Aýgül Annaýewa');
        final b = TextEditingController(text: '65123456');
        addTearDown(a.dispose);
        addTearDown(b.dispose);
        await _pump(
          tester,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassTextField(key: const Key('a'), label: 'Имя', controller: a),
              GlassTextField(
                key: const Key('b'),
                label: 'Телефон',
                controller: b,
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
          size: size,
        );
        await tester.tap(find.byKey(const Key('a')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final kb = tester.getRect(find.byType(GlassKeyboard));
        expect(kb.bottom, lessThanOrEqualTo(size.height));
        expect(kb.right, lessThanOrEqualTo(size.width));

        await tester.tap(find.byKey(const Key('b')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final pad = tester.getRect(find.byType(GlassNumpad));
        expect(pad.bottom, lessThanOrEqualTo(size.height));
      });
    }
  });
}

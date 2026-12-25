import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/theme/app_theme.dart';
import 'package:tap_console/utils/glass_prefs.dart';
import 'package:tap_console/widgets/ds/ds.dart';

import '../support/glass_gallery.dart';

/// Своя экранная клавиатура кассы: три раскладки, ввод на место курсора,
/// стирание, заглавные. Системная клавиатура Windows на кассе не вызывается,
/// так что эта — единственный способ набрать текст.

const _labels = GlassKeyboardLabels(
  done: 'Готово',
  space: 'Пробел',
  clearAll: 'Стереть всё',
  hide: 'Скрыть клавиатуру',
  shift: 'Заглавные',
  backspace: 'Стереть',
  switchLanguage: 'Сменить язык',
  cursorLeft: 'Курсор влево',
  cursorRight: 'Курсор вправо',
);

Future<TextEditingController> _pump(
  WidgetTester tester, {
  String text = '',
  Size size = const Size(1366, 768),
  GlassKeyboardLayout layout = GlassKeyboardLayout.ru,
  List<GlassKeyboardLayout> layouts = GlassKeyboardLayout.values,
  bool capitalizeFirst = false,
  int? maxLength,
  VoidCallback? onDone,
  VoidCallback? onHide,
  ValueChanged<String>? onChanged,
  ValueChanged<GlassKeyboardLayout>? onLayoutChanged,
  bool showField = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final controller = TextEditingController(text: text);
  addTearDown(controller.dispose);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: GlassBackground(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: GlassKeyboard(
                controller: controller,
                label: 'Найти блюдо',
                labels: _labels,
                initialLayout: layout,
                layouts: layouts,
                capitalizeFirst: capitalizeFirst,
                maxLength: maxLength,
                onDone: onDone,
                onHide: onHide,
                onChanged: onChanged,
                onLayoutChanged: onLayoutChanged,
                showField: showField,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return controller;
}

/// Клавиша с буквой или знаком. Сама буква может стоять ещё и в поле над
/// клавишами, поэтому ищем ту, что лежит на клавише.
Finder _key(String label) =>
    find.descendant(of: find.byType(GlassSurface), matching: find.text(label));

Future<void> _type(WidgetTester tester, List<String> keys) async {
  for (final k in keys) {
    await tester.tap(_key(k).last);
    await tester.pump();
  }
}

Finder _service(String semanticsLabel) => find.bySemanticsLabel(semanticsLabel);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    GlassPrefs.instance.resetForTest();
  });

  group('раскладки', () {
    for (final size in const [Size(1366, 768), Size(1024, 768)]) {
      for (final layout in GlassKeyboardLayout.values) {
        testWidgets('${layout.name} помещается на ${size.width.toInt()}×'
            '${size.height.toInt()}', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                backgroundColor: Colors.transparent,
                body: GlassBackground(
                  child: GlassKeyboardGallery(layout: layout),
                ),
              ),
            ),
          );
          await tester.pump();

          expect(tester.takeException(), isNull);
          expect(
            tester.getSize(find.byType(GlassKeyboard)).height,
            GlassKeyboard.heightWithField,
          );
          // Клавиша — 52 px.
          expect(
            tester
                .getSize(
                  find
                      .ancestor(
                        of: _key('1'),
                        matching: find.byType(GlassSurface),
                      )
                      .first,
                )
                .height,
            52,
          );
        });
      }
    }

    testWidgets('без поля клавиатура ниже на его высоту', (tester) async {
      await _pump(tester, showField: false);
      expect(
        tester.getSize(find.byType(GlassKeyboard)).height,
        GlassKeyboard.heightKeysOnly,
      );
      expect(find.text('Найти блюдо'), findsNothing);
    });

    testWidgets('в каждой раскладке свои буквы, туркменские — все восемь', (
      tester,
    ) async {
      await _pump(tester, layout: GlassKeyboardLayout.tm);
      for (final ch in ['ä', 'ç', 'ň', 'ö', 'ş', 'ü', 'ý', 'ž']) {
        expect(_key(ch), findsOneWidget, reason: ch);
      }
      expect(_key('й'), findsNothing);
    });
  });

  group('ввод', () {
    testWidgets('буквы, цифры и пробел идут в контроллер', (tester) async {
      final changes = <String>[];
      final controller = await _pump(tester, onChanged: changes.add);

      await _type(tester, ['ш', 'а', 'ш', 'Пробел', '2', ',', '5']);

      expect(controller.text, 'шаш 2,5');
      expect(controller.selection.baseOffset, 7);
      expect(changes.last, 'шаш 2,5');
      expect(changes, hasLength(7));
    });

    testWidgets('клавиша «−» ставит обычный дефис', (tester) async {
      final controller = await _pump(tester);
      await _type(tester, ['1', '2', '−', '3', '4', '/', '5']);
      expect(controller.text, '12-34/5');
    });

    testWidgets('текст вставляется на место курсора', (tester) async {
      final controller = await _pump(tester, text: 'плв');
      controller.selection = const TextSelection.collapsed(offset: 2);
      await tester.pump();

      await _type(tester, ['о']);

      expect(controller.text, 'плов');
      expect(controller.selection.baseOffset, 3);
    });

    testWidgets('набранное заменяет выделенное', (tester) async {
      final controller = await _pump(tester, text: 'чай зелёный');
      controller.selection = const TextSelection(
        baseOffset: 4,
        extentOffset: 11,
      );
      await tester.pump();

      await _type(tester, ['ч', 'р']);

      expect(controller.text, 'чай чр');
    });

    testWidgets('у нетронутого контроллера курсор в конце', (tester) async {
      final controller = await _pump(tester, text: 'ла');
      expect(controller.selection.isValid, isFalse);

      await _type(tester, ['в', 'а', 'ш']);

      expect(controller.text, 'лаваш');
    });

    testWidgets('«ё» — долгим нажатием на «е»', (tester) async {
      final controller = await _pump(tester);
      await tester.longPress(_key('е'));
      await tester.pump();
      expect(controller.text, 'ё');
    });

    testWidgets('длиннее предела не набрать', (tester) async {
      final controller = await _pump(tester, maxLength: 3);
      await _type(tester, ['а', 'б', 'в', 'г', 'д']);
      expect(controller.text, 'абв');
    });
  });

  group('стирание', () {
    testWidgets('стирает знак перед курсором', (tester) async {
      final controller = await _pump(tester, text: 'плова');
      controller.selection = const TextSelection.collapsed(offset: 4);
      await tester.pump();

      await tester.tap(_service('Стереть'));
      await tester.pump();

      expect(controller.text, 'плоа');
      expect(controller.selection.baseOffset, 3);
    });

    testWidgets('стирает выделенное целиком', (tester) async {
      final controller = await _pump(tester, text: 'без лука');
      controller.selection = const TextSelection(
        baseOffset: 3,
        extentOffset: 8,
      );
      await tester.pump();

      await tester.tap(_service('Стереть'));
      await tester.pump();

      expect(controller.text, 'без');
    });

    testWidgets('в начале строки стирать нечего', (tester) async {
      final controller = await _pump(tester, text: 'суп');
      controller.selection = const TextSelection.collapsed(offset: 0);
      await tester.pump();

      await tester.tap(_service('Стереть'));
      await tester.pump();

      expect(controller.text, 'суп');
    });

    testWidgets('составной знак стирается целиком, а не по половинке', (
      tester,
    ) async {
      // Флаг — две кодовые единицы на каждую из двух букв; стёртая половина
      // оставила бы в поле мусор.
      final controller = await _pump(tester, text: 'TM🇹🇲');

      await tester.tap(_service('Стереть'));
      await tester.pump();

      expect(controller.text, 'TM');
    });

    testWidgets('удержание стирает подряд и останавливается', (tester) async {
      final controller = await _pump(tester, text: 'шашлык из баранины');

      final gesture = await tester.startGesture(
        tester.getCenter(_service('Стереть')),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 300));
      final held = controller.text.length;
      expect(held, lessThan(16), reason: 'за удержание стёрто несколько букв');

      await gesture.up();
      await tester.pump(const Duration(milliseconds: 500));
      expect(controller.text.length, held, reason: 'отпустили — остановилось');
    });

    testWidgets('«стереть всё» очищает поле', (tester) async {
      final controller = await _pump(tester, text: 'цезарь');
      await tester.tap(_service('Стереть всё'));
      await tester.pump();
      expect(controller.text, isEmpty);
    });
  });

  group('смена раскладки', () {
    testWidgets('РУ → TM → EN → РУ, буквы меняются', (tester) async {
      final seen = <GlassKeyboardLayout>[];
      final controller = await _pump(tester, onLayoutChanged: seen.add);

      expect(find.text('РУ'), findsOneWidget);
      expect(find.text('TM · EN'), findsOneWidget);
      await _type(tester, ['й']);

      await tester.tap(_service('Сменить язык'));
      await tester.pump();
      expect(find.text('TM'), findsOneWidget);
      expect(find.text('EN · РУ'), findsOneWidget);
      // «й» уже стоит в поле, поэтому смотрим клавишу, которой не касались.
      expect(_key('ц'), findsNothing);
      await _type(tester, ['ý']);

      await tester.tap(_service('Сменить язык'));
      await tester.pump();
      expect(find.text('EN'), findsOneWidget);
      await _type(tester, ['q']);

      await tester.tap(_service('Сменить язык'));
      await tester.pump();
      expect(find.text('РУ'), findsOneWidget);

      expect(controller.text, 'йýq');
      expect(seen, [
        GlassKeyboardLayout.tm,
        GlassKeyboardLayout.en,
        GlassKeyboardLayout.ru,
      ]);
    });

    testWidgets('можно оставить две раскладки из трёх', (tester) async {
      await _pump(
        tester,
        layout: GlassKeyboardLayout.tm,
        layouts: const [GlassKeyboardLayout.tm, GlassKeyboardLayout.ru],
      );

      expect(find.text('РУ'), findsOneWidget, reason: 'подсказка: что дальше');
      await tester.tap(_service('Сменить язык'));
      await tester.pump();
      expect(_key('й'), findsOneWidget);
      await tester.tap(_service('Сменить язык'));
      await tester.pump();
      expect(_key('ý'), findsOneWidget);
    });

    testWidgets('знаки «?123» и возврат к буквам', (tester) async {
      final controller = await _pump(tester);

      await tester.tap(_key('?123'));
      await tester.pump();
      expect(_key('й'), findsNothing);
      await _type(tester, ['№', '(', ')']);

      await tester.tap(_key('АБВ'));
      await tester.pump();
      await _type(tester, ['й']);

      expect(controller.text, '№()й');
    });
  });

  group('заглавные', () {
    testWidgets('одно нажатие — одна заглавная', (tester) async {
      final controller = await _pump(tester);

      await tester.tap(_service('Заглавные'));
      await tester.pump();
      expect(_key('Й'), findsOneWidget);
      await _type(tester, ['А']);
      expect(_key('й'), findsOneWidget, reason: 'вернулись к строчным');
      await _type(tester, ['й']);

      expect(controller.text, 'Ай');
    });

    testWidgets('третье нажатие снимает закреплённые заглавные', (
      tester,
    ) async {
      final controller = await _pump(tester);

      await tester.tap(_service('Заглавные'));
      await tester.pump();
      await tester.tap(_service('Заглавные'));
      await tester.pump();
      await _type(tester, ['В', 'И', 'П']);
      await tester.tap(_service('Заглавные'));
      await tester.pump();
      await _type(tester, ['з', 'а', 'л']);

      expect(controller.text, 'ВИПзал');
    });

    testWidgets('имя гостя начинается с заглавной, туркменской тоже', (
      tester,
    ) async {
      final controller = await _pump(
        tester,
        layout: GlassKeyboardLayout.tm,
        capitalizeFirst: true,
      );

      expect(_key('Ä'), findsOneWidget);
      await _type(tester, ['A', 'ý', 'g']);

      expect(controller.text, 'Aýg');
    });

    testWidgets('после очистки поля заглавная возвращается', (tester) async {
      final controller = await _pump(tester, capitalizeFirst: true);
      await _type(tester, ['А', 'н']);
      await tester.tap(_service('Стереть всё'));
      await tester.pump();
      await _type(tester, ['О', 'л']);
      expect(controller.text, 'Ол');
    });
  });

  group('курсор и служебные клавиши', () {
    testWidgets('стрелки двигают курсор, текст не трогают', (tester) async {
      final changes = <String>[];
      final controller = await _pump(
        tester,
        text: 'чай',
        onChanged: changes.add,
      );

      await tester.tap(_service('Курсор влево'));
      await tester.tap(_service('Курсор влево'));
      await tester.pump();
      expect(controller.selection.baseOffset, 1);
      expect(changes, isEmpty, reason: 'движение курсора — не правка');

      await tester.tap(_service('Курсор вправо'));
      await tester.pump();
      expect(controller.selection.baseOffset, 2);

      await _type(tester, ['.']);
      expect(controller.text, 'ча.й');
    });

    testWidgets('курсор не уходит за края', (tester) async {
      final controller = await _pump(tester, text: 'а');
      for (var i = 0; i < 3; i++) {
        await tester.tap(_service('Курсор влево'));
      }
      expect(controller.selection.baseOffset, 0);
      for (var i = 0; i < 3; i++) {
        await tester.tap(_service('Курсор вправо'));
      }
      expect(controller.selection.baseOffset, 1);
    });

    testWidgets('«Готово» и «скрыть» зовут экран', (tester) async {
      var done = 0;
      var hidden = 0;
      await _pump(tester, onDone: () => done++, onHide: () => hidden++);

      await tester.tap(find.text('Готово'));
      await tester.tap(_service('Скрыть клавиатуру'));

      expect(done, 1);
      expect(hidden, 1);
    });

    testWidgets('без onHide клавиши «скрыть» нет', (tester) async {
      await _pump(tester);
      expect(_service('Скрыть клавиатуру'), findsNothing);
    });

    testWidgets('поле над клавишами показывает набранное', (tester) async {
      await _pump(tester, text: 'шаш');
      expect(find.text('Найти блюдо'), findsOneWidget);
      // «шаш» стоит в поле; на клавишах такого слова нет.
      expect(find.text('шаш'), findsOneWidget);
    });

    testWidgets('длинный текст в поле не переполняет его', (tester) async {
      final controller = await _pump(
        tester,
        text:
            'Без лука, хорошо прожарить, подать позже, аллергия на орехи, '
            'с собой, не острое, без соли и ещё что-нибудь очень длинное',
        size: const Size(1024, 768),
      );
      await _type(tester, ['я']);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(controller.text, endsWith('длинноея'));
    });
  });

  group('подписи', () {
    test('есть на трёх языках кассы', () {
      for (final code in const ['ru', 'tk', 'en']) {
        final labels = GlassKeyboardLabels.of(
          lookupAppLocalizations(Locale(code)),
        );
        expect(labels.done, isNotEmpty, reason: code);
        expect(labels.space, isNotEmpty, reason: code);
        expect(labels.backspace, isNotEmpty, reason: code);
      }
      final ru = GlassKeyboardLabels.of(
        lookupAppLocalizations(const Locale('ru')),
      );
      expect(ru.done, 'Готово');
      expect(ru.space, 'Пробел');
      final tk = GlassKeyboardLabels.of(
        lookupAppLocalizations(const Locale('tk')),
      );
      expect(tk.done, 'Taýýar');
    });
  });
}

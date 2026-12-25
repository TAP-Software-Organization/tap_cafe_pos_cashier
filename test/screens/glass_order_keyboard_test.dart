import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/cart/cart.dart';
import 'package:tap_console/models/guest_hit.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/screens/order_edit_screen.dart';
import 'package:tap_console/screens/quick_order_screen.dart';
import 'package:tap_console/services/customers_api_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_order_parts.dart';
import 'package:tap_console/widgets/order_line_editor.dart';

import '../support/glass_order_demo.dart';
import '../support/glass_order_windows.dart';

/// Своя клавиатура кассы в полях экрана заказа и окон заказа.
///
/// Палец поле не фокусирует — снизу выезжает `GlassKeyboard` (или цифровая
/// панель), системной клавиатуре появляться не с чего. Здесь проверено то,
/// что от этого могло сломаться: события корзины, подхват чужой правки,
/// подсказка гостя по номеру, маска телефона и место под клавиатуру.

final _panel = find.byKey(const ValueKey('order-glass-details-panel'));
final _pad = find.byKey(const ValueKey('order-glass-phone-pad'));

Finder _field(String key) => find.byKey(ValueKey(key));

/// Клавиша своей клавиатуры с такой буквой.
Finder _key(String ch) => find
    .descendant(of: find.byType(GlassKeyboard), matching: find.text(ch))
    .last;

Future<void> _type(WidgetTester tester, String text) async {
  for (final ch in text.split('')) {
    await tester.tap(_key(ch));
    await tester.pump();
  }
}

/// Клавиша цифровой панели, выехавшей по касанию поля.
Finder _numKey(String ch) =>
    find.descendant(of: find.byType(GlassNumpad), matching: find.text(ch)).last;

String _textOf(WidgetTester tester, String key) => tester
    .widget<TextField>(
      find.descendant(of: _field(key), matching: find.byType(TextField)),
    )
    .controller!
    .text;

bool _focusInText() {
  final ctx = FocusManager.instance.primaryFocus?.context;
  if (ctx == null) return false;
  return ctx.widget is EditableText ||
      ctx.findAncestorWidgetOfExactType<EditableText>() != null;
}

Future<void> _openDetails(WidgetTester tester) async {
  if (_panel.evaluate().isNotEmpty) return;
  // У доставки и «с собой» плитки «Детали» нет: панель открывает строка
  // телефона в чеке.
  final tile = find.byKey(const ValueKey('order-glass-details'));
  final row = find.byKey(const ValueKey('order-glass-row-phone'));
  final opener = tile.evaluate().isNotEmpty ? tile : row;
  await tester.ensureVisible(opener);
  await tester.tap(opener);
  await tester.pumpAndSettle();
}

/// Бокс, который знает одного гостя и записывает, о чём его спросили.
class _Guests extends CustomersApiService {
  final asked = <String>[];

  @override
  Future<List<GuestHit>> lookup(String phone) async {
    asked.add(phone);
    // Знает его по первым четырём цифрам; на другой набор — никого.
    if (phone != '6512') return const [];
    return const [
      GuestHit(
        phone: '+99365123456',
        name: 'Мерген',
        address: 'Парахат 4',
        ordersHere: 3,
      ),
    ];
  }
}

void main() {
  setUp(() => addTearDown(GlassKeyboardController.instance.hide));

  for (final size in glassOrderSizes) {
    final at = '${size.width.toInt()}×${size.height.toInt()}';

    testWidgets('новый заказ: адрес набирают своей клавиатурой, панель '
        '«Детали» уступает ей место, $at', (tester) async {
      final demo = await pumpGlassOrder(
        tester,
        size: size,
        home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
      );
      await _openDetails(tester);
      expect(_pad, findsOneWidget);
      final before = tester.getRect(_panel);

      await tester.tap(_field('header-address'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Своя клавиатура, фокуса в поле нет.
      expect(find.byType(GlassKeyboard), findsOneWidget);
      expect(_focusInText(), isFalse);
      final keyboard = GlassKeyboardController.instance.height;
      expect(keyboard, greaterThan(300));

      // Панель не под клавиатурой: её низ поднялся ровно на высоту
      // клавиатуры, цифры телефона ушли, поле адреса — на виду.
      final panel = tester.getRect(_panel);
      expect(panel.bottom, closeTo(before.bottom - keyboard, 0.5));
      expect(panel.bottom, lessThanOrEqualTo(size.height - keyboard));
      expect(_pad, findsNothing);
      final address = tester.getRect(
        find.descendant(
          of: _field('header-address'),
          matching: find.byType(TextField),
        ),
      );
      expect(address.bottom, lessThanOrEqualTo(size.height - keyboard));
      expect(address.top, greaterThanOrEqualTo(panel.top));

      // Набор уходит в корзину тем же событием, что и раньше.
      await _type(tester, 'мир');
      await tester.pumpAndSettle();
      expect(demo.cart.state.deliveryAddress, 'мир');
      expect(_textOf(tester, 'header-address'), 'мир');

      // «Готово» убирает клавиатуру, панель встаёт на место.
      await tester.tap(
        find.descendant(
          of: find.byType(GlassKeyboard),
          matching: find.text('Готово'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GlassKeyboard), findsNothing);
      expect(tester.getRect(_panel), before);
      expect(_pad, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('правка заказа: заметку набирают своей клавиатурой, панель '
        'уступает место, $at', (tester) async {
      await pumpGlassOrder(
        tester,
        size: size,
        home: (_) => OrderEditScreen(order: demoOrder(orderType: 'DELIVERY')),
      );
      await _openDetails(tester);
      final before = tester.getRect(_panel);

      await tester.ensureVisible(_field('edit-note'));
      await tester.tap(_field('edit-note'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(GlassKeyboard), findsOneWidget);
      expect(_focusInText(), isFalse);

      final keyboard = GlassKeyboardController.instance.height;
      expect(
        tester.getRect(_panel).bottom,
        closeTo(before.bottom - keyboard, 0.5),
      );

      await _type(tester, 'без');
      await tester.pumpAndSettle();
      expect(_textOf(tester, 'edit-note'), endsWith('без'));

      GlassKeyboardController.instance.hide();
      await tester.pumpAndSettle();
      expect(tester.getRect(_panel), before);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('чужая правка не переписывает поле, которое набирают своей '
      'клавиатурой, — и доезжает до остальных', (tester) async {
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
    );
    await _openDetails(tester);

    await tester.tap(_field('header-note'));
    await tester.pumpAndSettle();
    await _type(tester, 'без');
    await tester.pumpAndSettle();
    expect(demo.cart.state.orderNote, 'без');
    // Фокуса нет: прежнее условие «поле в фокусе» ответило бы «не правят».
    expect(_focusInText(), isFalse);

    // Корзину поправили снаружи — и заметку, и адрес.
    demo.cart.add(const CartUpdateNote('чужое'));
    demo.cart.add(const CartUpdateDeliveryAddress('Парахат 4'));
    await tester.pumpAndSettle();

    // Заметку набирают — её не трогаем; адрес подхватил.
    expect(_textOf(tester, 'header-note'), 'без');
    expect(_textOf(tester, 'header-address'), 'Парахат 4');

    // Набор продолжается с того же места.
    await _type(tester, 'лука');
    await tester.pumpAndSettle();
    expect(_textOf(tester, 'header-note'), 'безлука');
    expect(demo.cart.state.orderNote, 'безлука');

    // Клавиатуру убрали — поле снова подхватывает чужую правку.
    GlassKeyboardController.instance.hide();
    await tester.pumpAndSettle();
    demo.cart.add(const CartUpdateNote('позвонить'));
    await tester.pumpAndSettle();
    expect(_textOf(tester, 'header-note'), 'позвонить');
  });

  testWidgets('телефон: своя панель экрана, клавиатура не выдвигается; '
      'маска, приставка и подсказка гостя работают', (tester) async {
    final guests = _Guests();
    final old = CustomersApiService.instance;
    CustomersApiService.instance = guests;
    addTearDown(() => CustomersApiService.instance = old);

    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
    );
    await _openDetails(tester);

    // Касание поля ничего не выдвигает: цифры — на панели под ним.
    await tester.tap(_field('header-phone'));
    await tester.pumpAndSettle();
    expect(find.byType(GlassKeyboard), findsNothing);
    expect(find.byType(GlassNumpad), findsNothing);
    expect(GlassKeyboardController.instance.isShown, isFalse);
    expect(GlassKeyboardController.instance.height, 0);
    expect(_focusInText(), isFalse);
    expect(_pad, findsOneWidget);

    // Настоящая клавиатура после касания пишет в телефон — через ту же
    // маску и то же событие корзины.
    for (final d in '6512'.split('')) {
      await tester.sendKeyEvent(
        LogicalKeyboardKey(0x30 + int.parse(d)),
        character: d,
      );
    }
    await tester.pump();
    expect(_textOf(tester, 'header-phone'), '65 12');
    expect(demo.cart.state.customerPhone, '6512');
    // Буква в телефон не попадает.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA, character: 'a');
    await tester.pump();
    expect(_textOf(tester, 'header-phone'), '65 12');

    // Подсказка гостя: бокс спросили по набранным цифрам, гость показан.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(guests.asked, contains('6512'));
    expect(find.byType(GlassGuestHit), findsOneWidget);

    // Выбрали гостя — номер под маской, в корзине целиком; адрес и имя
    // подставлены.
    await tester.tap(find.byType(GlassGuestHit));
    await tester.pumpAndSettle();
    expect(_textOf(tester, 'header-phone'), '65 123456');
    expect(demo.cart.state.customerPhone, '+99365123456');
    expect(_textOf(tester, 'header-address'), 'Парахат 4');
    expect(find.byType(GlassGuestHit), findsNothing);

    // Приставка «+993 » — часть поля, а не набранного.
    final phone = tester.widget<TextField>(
      find.descendant(
        of: _field('header-phone'),
        matching: find.byType(TextField),
      ),
    );
    expect(phone.decoration!.prefixText, '+993 ');

    // Цифры панели экрана работают как прежде.
    await tester.tap(find.bySemanticsLabel('Стереть'));
    await tester.pumpAndSettle();
    expect(_textOf(tester, 'header-phone'), '65 12345');
    expect(demo.cart.state.customerPhone, '6512345');
    await tester.tap(find.descendant(of: _pad, matching: find.text('7')));
    await tester.pumpAndSettle();
    expect(demo.cart.state.customerPhone, '+99365123457');
    expect(tester.takeException(), isNull);
  });

  testWidgets('телефон набирают, а корзину очистили — поле телефона пустеет '
      '(владение настоящей клавиатурой правке не мешает)', (tester) async {
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
    );
    await _openDetails(tester);
    await tester.tap(_field('header-phone'));
    await tester.pumpAndSettle();
    for (final d in '65123456'.split('')) {
      await tester.tap(find.descendant(of: _pad, matching: find.text(d)));
    }
    await tester.pumpAndSettle();
    expect(_textOf(tester, 'header-phone'), '65 123456');

    demo.cart.add(const CartUpdateCustomerPhone(''));
    await tester.pumpAndSettle();
    expect(_textOf(tester, 'header-phone'), '');
  });

  testWidgets('цена поездки: цифровая панель с точкой, событие корзины '
      'прежнее', (tester) async {
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => const QuickOrderScreen(orderType: OrderType.delivery),
    );
    await _openDetails(tester);

    await tester.tap(_field('header-delivery-price'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(GlassKeyboard), findsNothing);
    expect(find.byType(GlassNumpad), findsOneWidget);
    expect(_focusInText(), isFalse);

    for (final ch in ['1', '2', '.', '5']) {
      await tester.tap(_numKey(ch));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(_textOf(tester, 'header-delivery-price'), '12.5');
    expect(demo.cart.state.deliveryPrice, 12.5);
  });

  testWidgets('мышь и настоящая клавиатура в поле «Деталей» работают как в '
      'обычном поле', (tester) async {
    final demo = await pumpGlassOrder(
      tester,
      size: glassOrderSizes.first,
      home: (_) => const QuickOrderScreen(orderType: OrderType.takeaway),
    );
    await _openDetails(tester);
    await tester.enterText(
      find.descendant(
        of: _field('header-name'),
        matching: find.byType(TextField),
      ),
      'Айна',
    );
    await tester.pumpAndSettle();
    expect(demo.cart.state.customerName, 'Айна');
    expect(find.byType(GlassKeyboard), findsNothing);
  });

  for (final size in glassOrderSizes) {
    final at = '${size.width.toInt()}×${size.height.toInt()}';

    testWidgets(
      '«Пересадить»: адрес доставки набирают своей клавиатурой, $at',
      (tester) async {
        await pumpGlassWindow(tester, size: size, name: 'move');
        await tester.tap(find.text('Доставка'));
        await tester.pumpAndSettle();
        GlassPrimaryButton move() =>
            tester.widget<GlassPrimaryButton>(find.byType(GlassPrimaryButton));
        expect(move().onPressed, isNull);

        await tester.tap(find.byType(GlassTextField));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(GlassKeyboard), findsOneWidget);
        expect(_focusInText(), isFalse);

        await _type(tester, 'мир');
        await tester.pumpAndSettle();
        // Адрес набран — пересаживать можно, как и раньше.
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'мир',
        );
        GlassKeyboardController.instance.hide();
        await tester.pumpAndSettle();
        expect(move().onPressed, isNotNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('правило цены: название — буквами, цена — цифровой панелью '
        'с точкой, время — цифрами, $at', (tester) async {
      await pumpGlassWindow(tester, size: size, name: 'tariff');

      await tester.tap(_field('tariff-name'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(GlassKeyboard), findsOneWidget);
      await _type(tester, 'а');
      expect(_textOf(tester, 'tariff-name'), 'Вечера');

      // Второе поле забирает клавиатуру себе: буквы ушли, пришли цифры.
      await tester.tap(_field('tariff-price'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(GlassKeyboard), findsNothing);
      expect(find.byType(GlassNumpad), findsOneWidget);
      await tester.tap(_numKey('.'));
      await tester.tap(_numKey('5'));
      await tester.pumpAndSettle();
      expect(_textOf(tester, 'tariff-price'), endsWith('.5'));

      await tester.tap(_field('tariff-from'));
      await tester.pumpAndSettle();
      expect(find.byType(GlassNumpad), findsOneWidget);
      expect(find.byType(GlassKeyboard), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('«Услуги»: заметку набирают своей клавиатурой, $at', (
      tester,
    ) async {
      await pumpGlassWindow(tester, size: size, name: 'services');
      final note = _field('order-services-note');
      await tester.ensureVisible(note);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: note, matching: find.byType(GlassTextField)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(GlassKeyboard), findsOneWidget);
      expect(_focusInText(), isFalse);
      await _type(tester, 'гость');
      expect(_textOf(tester, 'order-services-note'), 'гость');
      // Две строки и предел в 400 знаков — как у прежнего поля.
      final field = tester.widget<TextField>(
        find.descendant(of: note, matching: find.byType(TextField)),
      );
      expect(field.maxLines, 2);
      expect(field.maxLength, 400);
    });

    testWidgets('заметка к блюду: своя клавиатура, предел 250 знаков, $at', (
      tester,
    ) async {
      late BuildContext root;
      await pumpGlassOrder(
        tester,
        size: size,
        home: (context) {
          root = context;
          return OrderEditScreen(order: demoOrder());
        },
      );
      showOrderLineEditor(root, orderId: 'o1', item: demoOrder().items.first);
      await tester.pumpAndSettle();

      final note = find.descendant(
        of: find.byType(OrderLineEditor),
        matching: find.byType(GlassField),
      );
      expect(note, findsOneWidget);
      await tester.tap(note);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(GlassKeyboard), findsOneWidget);
      expect(_focusInText(), isFalse);

      // Первая буква заметки — заглавная, как просило прежнее поле.
      await tester.tap(_key('Б'));
      await tester.pump();
      await _type(tester, 'ез');
      final field = tester.widget<TextField>(
        find.descendant(of: note, matching: find.byType(TextField)),
      );
      expect(field.controller!.text, 'Без');

      // Предел длины действует и на свою клавиатуру.
      field.controller!.text = 'я' * 250;
      await tester.pump();
      await tester.tap(_key('з'));
      await tester.pump();
      expect(field.controller!.text.length, 250);
    });
  }
}

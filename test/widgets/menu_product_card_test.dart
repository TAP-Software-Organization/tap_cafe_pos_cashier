import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/dish_variant.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/menu_product_card.dart';
import 'package:flutter/material.dart';
import 'package:tap_console/utils/menu_grid.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Product _dish({
  bool available = true,
  List<Modificator> modificators = const [],
  List<DishVariant> variants = const [],
  double? promoPrice,
  int? promoPercent,
}) => Product(
  id: 1,
  name: 'Cappuccino',
  nameRu: 'Капучино',
  price: 25,
  isAvailable: available,
  modificators: modificators,
  variants: variants,
  promoPrice: promoPrice,
  promoDiscountPercent: promoPercent,
);

Future<void> _pump(
  WidgetTester tester,
  Widget card, {
  Size size = const Size(320, 400),
}) async {
  LanguageProvider.instance.setLanguage('ru');
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ChangeNotifierProvider<LanguageProvider>.value(
      value: LanguageProvider.instance,
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: card,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('a plain dish adds straight to the basket', (tester) async {
    var added = 0;
    var opened = 0;
    await _pump(
      tester,
      MenuProductCard(
        product: _dish(),
        onAdd: () => added++,
        onCardTap: (_) => opened++,
      ),
    );

    // At the till a dish with nothing to configure adds on one tap — the
    // cashier is holding a queue. The guest tablet opens the sheet instead.
    expect(find.text('В корзину'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(added, 1);
    expect(opened, 0);
  });

  group('куда нажали', () {
    // Нажатие было одно на всю карточку: оно открывало ящик с описанием, а
    // положить блюдо можно было только маленькой кнопкой в углу. Кассир
    // набирает заказ под разговор, и каждое попадание в эту кнопку —
    // отдельное прицеливание.
    testWidgets('низ карточки кладёт блюдо в корзину', (tester) async {
      var added = 0;
      var opened = 0;
      await _pump(
        tester,
        MenuProductCard(
          product: _dish(),
          onAdd: () => added++,
          onCardTap: (_) => opened++,
        ),
      );

      // Не по кнопке, а по названию: это тоже низ карточки.
      await tester.tap(find.text('Капучино'));
      await tester.pump();

      expect(added, 1);
      expect(opened, 0);
    });

    testWidgets('и подпись «В корзину» вместе с ним', (tester) async {
      var added = 0;
      await _pump(
        tester,
        MenuProductCard(product: _dish(), onAdd: () => added++),
      );

      await tester.tap(find.text('В корзину'));
      await tester.pump();

      expect(added, 1);
    });

    testWidgets('а снимок открывает описание', (tester) async {
      var added = 0;
      var opened = 0;
      await _pump(
        tester,
        MenuProductCard(
          product: _dish(),
          onAdd: () => added++,
          onCardTap: (_) => opened++,
        ),
      );

      // По снимку — это верх карточки, где бы в нём ни стояла картинка.
      final card = tester.getRect(find.byType(MenuProductCard));
      await tester.tapAt(Offset(card.center.dx, card.top + 20));
      await tester.pump();

      expect(opened, 1);
      expect(added, 0);
    });

    testWidgets('блюдо с размерами низом тоже открывает ящик', (tester) async {
      // Положить его одним нажатием нельзя: строка без размера и без цены,
      // которую бокс не примет.
      var added = 0;
      var opened = 0;
      await _pump(
        tester,
        MenuProductCard(
          product: _dish(
            variants: const [
              DishVariant(id: 'v-s', nameEn: 'S', nameRu: 'Маленький'),
              DishVariant(id: 'v-l', nameEn: 'L', nameRu: 'Большой'),
            ],
          ),
          onAdd: () => added++,
          onCardTap: (_) => opened++,
        ),
      );

      await tester.tap(find.text('Капучино'));
      await tester.pump();

      expect(opened, 1);
      expect(added, 0);
    });
  });

  testWidgets('a dish sold in sizes opens the drawer instead of adding', (
    tester,
  ) async {
    // Quick-adding it would put a line on the ticket with no size and no
    // price, which the backend refuses outright.
    var added = 0;
    var opened = 0;
    await _pump(
      tester,
      MenuProductCard(
        product: _dish(
          variants: const [
            DishVariant(id: 'v-s', nameEn: 'S', nameRu: 'Маленький'),
            DishVariant(id: 'v-l', nameEn: 'L', nameRu: 'Большой'),
          ],
        ),
        onAdd: () => added++,
        onCardTap: (_) => opened++,
      ),
    );

    expect(find.text('Выбрать состав'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(added, 0);
    expect(opened, 1);
  });

  testWidgets('a dish that only offers extras is added as it comes', (
    tester,
  ) async {
    // Extras default to none, so the plus means "one of those". Opening the
    // drawer here was a second tap on every coffee that offered oat milk.
    var added = 0;
    var opened = 0;
    await _pump(
      tester,
      MenuProductCard(
        product: _dish(
          modificators: const [
            Modificator(
              id: 7,
              nameTm: 'Süýt',
              nameRu: 'Овсяное молоко',
              nameEn: 'Oat milk',
              price: 3,
            ),
          ],
        ),
        onAdd: () => added++,
        onCardTap: (_) => opened++,
      ),
    );

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    expect(added, 1);
    expect(opened, 0);
  });

  testWidgets('an unavailable dish cannot be added', (tester) async {
    var added = 0;
    await _pump(
      tester,
      MenuProductCard(product: _dish(available: false), onAdd: () => added++),
    );

    await tester.tap(find.byIcon(Icons.add), warnIfMissed: false);
    await tester.pump();
    expect(added, 0);
  });

  testWidgets('a discount shows the new price and strikes the old one', (
    tester,
  ) async {
    await _pump(
      tester,
      MenuProductCard(
        product: _dish(promoPrice: 12, promoPercent: 52),
        onAdd: () {},
      ),
    );

    expect(find.text('12.00 m'), findsOneWidget);
    // A real minus sign now: the badge is drawn by one rule shared with
    // every other kind of offer. This card is the old server's shape — a
    // price and a percentage with no kind — and keeps the percentage badge
    // it has always shown.
    expect(find.text('−52%'), findsOneWidget);

    final was = tester.widget<Text>(find.text('25.00'));
    expect(was.style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('without a discount only one price is shown', (tester) async {
    await _pump(tester, MenuProductCard(product: _dish(), onAdd: () {}));

    expect(find.text('25.00 m'), findsOneWidget);
    expect(find.text('25.00'), findsNothing);
  });

  testWidgets('the added state replaces the footer with a stepper', (
    tester,
  ) async {
    await _pump(
      tester,
      MenuProductCard(product: _dish(), quantity: 3, onAdd: () {}),
    );

    // The added state is a strip across the foot of the card, not a badge on
    // the photo.
    expect(find.text('3'), findsOneWidget);
    expect(find.byIcon(Icons.remove), findsOneWidget);
  });

  // The grid keeps the card's shape and hands out whatever width a row
  // divides into, so it has to hold at the narrowest it can be dealt.
  for (final width in [260.0, 200.0]) {
    testWidgets('a long name does not overflow a ${width.toInt()}px card', (
      tester,
    ) async {
      await _pump(
        tester,
        MenuProductCard(
          product: Product(
            id: 2,
            name: 'x',
            nameRu: 'Капучино на овсяном молоке с двойным эспрессо и корицей',
            price: 25,
          ),
          onAdd: () {},
        ),
        size: Size(width, width / MenuGrid.regular.cardAspectRatio),
      );

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a discounted long name still fits the small card', (
    tester,
  ) async {
    // Two prices and a strike-through are the widest the price row gets.
    await _pump(
      tester,
      MenuProductCard(
        product: Product(
          id: 3,
          name: 'x',
          nameRu: 'Капучино на овсяном молоке с двойным эспрессо',
          price: 125,
          promoPrice: 99.5,
          promoDiscountPercent: 20,
        ),
        onAdd: () {},
      ),
      size: Size(200, 200 / MenuGrid.regular.cardAspectRatio),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('a dish that only offers extras is not badged a combo', (
    tester,
  ) async {
    // The badge used to key off `modificators`, which put "Combo" on every
    // coffee that offered oat milk.
    await _pump(
      tester,
      MenuProductCard(
        product: _dish(
          modificators: const [
            Modificator(
              id: 7,
              nameTm: 'Süýt',
              nameRu: 'Овсяное молоко',
              nameEn: 'Oat milk',
              price: 3,
            ),
          ],
        ),
        onAdd: () {},
      ),
    );

    expect(find.text('Комбо'), findsNothing);
    // And it does not need the picker either: extras are optional, so the
    // card offers the plain "add to basket".
    expect(find.text('Выбрать состав'), findsNothing);
  });

  testWidgets('a plain dish is not badged either', (tester) async {
    await _pump(tester, MenuProductCard(product: _dish(), onAdd: () {}));
    expect(find.text('Комбо'), findsNothing);
  });

  testWidgets('the add button sits at the card\'s right edge', (tester) async {
    // A Flexible around the label gives the text its own width and leaves the
    // button parked next to it, halfway across the card.
    await _pump(tester, MenuProductCard(product: _dish(), onAdd: () {}));

    final card = tester.getRect(find.byType(MenuProductCard));
    final button = tester.getRect(find.byIcon(Icons.add));

    expect(card.right - button.right, closeTo(14, 1));
    expect(button.left, greaterThan(card.center.dx));
  });

  group('out of stock', () {
    // The server answers `isAvailable` from the stock ledger, by the dish's
    // tech card (card #115). The till keeps the dish on screen and stops it
    // being ordered, because a cashier asking "why can't I add it" is worse
    // than seeing it greyed with a reason.
    testWidgets('says why the card is greyed', (tester) async {
      await _pump(
        tester,
        MenuProductCard(product: _dish(available: false), onAdd: () {}),
      );

      expect(find.text('Закончилось'), findsOneWidget);
    });

    testWidgets('and cannot be added or opened', (tester) async {
      var added = 0;
      var opened = 0;
      await _pump(
        tester,
        MenuProductCard(
          product: _dish(available: false),
          onAdd: () => added++,
          onCardTap: (_) => opened++,
        ),
      );

      await tester.tap(find.byIcon(Icons.add), warnIfMissed: false);
      await tester.tap(find.text('Капучино'), warnIfMissed: false);
      await tester.pump();

      expect(added, 0);
      expect(opened, 0);
    });

    testWidgets('a dish in stock says nothing of the sort', (tester) async {
      await _pump(tester, MenuProductCard(product: _dish(), onAdd: () {}));

      expect(find.text('Стоп-лист'), findsNothing);
    });
  });
}

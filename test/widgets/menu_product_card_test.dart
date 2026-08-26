import 'package:baytown_admin/l10n/app_localizations.dart';
import 'package:baytown_admin/models/models.dart';
import 'package:baytown_admin/providers/language_provider.dart';
import 'package:baytown_admin/widgets/ds/ds.dart';
import 'package:baytown_admin/widgets/menu_product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Product _dish({
  bool available = true,
  List<Modificator> modificators = const [],
  double? promoPrice,
  int? promoPercent,
}) => Product(
  id: 1,
  name: 'Cappuccino',
  nameRu: 'Капучино',
  price: 25,
  isAvailable: available,
  modificators: modificators,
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

    expect(find.text('В корзину'), findsOneWidget);
    await tester.tap(find.byType(DsButton));
    await tester.pump();
    expect(added, 1);
    expect(opened, 0);
  });

  testWidgets('a dish with modifiers opens the drawer instead of adding', (
    tester,
  ) async {
    // Quick-adding a configurable dish would put a half-specified line on the
    // ticket, so the button has to route to the picker.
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

    expect(find.text('Выбрать состав'), findsOneWidget);
    await tester.tap(find.byType(DsButton));
    await tester.pump();
    expect(added, 0);
    expect(opened, 1);
  });

  testWidgets('an unavailable dish cannot be added', (tester) async {
    var added = 0;
    await _pump(
      tester,
      MenuProductCard(product: _dish(available: false), onAdd: () => added++),
    );

    await tester.tap(find.byType(DsButton));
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

    expect(find.text('12.00 TMT'), findsOneWidget);
    expect(find.text('−52%'), findsOneWidget);

    final was = tester.widget<Text>(find.text('25.00'));
    expect(was.style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('without a discount only one price is shown', (tester) async {
    await _pump(tester, MenuProductCard(product: _dish(), onAdd: () {}));

    expect(find.text('25.00 TMT'), findsOneWidget);
    expect(find.text('25.00'), findsNothing);
  });

  testWidgets('the basket count appears once the dish is in the basket', (
    tester,
  ) async {
    await _pump(
      tester,
      MenuProductCard(product: _dish(), quantity: 3, onAdd: () {}),
    );

    expect(find.text('3×'), findsOneWidget);
  });

  testWidgets('a long name does not overflow the card', (tester) async {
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
      size: const Size(229, 252),
    );

    expect(tester.takeException(), isNull);
  });
}

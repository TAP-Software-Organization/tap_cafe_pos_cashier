import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/widgets/dish_photo_placeholder.dart';
import 'package:tap_console/widgets/menu_product_card.dart';

/// A dish with no photo, and a dish whose photo does not arrive, must look
/// like the same deliberate empty slot — the app's own mark — and not like a
/// generic food glyph or, worse, like nothing at all.
Product _dish({String? imageUrl}) => Product(
  id: 1,
  name: 'Cappuccino',
  nameRu: 'Капучино',
  price: 25,
  imageUrl: imageUrl,
);

Future<void> _pump(WidgetTester tester, Widget child, {Size? slot}) async {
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
            child: slot == null
                ? child
                : SizedBox(
                    width: slot.width,
                    height: slot.height,
                    child: child,
                  ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// The side the mark itself was drawn at, which is not the slot it sits in.
double _markSide(WidgetTester tester) => tester
    .getSize(
      find.descendant(
        of: find.byType(ZakazetMark),
        matching: find.byType(ClipRRect),
      ),
    )
    .shortestSide;

void main() {
  testWidgets('a dish with no photo shows the mark, not a plate', (
    tester,
  ) async {
    await _pump(
      tester,
      MenuProductCard(product: _dish(), onAdd: () {}, onCardTap: (_) {}),
      slot: const Size(320, 400),
    );

    expect(find.byType(ZakazetMark), findsOneWidget);
    expect(find.byIcon(Icons.restaurant_outlined), findsNothing);
  });

  testWidgets('a photo that does not load falls back to the same mark', (
    tester,
  ) async {
    await _pump(
      tester,
      MenuProductCard(
        product: _dish(imageUrl: '/uploads/cappuccino.jpg'),
        onAdd: () {},
        onCardTap: (_) {},
      ),
      slot: const Size(320, 400),
    );

    // The failure itself cannot be staged in a widget test — no request is
    // ever made — so the card is asked what it would draw if one failed.
    // Pumping what it hands back is the whole of the claim.
    final photo = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    final onFailure = photo.errorWidget!(
      tester.element(find.byType(CachedNetworkImage)),
      '/uploads/cappuccino.jpg',
      'no answer from the box',
    );
    await _pump(tester, onFailure, slot: const Size(320, 400));

    expect(find.byType(ZakazetMark), findsOneWidget);
    expect(find.byIcon(Icons.restaurant_outlined), findsNothing);
  });

  testWidgets('the mark takes a share of the slot it is given', (tester) async {
    await _pump(
      tester,
      const DishPhotoPlaceholder(),
      slot: const Size(200, 200),
    );
    final big = _markSide(tester);

    await _pump(tester, const DishPhotoPlaceholder(), slot: const Size(48, 48));
    final small = _markSide(tester);

    expect(big, greaterThan(small));
    expect(small, greaterThanOrEqualTo(18));
  });

  testWidgets('it never grows past what reads as a mark', (tester) async {
    // The dish sheet's photo is most of a tablet screen; a mark scaled to
    // that would be a stamp across the page.
    await _pump(
      tester,
      const DishPhotoPlaceholder(),
      slot: const Size(900, 700),
    );

    expect(_markSide(tester), lessThanOrEqualTo(64));
  });

  testWidgets('a slot with no bounds still draws it', (tester) async {
    // A row inside a bounded page still has a height to take a share of, so
    // it proves nothing: the slot has to be unbounded in both directions
    // before the fallback is the only answer left.
    await _pump(
      tester,
      const OverflowBox(
        maxWidth: double.infinity,
        maxHeight: double.infinity,
        child: ZakazetMark(),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(_markSide(tester), 22);
  });

  testWidgets('a fixed size is used as given', (tester) async {
    await _pump(
      tester,
      const ZakazetMark(size: 34),
      slot: const Size(300, 300),
    );

    expect(_markSide(tester), 34);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/category.dart';
import 'package:tap_console/models/promo_badge.dart';
import 'package:tap_console/widgets/category_nav_bar.dart';

/// The pill on a category tab, saying what the whole section is on offer
/// for. The guest menu has had it all along; the till's tabs showed only a
/// name and a count, so a cashier could not see from the menu that a section
/// was on promotion.
void main() {
  Category category({List<PromoBadge> offers = const []}) => Category(
    id: 1,
    name: 'Завтраки',
    nameRu: 'Завтраки',
    products: const [],
    sectionOffers: offers,
  );

  Future<void> pump(WidgetTester tester, Category c) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CategoryNavBar(
            categories: [c],
            selectedCategoryId: 1,
            onCategorySelected: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('says what the section is off by', (tester) async {
    await pump(
      tester,
      category(
        offers: const [PromoBadge(kind: PromoKind.percentOff, percent: 10)],
      ),
    );

    expect(find.text('−10%'), findsOneWidget);
  });

  testWidgets('says it for a buy-two-get-one as well', (tester) async {
    await pump(
      tester,
      category(
        offers: const [
          PromoBadge(kind: PromoKind.buyXGetY, buyQuantity: 2, getQuantity: 1),
        ],
      ),
    );

    expect(find.text('2 + 1'), findsOneWidget);
  });

  testWidgets('shows one pill, not two', (tester) async {
    // A tab is read at a glance; two offers on it read as none.
    await pump(
      tester,
      category(
        offers: const [
          PromoBadge(kind: PromoKind.percentOff, percent: 10),
          PromoBadge(kind: PromoKind.percentOff, percent: 25),
        ],
      ),
    );

    expect(find.text('−10%'), findsOneWidget);
    expect(find.text('−25%'), findsNothing);
  });

  testWidgets('a section on no offer carries no pill', (tester) async {
    await pump(tester, category());

    expect(find.text('Завтраки'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
  });
}

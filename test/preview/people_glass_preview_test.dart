@Tags(['preview'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/dashboard_tab.dart';
import 'package:tap_console/screens/debts_tab_screen.dart';
import 'package:tap_console/screens/guests/guests_tab_screen.dart';
import 'package:tap_console/screens/promotions_control/promotion_editor_drawer.dart';
import 'package:tap_console/screens/promotions_control/promotions_control_tab_screen.dart';
import 'package:tap_console/screens/review_tab_screen.dart';

import '../support/pay_glass_support.dart';
import '../support/people_glass_support.dart';
import '../support/preview_fonts.dart';

/// «Гости», «На проверке», «Акции» — снимки для сравнения с макетами
/// `GlassGuests.png`, `GlassReview.png`, `GlassPromos.png`.
///
///   Перерисовать: flutter test --tags preview --run-skipped --update-goldens test/preview/people_glass_preview_test.dart
void main() {
  setUpAll(loadPreviewFonts);

  for (final size in const [glassWide, glassNarrow]) {
    final tag = sizeTag(size);

    testWidgets('гости, $tag', (tester) async {
      await pumpSection(
        tester,
        size,
        tab: DashboardTab.guests,
        body: GuestsTabScreen(api: GuestBook(previewGuests)),
        softShadows: true,
      );
      // Как на макете: гость выбран, справа его правка.
      await tester.tap(find.text('Гульшат'));
      await tester.pumpAndSettle();
      await glassSnap(tester, 'guests_glass_$tag.png');
    });

    testWidgets('долги, $tag', (tester) async {
      await pumpSection(
        tester,
        size,
        tab: DashboardTab.debts,
        body: DebtsTabScreen(api: DebtBox(previewDebts), canMove: true),
        softShadows: true,
      );
      // Как на макете: долг выбран касанием строки (сам он не выбирается).
      await tester.tap(find.byKey(const ValueKey('debt-row-1')));
      await tester.pumpAndSettle();
      await glassSnap(tester, 'debts_glass_$tag.png');
    });

    testWidgets('на проверке, $tag', (tester) async {
      await pumpSection(
        tester,
        size,
        tab: DashboardTab.review,
        body: ReviewTabScreen(
          api: ReviewBox(previewReview),
          now: () => DateTime(2026, 12, 25, 20),
        ),
        softShadows: true,
      );
      await glassSnap(tester, 'review_glass_$tag.png');
    });

    testWidgets('акции, $tag', (tester) async {
      await pumpSection(
        tester,
        size,
        tab: DashboardTab.promotions,
        body: PromotionsControlTabScreen(
          api: PromoBox(previewPromos),
          loadEntities: () async => const [],
        ),
        softShadows: true,
      );
      await glassSnap(tester, 'promos_glass_$tag.png');
    });

    testWidgets('акции: редактор и выбор цели, $tag', (tester) async {
      await pumpSection(
        tester,
        size,
        tab: DashboardTab.promotions,
        body: PromotionsControlTabScreen(
          api: PromoBox(previewPromos),
          loadEntities: () async => previewPickEntities,
        ),
        softShadows: true,
      );
      // Правка «Кальян по будням»: на позиции, с днями и временем.
      await tester.tap(find.text('Кальян по будням'));
      await tester.pumpAndSettle();
      await glassSnap(tester, 'promos_glass_editor_$tag.png');

      await tester.scrollUntilVisible(
        find.text('Выбрать'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(PromotionEditorDrawer),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Выбрать'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Блюда'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Шашлык из баранины'));
      await tester.pumpAndSettle();
      await glassSnap(tester, 'promos_glass_picker_$tag.png');
    });
  }
}

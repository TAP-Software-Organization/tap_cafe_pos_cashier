import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/dashboard_tab.dart';
import 'package:tap_console/screens/debts_tab_screen.dart';
import 'package:tap_console/screens/guests/guests_tab_screen.dart';
import 'package:tap_console/screens/promotions_control/promotion_editor_drawer.dart';
import 'package:tap_console/screens/promotions_control/promotions_control_tab_screen.dart';
import 'package:tap_console/screens/review_tab_screen.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/glass_text_field.dart';

import '../support/pay_glass_support.dart';
import '../support/people_glass_support.dart';

/// «Гости», «На проверке» и «Акции» в «Стекле»: помещаются в оболочку кассы
/// на трёх окнах, и каждое действие на месте. Поведение — в прежних тестах
/// этих экранов.
void main() {
  for (final size in glassSizes) {
    final tag = sizeTag(size);

    testWidgets('гости помещаются в $tag; новый гость — справа', (
      tester,
    ) async {
      await pumpSection(
        tester,
        size,
        tab: DashboardTab.guests,
        body: GuestsTabScreen(api: GuestBook(previewGuests)),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Айгуль Аннаева'), findsOneWidget);
      expect(find.textContaining('14 визит'), findsOneWidget);
      expect(find.textContaining('214'), findsOneWidget);

      // Главное действие — плитка правой колонки.
      final tile = find.ancestor(
        of: find.text('Новый гость'),
        matching: find.byType(GlassActionTile),
      );
      expect(tile, findsOneWidget);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('guest-panel')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('долги помещаются в $tag', (tester) async {
      await pumpSection(
        tester,
        size,
        tab: DashboardTab.debts,
        body: DebtsTabScreen(api: DebtBox(previewDebts), canMove: true),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Погашение долга'), findsOneWidget);
      expect(find.byType(GlassNumpad), findsOneWidget);
      // Самый длинный случай: строка с историей и остатком.
      await tester.tap(find.textContaining('Довлет Аманов').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('на проверке помещается в $tag', (tester) async {
      await pumpSection(
        tester,
        size,
        tab: DashboardTab.review,
        body: ReviewTabScreen(
          api: ReviewBox(previewReview),
          now: () => DateTime(2026, 12, 25, 20),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Скидка'), findsWidgets);
      expect(find.byKey(const ValueKey('review-check-a')), findsOneWidget);
      expect(find.byKey(const ValueKey('review-ask-a')), findsOneWidget);
    });

    testWidgets('акции помещаются в $tag', (tester) async {
      await pumpSection(
        tester,
        size,
        tab: DashboardTab.promotions,
        body: PromotionsControlTabScreen(
          api: PromoBox(previewPromos),
          loadEntities: () async => const [],
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Счастливые часы'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Новая акция'),
          matching: find.byType(GlassActionTile),
        ),
        findsOneWidget,
      );
    });
  }

  testWidgets('гости: строка открывает правку, поиск — своя клавиатура', (
    tester,
  ) async {
    addTearDown(GlassKeyboardController.instance.hide);
    await pumpSection(
      tester,
      glassWide,
      tab: DashboardTab.guests,
      body: GuestsTabScreen(api: GuestBook(previewGuests)),
    );

    await tester.tap(find.byType(GlassTextField).first);
    await tester.pumpAndSettle();
    expect(find.byType(GlassKeyboard), findsOneWidget);
    GlassKeyboardController.instance.hide();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Гульшат'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('guest-panel')), findsOneWidget);
    // Правка — панелью справа, с чёрной «Сохранить»; шторки нет.
    expect(find.byType(DsDrawerSheet), findsNothing);
    expect(find.text('Парахат 4, дом 12, кв. 8'), findsOneWidget);
    expect(find.text('Сохранить'), findsOneWidget);
  });

  testWidgets('долги: строка выбирает долг, панель принимает часть', (
    tester,
  ) async {
    final box = DebtBox(previewDebts);
    await pumpSection(
      tester,
      glassWide,
      tab: DashboardTab.debts,
      body: DebtsTabScreen(api: box, canMove: true),
    );
    // Сначала выбран первый: остаток подставлен, его и примут.
    expect(find.text('Принять 350.00 m'), findsOneWidget);

    await tester.tap(find.textContaining('Довлет Аманов').first);
    await tester.pumpAndSettle();
    expect(find.text('Принять 300.00 m'), findsOneWidget);

    // Первая цифра заменяет подставленный остаток; больше остатка — нельзя.
    Finder key(String k) =>
        find.descendant(of: find.byType(GlassNumpad), matching: find.text(k));
    for (final k in ['9', '0', '0']) {
      await tester.tap(key(k));
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Принять 900.00 m'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(box.repaid, isEmpty);

    await tester.tap(find.bySemanticsLabel('Стереть'));
    await tester.tap(find.text('Карта'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Принять 90.00 m'));
    await tester.pumpAndSettle();
    expect(box.repaid.single, ('3', 'CARD', 90.0));
  });

  testWidgets('долги: без права переноса плиток нет, «Заказ» есть', (
    tester,
  ) async {
    await pumpSection(
      tester,
      glassWide,
      tab: DashboardTab.debts,
      body: DebtsTabScreen(api: DebtBox(previewDebts), canMove: false),
    );
    expect(find.text('Перенести'), findsNothing);
    expect(find.text('Отвязать'), findsNothing);
    expect(
      find.ancestor(
        of: find.text('Заказ'),
        matching: find.byType(GlassActionTile),
      ),
      findsOneWidget,
    );
  });

  testWidgets('на проверке: проверенное второй раз не отметить, вопрос — да', (
    tester,
  ) async {
    final box = ReviewBox(previewReview);
    await pumpSection(
      tester,
      glassWide,
      tab: DashboardTab.review,
      body: ReviewTabScreen(api: box, now: () => DateTime(2026, 12, 25, 20)),
    );

    // «d» уже проверен.
    await tester.tap(
      find.byKey(const ValueKey('review-check-d')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(box.marks, isEmpty);

    await tester.tap(find.byKey(const ValueKey('review-check-a')));
    await tester.pumpAndSettle();
    expect(box.marks.single, ('a', 'CHECKED', null));

    await tester.tap(find.byKey(const ValueKey('review-ask-d')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('review-note')),
      'почему?',
    );
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(box.marks.last, ('d', 'QUESTION', 'почему?'));
  });

  testWidgets('акции: выключатель, правка и удаление на каждой строке', (
    tester,
  ) async {
    final box = PromoBox(previewPromos);
    await pumpSection(
      tester,
      glassWide,
      tab: DashboardTab.promotions,
      body: PromotionsControlTabScreen(
        api: box,
        loadEntities: () async => const [],
      ),
    );
    expect(find.byType(DsSwitch), findsNWidgets(previewPromos.length));
    expect(find.byTooltip('Удалить'), findsNWidgets(previewPromos.length));

    await tester.tap(find.byType(DsSwitch).first);
    await tester.pumpAndSettle();
    expect(box.toggled.single, ('1', false));

    await tester.tap(find.byTooltip('Удалить').first);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('акции: расписание, условие и метки — своими колонками', (
    tester,
  ) async {
    await pumpSection(
      tester,
      glassWide,
      tab: DashboardTab.promotions,
      body: PromotionsControlTabScreen(
        api: PromoBox(previewPromos),
        loadEntities: () async => const [],
      ),
    );
    expect(find.text('Пн–Пт · 14:00–17:00'), findsOneWidget);
    expect(find.text('Пн–Чт · 22:00–02:00'), findsOneWidget);
    expect(find.text('25.12 — 31.12'), findsOneWidget);
    expect(find.text('Каждый день'), findsNWidgets(4));
    expect(find.text('Заказ от 500.00 m'), findsOneWidget);
    // Что даёт акция: суммы — через Money.
    expect(find.text('−10 % · на заказ'), findsOneWidget);
    expect(find.text('−15 % (макс 150.00 m) · на заказ'), findsOneWidget);
    expect(find.text('Цена 65.00 m · на позиции'), findsOneWidget);
    expect(find.text('−50.00 m · на заказ'), findsOneWidget);
    // «Выкл» и «эксклюзив» — метками, а не хвостом строки.
    expect(find.text('эксклюзив'), findsOneWidget);
    expect(find.text('выкл'), findsNWidgets(2));
  });

  for (final size in glassSizes) {
    testWidgets('акции: редактор и выбор цели помещаются в ${sizeTag(size)}', (
      tester,
    ) async {
      await pumpSection(
        tester,
        size,
        tab: DashboardTab.promotions,
        body: PromotionsControlTabScreen(
          api: PromoBox(previewPromos),
          loadEntities: () async => previewPickEntities,
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Кальян по будням'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Процент (−%)'), findsOneWidget);
      // Чёрная «Сохранить»: красная на экране — «Новая акция».
      expect(find.byType(GlassPrimaryButton), findsNothing);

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
      await tester.tap(find.text('Люля-кебаб'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Готово'));
      await tester.pumpAndSettle();
      // Форма вернулась к началу — выбранное лежит ниже.
      await tester.scrollUntilVisible(
        find.text('Люля-кебаб'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(PromotionEditorDrawer),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Люля-кебаб'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

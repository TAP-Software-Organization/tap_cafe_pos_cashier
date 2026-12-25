import 'dart:async';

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
      // Долг сам не выбирается: панель пустая, пока не коснулись строки.
      expect(find.text('Выберите долг в списке'), findsOneWidget);
      expect(find.byType(GlassNumpad), findsNothing);
      // Самый длинный случай: строка с историей и остатком.
      await tester.tap(find.byKey(const ValueKey('debt-row-3')));
      await tester.pumpAndSettle();
      expect(find.text('Погашение долга'), findsOneWidget);
      expect(find.byType(GlassNumpad), findsOneWidget);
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
    // Сам собой долг не выбирается — принимать нечего.
    expect(find.textContaining('Принять'), findsNothing);
    expect(find.text('Выберите долг в списке'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('debt-row-1')));
    await tester.pumpAndSettle();
    expect(find.text('Принять 350.00 m'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('debt-row-3')));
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
    final take = tester.getCenter(find.text('Принять 90.00 m'));
    await tester.tap(find.text('Принять 90.00 m'));
    await tester.pumpAndSettle();
    expect(box.repaid.single, ('3', 'CARD', 90.0));

    // Часть принята: панель снова пустая, с подтверждением; второе касание
    // в ту же точку ничего не шлёт.
    expect(find.byKey(const ValueKey('debt-panel-empty')), findsOneWidget);
    expect(find.text('Принято: 90.00 m'), findsOneWidget);
    expect(find.textContaining('Принять'), findsNothing);
    await tester.tapAt(take);
    await tester.pumpAndSettle();
    expect(box.repaid, hasLength(1));
  });

  testWidgets('долги: после полного платежа чужой долг не выбран', (
    tester,
  ) async {
    final box = DebtBox(previewDebts);
    await pumpSection(
      tester,
      glassWide,
      tab: DashboardTab.debts,
      body: DebtsTabScreen(api: box, canMove: true),
    );
    await tester.tap(find.byKey(const ValueKey('debt-row-1')));
    await tester.pumpAndSettle();
    final take = tester.getCenter(find.text('Принять 350.00 m'));
    await tester.tap(find.text('Принять 350.00 m'));
    await tester.pumpAndSettle();
    expect(box.repaid.single, ('1', 'CASH', 350.0));

    // Погашенный ушёл из списка «не погашены»; следующий (чужой) долг не
    // выбран, панель пустая, плиток действий нет.
    expect(find.byKey(const ValueKey('debt-row-1')), findsNothing);
    expect(find.byKey(const ValueKey('debt-row-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('debt-panel-empty')), findsOneWidget);
    expect(find.text('Принято: 350.00 m'), findsOneWidget);
    expect(find.textContaining('Принять'), findsNothing);
    expect(find.text('Перенести'), findsNothing);
    await tester.tapAt(take);
    await tester.pumpAndSettle();
    expect(box.repaid, hasLength(1));
  });

  testWidgets('долги: два касания в одном кадре — один запрос; пока он идёт, '
      'выбор не меняется, а ошибка бокса не теряется', (tester) async {
    final box = DebtBox(previewDebts)..gate = Completer<void>();
    await pumpSection(
      tester,
      glassWide,
      tab: DashboardTab.debts,
      body: DebtsTabScreen(api: box, canMove: true),
    );
    await tester.tap(find.byKey(const ValueKey('debt-row-1')));
    await tester.pumpAndSettle();

    // Оба касания — до того, как нарисован кадр с выключенной кнопкой.
    final take = tester.getCenter(find.text('Принять 350.00 m'));
    await tester.tapAt(take);
    await tester.tapAt(take);
    await tester.pump();
    expect(box.repaid, hasLength(1));

    // Запрос идёт: строка другого долга выбор не меняет, плитки ждут.
    await tester.tap(
      find.byKey(const ValueKey('debt-row-2')),
      warnIfMissed: false,
    );
    await tester.tap(find.text('Перенести'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Перенести долг'), findsNothing);
    expect(find.text('Погашение долга'), findsOneWidget);
    expect(find.text('Сердар Мередов'), findsOneWidget);

    // Бокс отказал: ошибка видна в той же панели, платёж можно повторить.
    box.failure = Exception('касса закрыта');
    box.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('касса закрыта'), findsOneWidget);
    expect(find.text('Принять 350.00 m'), findsOneWidget);
    expect(box.repaid, hasLength(1));
  });

  testWidgets('гости: несохранённую правку касание другой строки не '
      'выбрасывает', (tester) async {
    final book = GuestBook(previewGuests);
    await pumpSection(
      tester,
      glassWide,
      tab: DashboardTab.guests,
      body: GuestsTabScreen(api: book),
    );
    await tester.tap(find.text('Гульшат'));
    await tester.pumpAndSettle();
    Finder nameField() => find.descendant(
      of: find.byKey(const ValueKey('guest-name')),
      matching: find.byType(TextField),
    );
    await tester.enterText(nameField(), 'Гульшат Н.');
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    // Другая строка: остаёмся на месте, «Сохранить» подсвечена.
    await tester.tap(find.text('Майса'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('guest-unsaved')), findsOneWidget);
    expect(
      tester.widget<TextField>(nameField()).controller!.text,
      'Гульшат Н.',
    );
    expect(book.saved, isEmpty);

    // «×» отбрасывает правку — после этого другая строка открывается.
    await tester.tap(find.byTooltip('Отмена'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Майса'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(nameField()).controller!.text, 'Майса');
  });

  testWidgets('гости: пока гость записывается, выбор не меняется; ошибка '
      'бокса остаётся в панели', (tester) async {
    final book = GuestBook(previewGuests)..gate = Completer<void>();
    await pumpSection(
      tester,
      glassWide,
      tab: DashboardTab.guests,
      body: GuestsTabScreen(api: book),
    );
    await tester.tap(find.text('Гульшат'));
    await tester.pumpAndSettle();
    Finder nameField() => find.descendant(
      of: find.byKey(const ValueKey('guest-name')),
      matching: find.byType(TextField),
    );
    await tester.enterText(nameField(), 'Гульшат Н.');
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    final save = tester.getCenter(find.text('Сохранить'));
    await tester.tapAt(save);
    await tester.tapAt(save);
    await tester.pump();
    expect(book.saved, [('4', 'Гульшат Н.')]);
    // Запрос идёт: на кнопке крутилка, строка и «×» ждут.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Майса'), warnIfMissed: false);
    await tester.tap(find.byTooltip('Отмена'), warnIfMissed: false);
    await tester.pump();
    expect(
      tester.widget<TextField>(nameField()).controller!.text,
      'Гульшат Н.',
    );

    book.failure = Exception('номер занят');
    book.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('номер занят'), findsOneWidget);
    expect(
      tester.widget<TextField>(nameField()).controller!.text,
      'Гульшат Н.',
    );
  });

  testWidgets('на проверке: пока бокс отвечает, на «Проверено» крутилка', (
    tester,
  ) async {
    final box = ReviewBox(previewReview)..gate = Completer<void>();
    await pumpSection(
      tester,
      glassWide,
      tab: DashboardTab.review,
      body: ReviewTabScreen(api: box, now: () => DateTime(2026, 12, 25, 20)),
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.byKey(const ValueKey('review-check-a')));
    await tester.pump();
    expect(box.marks.single.$1, 'a');
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    // Второе касание по занятой кнопке ничего не шлёт.
    await tester.tap(
      find.byKey(const ValueKey('review-check-a')),
      warnIfMissed: false,
    );
    await tester.pump();
    expect(box.marks, hasLength(1));
    box.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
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
    await tester.tap(find.byKey(const ValueKey('debt-row-1')));
    await tester.pumpAndSettle();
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

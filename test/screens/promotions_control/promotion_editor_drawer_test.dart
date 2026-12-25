import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/promotion.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/promotions_control/promotion_editor_drawer.dart';
import 'package:tap_console/screens/promotions_control/promotion_pick_entity.dart';
import 'package:tap_console/screens/promotions_control/promotion_target_picker.dart';
import 'package:tap_console/services/promotions_api_service.dart';
import 'package:flutter/material.dart';
import 'package:tap_console/widgets/glass_text_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

final _entities = <PickEntity>[
  const PickEntity(id: 'cat-1', name: 'Salads', kind: PickKind.category),
  const PickEntity(id: 'cat-2', name: 'Drinks', kind: PickKind.category),
  const PickEntity(id: 'dish-1', name: 'Caesar', kind: PickKind.dish),
  const PickEntity(id: 'dish-2', name: 'Americano', kind: PickKind.dish),
  const PickEntity(id: 'dish-3', name: 'Latte', kind: PickKind.dish),
  const PickEntity(id: 'combo-1', name: 'Business lunch', kind: PickKind.combo),
];

/// Captures the payload the editor would send instead of hitting the network.
class _CapturingApi extends PromotionsApiService {
  Map<String, dynamic>? payload;

  static const _saved = Promotion(
    id: 'saved',
    nameEn: 'saved',
    type: 'PERCENT_OFF',
    scope: 'ORDER',
  );

  @override
  Future<Promotion> create(Map<String, dynamic> body) async {
    payload = body;
    return _saved;
  }

  @override
  Future<Promotion> update(String id, Map<String, dynamic> body) async {
    payload = body;
    return _saved;
  }
}

Future<void> _pumpEditor(
  WidgetTester tester, {
  Promotion? existing,
  PromotionsApiService? api,
}) async {
  tester.view.physicalSize = const Size(1400, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  LanguageProvider.instance.setLanguage('en');

  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: LanguageProvider.instance,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: Align(
            alignment: Alignment.centerRight,
            child: PromotionEditorDrawer(
              api: api ?? PromotionsApiService(),
              entities: _entities,
              existing: existing,
              onClose: (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Scrolls the editor's form until [finder] is on screen.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders a new promotion without layout overflow', (
    tester,
  ) async {
    await _pumpEditor(tester);

    expect(find.text('New promotion'), findsOneWidget);
    // All four discount types are pickable as cards, not hidden in a dropdown.
    expect(find.text('Percent (−%)'), findsOneWidget);
    expect(find.text('Buy X get Y'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('advanced knobs stay collapsed until asked for', (tester) async {
    await _pumpEditor(tester);

    expect(find.text('Priority'), findsNothing);
    await _scrollTo(tester, find.text('Advanced'));
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    expect(find.text('Priority'), findsOneWidget);
  });

  testWidgets('buy-x-get-y splits targets into a condition and a reward', (
    tester,
  ) async {
    await _pumpEditor(tester);

    await tester.tap(find.text('Buy X get Y'));
    await tester.pumpAndSettle();

    expect(find.text('Customer buys'), findsOneWidget);
    expect(find.text('Customer gets'), findsOneWidget);
    // Whole-order scope is not offered for bxgy — it is item-scoped only.
    expect(find.text('Whole order'), findsNothing);
  });

  testWidgets('picker searches the catalog and returns the selection', (
    tester,
  ) async {
    await _pumpEditor(tester);

    await _scrollTo(tester, find.text('Select'));
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();

    expect(find.byType(PromotionTargetPicker), findsOneWidget);

    // Dishes tab, then narrow 3 dishes down to one by name.
    await tester.tap(find.text('Dishes'));
    await tester.pumpAndSettle();
    expect(find.text('Caesar'), findsOneWidget);
    expect(find.text('Latte'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'latt');
    await tester.pumpAndSettle();
    expect(find.text('Caesar'), findsNothing);
    expect(find.text('Latte'), findsOneWidget);

    await tester.tap(find.text('Latte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Back on the form, the pick shows as a chip.
    expect(find.byType(PromotionTargetPicker), findsNothing);
    expect(find.text('Latte'), findsOneWidget);
  });

  testWidgets('switching type in and out of bxgy keeps BUY and GET apart', (
    tester,
  ) async {
    await _pumpEditor(tester);

    await tester.tap(find.text('Buy X get Y'));
    await tester.pumpAndSettle();

    // Pick the condition, then the reward.
    await _scrollTo(tester, find.text('Customer buys'));
    await tester.tap(
      find.descendant(
        of: find
            .ancestor(
              of: find.text('Customer buys'),
              matching: find.byType(Row),
            )
            .first,
        matching: find.text('Select'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dishes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Americano'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await _scrollTo(tester, find.text('Customer gets'));
    await tester.tap(
      find.descendant(
        of: find
            .ancestor(
              of: find.text('Customer gets'),
              matching: find.byType(Row),
            )
            .first,
        matching: find.text('Select'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dishes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Latte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Americano'), findsOneWidget);
    expect(find.text('Latte'), findsOneWidget);

    // Leave bxgy and come back: the old editor reset every role to BUY here,
    // silently turning the reward into another condition and saving a promo
    // that gives nothing away.
    await _scrollTo(tester, find.text('Percent (−%)'));
    await tester.tap(find.text('Percent (−%)'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text('Buy X get Y'));
    await tester.tap(find.text('Buy X get Y'));
    await tester.pumpAndSettle();

    // Each dish is back on the side it was picked for, and neither group is
    // left empty.
    await _scrollTo(tester, find.text('Customer buys'));
    expect(find.text('Americano'), findsOneWidget);
    await _scrollTo(tester, find.text('Customer gets'));
    expect(find.text('Latte'), findsOneWidget);
    expect(find.text('Nothing selected yet'), findsNothing);
  });

  testWidgets('a target missing from the catalog is shown, not dropped', (
    tester,
  ) async {
    await _pumpEditor(
      tester,
      existing: const Promotion(
        id: 'p1',
        nameEn: 'Happy hour',
        type: 'PERCENT_OFF',
        scope: 'ITEMS',
        percent: 20,
        targets: [
          PromotionTarget(role: 'APPLIES', dishId: 'dish-1'),
          PromotionTarget(role: 'APPLIES', dishId: 'dish-deleted'),
        ],
      ),
    );

    await _scrollTo(tester, find.text('Caesar'));
    expect(find.text('Caesar'), findsOneWidget);
    expect(find.text('Dish: no longer in the menu'), findsOneWidget);

    // Saving is refused while the broken target is unresolved, instead of
    // quietly stripping it from the payload.
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Some targets are no longer in the menu — remove or replace them',
      ),
      findsOneWidget,
    );
  });

  testWidgets('an overnight time window is a hint, not an error', (
    tester,
  ) async {
    await _pumpEditor(
      tester,
      existing: const Promotion(
        id: 'p2',
        nameEn: 'Late night',
        type: 'PERCENT_OFF',
        scope: 'ORDER',
        percent: 10,
        timeFromMinutes: 22 * 60,
        timeToMinutes: 2 * 60,
      ),
    );

    await _scrollTo(tester, find.text('From 22:00'));
    expect(find.text('From 22:00'), findsOneWidget);
    expect(find.text('To 02:00'), findsOneWidget);
    expect(
      find.text('The window crosses midnight — that is allowed'),
      findsOneWidget,
    );
  });

  testWidgets('a type switch nulls the previous type\'s value fields', (
    tester,
  ) async {
    final api = _CapturingApi();
    await _pumpEditor(
      tester,
      api: api,
      // Stored as a percentage promotion with a campaign window.
      existing: Promotion(
        id: 'p3',
        nameEn: 'Autumn',
        type: 'PERCENT_OFF',
        scope: 'ORDER',
        percent: 15,
        maxDiscountAmount: 50,
        startsAt: DateTime(2026, 1, 1),
        endsAt: DateTime(2026, 2, 1),
      ),
    );

    // Turn it into a fixed discount and clear the campaign period.
    await tester.tap(find.text('Fixed discount'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(GlassTextField, 'Discount amount *'),
      '7',
    );
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.byTooltip('Reset period'));
    await tester.tap(find.byTooltip('Reset period'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    // Not pumpAndSettle: on success the drawer leaves its save spinner running
    // and expects the host to unmount it, which the stub onClose does not do.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final payload = api.payload;
    expect(payload, isNotNull);
    expect(payload!['type'], 'FIXED_OFF');
    expect(payload['amount'], 7);
    // Sent explicitly as null. Omitting them made the backend merge the stored
    // values back in — a 400 on the type switch, and a period that never
    // cleared.
    expect(payload.containsKey('percent'), isTrue);
    expect(payload['percent'], isNull);
    expect(payload['maxDiscountAmount'], isNull);
    expect(payload.containsKey('startsAt'), isTrue);
    expect(payload['startsAt'], isNull);
    expect(payload['endsAt'], isNull);
    // Order-scope promotions must send an empty target list, not omit it.
    expect(payload['targets'], isEmpty);
  });

  testWidgets('money and percent fields get a decimal point on the pad; '
      'counts and priority stay whole', (tester) async {
    await _pumpEditor(tester);
    TextInputType? typeOf(String label) => tester
        .widget<GlassTextField>(find.widgetWithText(GlassTextField, label))
        .keyboardType;

    expect(typeOf('Discount percent *')?.decimal, isTrue);
    expect(typeOf('Max discount amount (optional)')?.decimal, isTrue);
    await tester.tap(find.text('Fixed discount'));
    await tester.pumpAndSettle();
    expect(typeOf('Discount amount *')?.decimal, isTrue);

    await _scrollTo(tester, find.text('Advanced'));
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text('Priority'));
    expect(typeOf('Min order amount')?.decimal, isTrue);
    expect(typeOf('Usage limit')?.decimal, isFalse);
    expect(typeOf('Priority')?.decimal, isFalse);
  });
}

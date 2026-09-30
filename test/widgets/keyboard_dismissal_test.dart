// The on-screen keyboard belongs to the cashier, not to the app.
//
// On a touch till the operating system draws the keyboard by itself whenever
// a text field holds focus, and it covers the lower half of the console. Every
// test here watches the one signal the platform acts on: what Flutter tells it
// about the text input.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/screens/promotions_control/promotion_pick_entity.dart';
import 'package:tap_console/screens/promotions_control/promotion_target_picker.dart';
import 'package:tap_console/utils/keyboard_dismissal.dart';
import 'package:windows_osk_guard/windows_osk_guard.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

/// The app as `main.dart` assembles it: the same guard and the same observers,
/// so these tests fail when any of them is unwired rather than when a copy of
/// them is.
Widget _app(Widget home) => ChangeNotifierProvider<LanguageProvider>.value(
      value: LanguageProvider.instance,
      child: _bareApp(home),
    );

Widget _bareApp(Widget home) => MaterialApp(
      builder: (context, child) => GlobalTouchKeyboardGuard(
        key: GlobalTouchKeyboardGuard.globalKey,
        child: child ?? const SizedBox.shrink(),
      ),
      navigatorObservers: [
        DismissKeyboardOnPop(),
        KeyboardSuppressingNavigatorObserver(),
      ],
      locale: const Locale('ru'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );

/// A dialog nobody touched open: an arriving order, an alert, a timer.
void Function() _opensADialog = () {};

Widget _tillScreen() => Scaffold(
      body: Builder(
        builder: (context) {
          _opensADialog = () => showDialog<void>(
                context: context,
                builder: (_) => const AlertDialog(content: Text('заказ')),
              );
          return Column(
            children: [
              const TextField(key: Key('notes')),
              ElevatedButton(
                key: const Key('button'),
                onPressed: () {},
                child: const Text('кнопка'),
              ),
            ],
          );
        },
      ),
    );


/// Let the guard's own delayed work run out.
///
/// On Windows the package schedules follow-ups at 100, 150, 250 and 500ms after
/// a tap. A timer still pending when a test ends fails that test on its own, and
/// only on the Windows runner — this drains them everywhere so the two platforms
/// agree.
Future<void> _drainGuardTimers(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 700));
  await tester.pumpAndSettle();
}

void main() {
  _tapDetection();

  testWidgets('touching a button puts the keyboard away', (tester) async {
    await tester.pumpWidget(_app(_tillScreen()));

    await tester.tap(find.byKey(const Key('notes')));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.byKey(const Key('button')));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    await _drainGuardTimers(tester);
  });

  testWidgets(
    'a dialog that opens and closes does not bring the keyboard back',
    (tester) async {
      await tester.pumpWidget(_app(_tillScreen()));

      // The cashier types a note, then folds the keyboard away with its own
      // close button. Nothing tells Flutter, so the field still holds focus.
      await tester.tap(find.byKey(const Key('notes')));
      await tester.pumpAndSettle();
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);

      // An order lands and puts a dialog up without anyone touching the screen,
      // so no pointer passes the handler that would have dropped the focus.
      _opensADialog();
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);

      Navigator.of(tester.element(find.text('заказ'))).pop();
      await tester.pumpAndSettle();

      // Without the observer the popped route hands focus back to the note
      // field and the keyboard climbs over the till on its own.
      expect(tester.testTextInput.isVisible, isFalse);
      await _drainGuardTimers(tester);
    },
  );

  testWidgets('the target picker opens without raising the keyboard', (
    tester,
  ) async {
    LanguageProvider.instance.setLanguage('ru');
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: PromotionTargetPicker(
            entities: const [
              PickEntity(id: 'c1', name: 'Кофе', kind: PickKind.category),
            ],
            initialSelected: const {},
            onDone: (_) {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('Кофе'), findsOneWidget);
    await _drainGuardTimers(tester);
  });
}

/// The half of the decision that only a release build runs.
///
/// `kDebugMode` is a compile-time constant and always true under `flutter test`,
/// so nothing mounted in a widget test can reach the path the till takes. These
/// call the decision directly instead.
void _tapDetection() {
  group('tapLandedOnText', () {
    test('a hit test that found the editable settles it', () {
      expect(
        tapLandedOnText(hitTestEditable: true, widgetTypes: const []),
        isTrue,
      );
    });

    test('a hit test that missed still finds the field in the stack', () {
      // Upstream shipped this case as false in release: the keyboard was taken
      // away from a cashier who had just tapped a field.
      expect(
        tapLandedOnText(
          hitTestEditable: false,
          widgetTypes: const ['Padding', 'SizedBox', 'TextField'],
        ),
        isTrue,
      );
    });

    test('a tagged OskTextField counts', () {
      expect(
        tapLandedOnText(
          hitTestEditable: false,
          widgetTypes: const ['OskTextField'],
        ),
        isTrue,
      );
    });

    test('a button is not something to type into', () {
      expect(
        tapLandedOnText(
          hitTestEditable: false,
          widgetTypes: const ['Padding', 'ElevatedButton', 'InkWell', 'Text'],
        ),
        isFalse,
      );
    });
  });
}

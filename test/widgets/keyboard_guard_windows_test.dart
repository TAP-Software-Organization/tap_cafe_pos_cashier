// The guard's Windows behaviour, checked on whatever machine runs the tests.
//
// Every Windows-only path in the vendored package is reached through
// OskPlatform, so these mount the console's real assembly with that seam
// flipped. Before it existed, the only place this code ran was the Windows CI
// runner, and it took a red build to learn anything.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/utils/keyboard_dismissal.dart';
import 'package:windows_osk_guard/windows_osk_guard.dart';

Widget _app({required List<NavigatorObserver> observers}) => MaterialApp(
      navigatorObservers: observers,
      builder: (context, child) => GlobalTouchKeyboardGuard(
        key: GlobalTouchKeyboardGuard.globalKey,
        child: child ?? const SizedBox.shrink(),
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => Column(
            children: [
              const TextField(key: Key('notes')),
              ElevatedButton(
                key: const Key('button'),
                onPressed: () => _taps++,
                child: const Text('кнопка'),
              ),
            ],
          ),
        ),
      ),
    );

int _taps = 0;

void main() {
  setUp(() {
    _taps = 0;
    OskPlatform.debugIsWindows = true;
  });
  tearDown(() => OskPlatform.debugIsWindows = null);

  testWidgets('a button is still tappable right after the app opens', (
    tester,
  ) async {
    await tester.pumpWidget(_app(observers: const []));
    await tester.pumpAndSettle();

    // The package holds a "navigation lock" after a route transition and wraps
    // the whole app in an AbsorbPointer while it is held. The first route is a
    // transition too, so with its observer wired the console ignored every
    // touch for the first half-second of its life.
    await tester.tap(find.byKey(const Key('button')));
    await tester.pumpAndSettle();

    expect(_taps, 1, reason: 'the tap never reached the button');
    await tester.pump(const Duration(milliseconds: 700));
  });

  testWidgets('nothing in the tree swallows touches', (tester) async {
    await tester.pumpWidget(_app(observers: const []));
    await tester.pumpAndSettle();

    final absorbers = tester
        .widgetList<AbsorbPointer>(find.byType(AbsorbPointer))
        .where((a) => a.absorbing);
    expect(absorbers, isEmpty, reason: 'something is absorbing pointers');
    await tester.pump(const Duration(milliseconds: 700));
  });

  testWidgets('a tap on a field, then on a button, leaves no timer behind', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(observers: <NavigatorObserver>[DismissKeyboardOnPop()]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('notes')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('button')));
    await tester.pumpAndSettle();

    // The guard schedules follow-ups at 100, 150, 250 and 500ms. A timer still
    // pending when the tree is disposed fails the test on its own.
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(_taps, 1);
  });

  testWidgets('no native library: hiding the keyboard returns instead of '
      'recursing', (tester) async {
    await tester.pumpWidget(_app(observers: const []));
    await tester.pumpAndSettle();

    // There is no DLL beside a test binary, so this is the state a till would
    // be in if its plugin failed to load. It used to call itself until the
    // stack ran out.
    expect(TouchBridge.isReady, isFalse);
    expect(() => TouchBridge.setKeyboardVisible(false), returnsNormally);
    expect(() => OskWindowMonitor.hideKeyboard(), returnsNormally);
    await tester.pump(const Duration(milliseconds: 700));
  });
}

import 'package:flutter/material.dart';

/// Keeping the on-screen keyboard off a till that nobody asked to type on.
///
/// A cashier's screen is touch-only, so the operating system draws the keyboard
/// itself the moment a text field holds focus. Most of that is handled by the
/// vendored `windows_osk_guard` (see packages/windows_osk_guard/VENDORED.md),
/// which wraps the app and decides, per tap, whether the keyboard belongs on
/// screen. What is left here is the one case it does not cover.

/// Drops input focus after a dialog or drawer closes.
///
/// Flutter hands focus back to whoever held it before the route opened. If that
/// was a text field — and on this console it usually is, because the drawer was
/// opened from a screen where somebody had been typing — the keyboard reappears
/// with nobody having asked for it. The cashier sees it pop up "from a button
/// press", because the button is what closed the drawer.
///
/// `KeyboardSuppressingNavigatorObserver` from the guard package does not reach
/// this: it acts only `if (route is PageRoute)`, and every dialog and drawer in
/// this console is a [PopupRoute], which is not one. It also unfocuses during
/// the pop, while the restore lands a frame later — so the correction has to
/// wait for the frame rather than run alongside it.
class DismissKeyboardOnPop extends NavigatorObserver {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final focus = FocusManager.instance.primaryFocus;
      // A FocusScopeNode is a whole branch of the tree rather than one field;
      // unfocusing it rebuilds that branch and swallows whatever gesture is in
      // flight.
      if (focus != null && focus is! FocusScopeNode) {
        focus.unfocus();
      }
    });
  }
}

import 'package:flutter/material.dart';

/// Keeping the on-screen keyboard off a till that nobody asked to type on.
///
/// A cashier's screen is touch-only, so the operating system draws the
/// keyboard itself the moment a text field holds focus — and on Windows it
/// covers the lower half of the console. Flutter is happy to leave a field
/// focused long after the cashier has finished with it, so the keyboard
/// climbs back up on its own. These two pieces make the rule explicit:
/// nothing is focused unless the cashier just touched it.

/// Drops input focus when the cashier touches anywhere outside a field.
///
/// Wired in as `MaterialApp.builder`, so it sees every pointer in the app,
/// including the ones inside dialogs and drawers.
Widget dismissKeyboardOnTap(BuildContext context, Widget? child) {
  return Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => _dropInputFocus(),
    child: child ?? const SizedBox.shrink(),
  );
}

/// Drops input focus after a dialog or drawer closes.
///
/// Flutter hands focus back to whoever held it before the route opened. If
/// that was a text field — and on this console it usually is, because the
/// drawer was opened from a screen where somebody had been typing — the
/// keyboard reappears with nobody having asked for it. The cashier sees it
/// pop up "from a button press", because the button is what closed the
/// drawer.
///
/// The restore lands a frame after the pop, so the correction has to wait
/// for it rather than run alongside it.
class DismissKeyboardOnPop extends NavigatorObserver {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) => _dropInputFocus());
  }
}

/// Unfocuses a real input, and only that.
///
/// A [FocusScopeNode] is a whole branch of the tree rather than one field;
/// unfocusing it rebuilds that branch mid-gesture and swallows the tap that
/// started all this.
void _dropInputFocus() {
  final focus = FocusManager.instance.primaryFocus;
  if (focus != null && focus is! FocusScopeNode) {
    focus.unfocus();
  }
}

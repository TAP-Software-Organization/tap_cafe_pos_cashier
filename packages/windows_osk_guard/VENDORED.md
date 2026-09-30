# Vendored copy — windows_osk_guard

Upstream: https://github.com/karsun666/windows_osk_guard, v1.0.1, MIT.
Copied here on 2026-09-30 rather than depended on from pub.

## Why a copy and not a dependency

It runs on cash registers and it drives the till's keyboard. A package with
twelve downloads and an unverified publisher, reaching into an undocumented
Windows COM interface, is not something to pull in by version range and let
update itself. Here it can be read, changed and reviewed like the rest of the
console.

## What it is for

On Windows the touch keyboard climbs back over the screen at every tap once the
cashier has typed anything. That is an engine bug, not ours:
flutter/flutter#99050, open since 2022; the fix, flutter/flutter#193026, is not
merged into any release. Flutter binds the editable TSF document to the window
and never unbinds it, so the OS treats every later tap as a tap into an editor.

This package does not fix that. It lets Windows open the keyboard and closes it
again through `ITipInvocation`, and opens it deliberately when a text field is
actually tapped. A workaround, and it is worth knowing that it is one.

## Changes against upstream

* `lib/windows_osk_guard.dart` — `isTextWidgetInStack` was assigned only inside
  `if (kDebugMode)`, leaving it permanently false in a release build. The till
  ships release, so a missed hit-test would have been read as "not a text field"
  and the keyboard closed under the cashier's hands, with nothing reproducing in
  debug. Both flags are now computed identically in both modes. Marked in the
  source as `TAP fork`.
* `lib/windows_osk_guard.dart` — `TouchBridge.setKeyboardVisible(false)` called
  `OskWindowMonitor.hideKeyboard()` when the native pointer was null, and that
  calls straight back: unbounded mutual recursion, ending in a StackOverflowError
  on Windows whenever the DLL is not loaded. `flutter test` on the Windows runner
  hits it every time — no DLL sits beside the test binary — and a till whose DLL
  failed to load would have died on the first tap outside a text field. There is
  nothing to fall back to, so the fallback is gone and a single line is logged
  instead; `hideKeyboard()` now also checks `isReady`, so the cycle cannot be
  closed from either end.
* `lib/windows_osk_guard.dart` — every `Platform.isWindows` now reads through
  `OskPlatform.isWindows`, which a test can override. Without that seam the
  package's shipping branch ran in exactly one place on earth — the Windows CI
  runner — and each fault in it cost a red build to find. Both faults above were
  ordinary, testable bugs; they were simply unreachable from a Mac.
* `pubspec.yaml` — `publish_to: none`, version suffixed `+tap.1`, and the SDK and
  lint constraints aligned with the console's own.
* `example/` and the Dart template tests are not copied. `windows/test/` is kept
  because the plugin's CMakeLists refers to it; it only builds for the example.

## What of it the console does not use

`KeyboardSuppressingNavigatorObserver` is **not** wired into the app. It sets a
lock on every page transition, and while that lock is held the guard wraps the
whole app in an absorbing `AbsorbPointer` — half a second in which a till does
not react to being touched, including the half second after it starts. It also
acts only `if (route is PageRoute)`, so it skips the dialogs and drawers that
are most of this console's navigation. `DismissKeyboardOnPop`, in the app's own
`lib/utils/keyboard_dismissal.dart`, covers those instead.

`OskTextField` and `OskActionButton` are unused as well; nothing here needs to
be tagged for the guard to recognise it.

## How this gets tested

`flutter test` runs on a Windows runner in CI, and the console's own keyboard
tests mount the guard, so the package's Windows branch is exercised there and
nowhere else. That is not incidental: it is what caught the recursion above, and
it is why those tests are worth keeping even though they look like app tests.

The timings inside the package (100, 150, 250 and 500ms follow-ups) mean a test
that taps must drain them, or it fails on the Windows runner alone with a pending
timer. `_drainGuardTimers` in the console's test does that.

## It does not work alone

Confirmed on a till, 2026-09-30. The guard closing the keyboard after Windows
opens it is only half of the arrangement, and on its own it shows as a flicker
at every tap. The other half is Windows' own auto-invoke being off:

    HKCU\Software\Microsoft\TabletTip\1.7\EnableDesktopModeAutoInvoke = 0

read at sign-in, so it needs a re-login, and set by the installer's "Сенсорная
клавиатура" task. With it off, nothing raises the keyboard by itself — and this
package becomes what actually raises it, through `ITipInvocation`, when a finger
lands in a text field. Remove the package and the cashier can no longer type;
remove the registry value and the flicker comes back.

## Before changing anything here

Behaviour can only be confirmed on a Windows till. Nothing in this package can
be tested on macOS or on the Android tablets — every native call sits behind
`Platform.isWindows` and simply does nothing elsewhere.

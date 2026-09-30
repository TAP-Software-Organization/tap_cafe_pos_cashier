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
* `pubspec.yaml` — `publish_to: none`, version suffixed `+tap.1`, and the SDK and
  lint constraints aligned with the console's own.
* `example/` and the Dart template tests are not copied. `windows/test/` is kept
  because the plugin's CMakeLists refers to it; it only builds for the example.

## Before changing anything here

Behaviour can only be confirmed on a Windows till. Nothing in this package can
be tested on macOS or on the Android tablets — every native call sits behind
`Platform.isWindows` and simply does nothing elsewhere.

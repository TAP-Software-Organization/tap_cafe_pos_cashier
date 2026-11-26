import 'dart:io';

import 'package:flutter/foundation.dart';

/// Puts the keyboard guard's running commentary on disk, on a dev build.
///
/// The till is a GUI process with no console attached, so everything the guard
/// prints goes nowhere anybody can read, and the one machine where the problem
/// happens is not one a debugger can be attached to. Without this the question
/// "who opened the keyboard — Windows or us?" can only be guessed at, and it
/// has been guessed at enough.
///
/// Only the guard's own lines are kept. The API interceptor prints requests
/// with their headers, and those carry the session token; none of that belongs
/// in a file that gets emailed around.
const List<String> _markers = [
  '[OSK',
  '[TouchBridge',
  'OSK MONITOR',
  'OSK POST',
];

/// Whether a line printed by the app belongs in the log file.
///
/// Deliberately a whitelist. The API interceptor prints whole requests,
/// headers included, and a session token written to a file that then gets sent
/// to somebody is a worse problem than the one being diagnosed.
bool oskLogKeeps(String line) => _markers.any(line.contains);

IOSink? _sink;

/// Where the file lands, so it can be named in a message to whoever has to
/// find it.
String? oskLogPath;

/// Off unless a build asks for it:
///
///     flutter build windows --release --dart-define=OSK_LOG=true
///
/// It was on for every dev build while the question "who opens the keyboard?"
/// was open. That question is answered, and a till has no business writing a
/// file on every tap for a problem nobody is currently chasing.
const bool _wanted = bool.fromEnvironment('OSK_LOG');

void enableOskFileLog({required String version}) {
  if (!_wanted || !Platform.isWindows) return;

  try {
    final base =
        Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
    final dir = Directory('$base\\TapConsole');
    if (!dir.existsSync()) dir.createSync(recursive: true);

    final file = File('${dir.path}\\osk-log.txt');
    // A fresh file per run: the interesting part is one reproduction, and an
    // ever-growing log on a till is its own small problem.
    if (file.existsSync()) file.deleteSync();

    _sink = file.openWrite(mode: FileMode.append);
    oskLogPath = file.path;
    _sink!.writeln('=== Zakazet Cashier $version — ${DateTime.now()} ===');

    final previous = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      previous(message, wrapWidth: wrapWidth);
      if (message == null) return;
      if (!oskLogKeeps(message)) return;
      try {
        _sink?.writeln('${DateTime.now().toIso8601String()}  $message');
      } catch (_) {
        // A log that cannot be written must not take the till with it.
      }
    };
  } catch (_) {
    _sink = null;
  }
}

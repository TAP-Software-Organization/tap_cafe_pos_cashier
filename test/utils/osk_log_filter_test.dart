import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/utils/osk_log.dart';

void main() {
  group('what the keyboard log is allowed to keep', () {
    test('the guard\'s own lines', () {
      expect(
        oskLogKeeps('[OSK Guard] Tap detected - Hit-test editable: true'),
        isTrue,
      );
      expect(
        oskLogKeeps('[TouchBridge] Set touch keyboard visibility to: false'),
        isTrue,
      );
      expect(
        oskLogKeeps('⌨️ [OSK MONITOR] Keyboard appeared. OpenedByUs: false'),
        isTrue,
      );
    });

    test('never a request with its headers', () {
      // The interceptor prints these, and they carry the session token. A log
      // file gets emailed; this one must be safe to email.
      expect(
        oskLogKeeps('┌── 🌐 [Orders] REQUEST GET http://10.0.0.5:3000/orders'),
        isFalse,
      );
      expect(
        oskLogKeeps('│  Headers: {Authorization: Bearer eyJhbGciOiJI...}'),
        isFalse,
      );
      expect(oskLogKeeps('│  Body: {"customerPhone":"+99365000001"}'), isFalse);
    });

    test('nor anything else the app happens to print', () {
      expect(oskLogKeeps('Another exception was thrown'), isFalse);
      expect(oskLogKeeps(''), isFalse);
    });
  });
}

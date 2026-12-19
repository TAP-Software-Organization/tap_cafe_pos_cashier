// Монитор клавиатуры спрашивает Windows только тогда, когда клавиатуре есть с
// чего открыться. Раньше он спрашивал 12 раз в секунду весь день.
import 'package:flutter_test/flutter_test.dart';
import 'package:windows_osk_guard/windows_osk_guard.dart';

void main() {
  setUp(() => OskPlatform.debugIsWindows = true);
  tearDown(() => OskPlatform.debugIsWindows = null);

  testWidgets('без касаний — раз в две секунды, после касания — часто', (
    tester,
  ) async {
    var asked = 0;
    final monitor = OskWindowMonitor(
      probe: () {
        asked++;
        return false;
      },
    )..start();

    // Первые полторы секунды после запуска смотрим внимательно.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    asked = 0;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(asked, inInclusiveRange(28, 31), reason: 'минута без касаний');

    asked = 0;
    monitor.poke();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(asked, 10, reason: 'секунда после касания');

    monitor.stop();
    asked = 0;
    await tester.pump(const Duration(seconds: 10));
    expect(asked, 0);
  });

  testWidgets('касания подряд не копят таймеры', (tester) async {
    var asked = 0;
    final monitor = OskWindowMonitor(
      probe: () {
        asked++;
        return false;
      },
    )..start();
    for (var i = 0; i < 20; i++) {
      monitor.poke();
    }
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(asked, 10);
    monitor.stop();
  });

  testWidgets('о появлении говорит один раз, и снова — если открылась опять', (
    tester,
  ) async {
    var visible = false;
    var seen = 0;
    final monitor = OskWindowMonitor(
      probe: () => visible,
      onAppeared: () => seen++,
    )..start();
    await tester.pump(const Duration(milliseconds: 100));
    visible = true;
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(seen, 1);
    visible = false;
    await tester.pump(const Duration(milliseconds: 100));
    visible = true;
    await tester.pump(const Duration(milliseconds: 100));
    expect(seen, 2);
    monitor.stop();
  });
}

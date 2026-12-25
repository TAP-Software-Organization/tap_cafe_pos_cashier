import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/services/settings_api_service.dart';

/// Окно отмены после кухни — настройка филиала, которую знает только новый
/// бокс. Старый поле не отдаёт, и касса не должна ни показывать, ни слать его.
void main() {
  test('reads the window when the box sends it', () {
    final s = BranchSettings.fromJson({'kitchenCancelMinutes': 7});
    expect(s.kitchenCancelMinutes, 7);
  });

  test('an old box says nothing, and nothing is assumed', () {
    final s = BranchSettings.fromJson({});
    expect(s.kitchenCancelMinutes, isNull);
  });

  test('is sent only when given', () {
    expect(settingsPatchBody(), isNot(contains('kitchenCancelMinutes')));
    expect(settingsPatchBody(kitchenCancelMinutes: 0), {
      'kitchenCancelMinutes': 0,
    });
  });

  /// «Официант может отменить блюдо после принятия» (24 дек 2026).
  test(
    'the waiter-cancel switch: read, absent on an old box, sent when given',
    () {
      expect(
        BranchSettings.fromJson({
          'waiterCanCancelAccepted': false,
        }).waiterCanCancelAccepted,
        isFalse,
      );
      expect(BranchSettings.fromJson({}).waiterCanCancelAccepted, isNull);
      expect(settingsPatchBody(), isNot(contains('waiterCanCancelAccepted')));
      expect(settingsPatchBody(waiterCanCancelAccepted: false), {
        'waiterCanCancelAccepted': false,
      });
    },
  );
}

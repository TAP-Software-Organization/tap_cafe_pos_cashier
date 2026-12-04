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
}

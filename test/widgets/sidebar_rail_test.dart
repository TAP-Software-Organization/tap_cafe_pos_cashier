import 'package:baytown_admin/utils/tokens.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the collapsed rail fits the widest thing in it', () {
    // The rail overflowed by exactly one pixel: 12 + 6 + 36 + 6 + 12 came to
    // the full 72, and the right-hand border took one more.
    const brandTile = 36.0;
    const border = 1.0;
    const collapsedPadding = AppSpace.s2 * 2; // both sides
    expect(
      brandTile + collapsedPadding + border,
      lessThanOrEqualTo(AppLayout.sidebarRailWidth),
    );
  });
}

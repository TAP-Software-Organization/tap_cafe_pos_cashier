import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/utils/guest_delay.dart';

void main() {
  test('same rule as the box: ×(1+N/100), up to 5 minutes', () {
    expect(guestMinutes(20, 0), 20);
    expect(guestMinutes(7, 0), 7);
    expect(guestMinutes(20, 50), 30);
    expect(guestMinutes(20, 25), 25);
    expect(guestMinutes(20, 100), 40);
    expect(guestMinutes(20, 15), 25);
    expect(guestMinutes(20, 1), 25);
    expect(guestMinutes(7, 10), 10);
    expect(guestMinutes(10, 999), 40);
  });
}

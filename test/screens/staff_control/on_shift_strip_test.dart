import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/screens/staff_control/on_shift_strip.dart';

/// «Кто сейчас на смене» (card #171): what the till takes from
/// `GET /staff-presence/now`, and what it ignores.
void main() {
  test('reads a person on shift', () {
    final p = OnShiftPerson.fromJson({
      'userId': 'u1',
      'name': 'Aýna',
      'since': '2026-11-29T04:02:00.000Z',
      'lastSeenAt': '2026-11-29T08:40:00.000Z',
      'source': 'auto',
    });
    expect(p, isNotNull);
    expect(p!.name, 'Aýna');
    expect(p.since.toUtc(), DateTime.utc(2026, 11, 29, 4, 2));
  });

  test('a row without a start, or not a row, is skipped', () {
    expect(OnShiftPerson.fromJson({'name': 'x'}), isNull);
    expect(OnShiftPerson.fromJson('nope'), isNull);
  });

  test('an empty name shows as a dash', () {
    expect(
      OnShiftPerson.fromJson({
        'name': '  ',
        'since': '2026-11-29T04:02:00Z',
      })!.name,
      '—',
    );
  });
}

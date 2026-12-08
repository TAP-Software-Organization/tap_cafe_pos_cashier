import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/l10n/permission_texts.dart';
import 'package:tap_console/models/staff_member.dart';
import 'package:tap_console/screens/staff_control/invite_staff_card.dart'
    show readableRoleName;

/// Permissions and roles in words (8 Dec 2026): the staff screens showed raw
/// keys like `orders.waive_service`.
void main() {
  test(
    'every described permission has a title and a line in all four languages',
    () {
      expect(describedPermissions.length, greaterThan(25));
      for (final key in describedPermissions) {
        for (final lang in ['ru', 'tk', 'en', 'tr']) {
          final texts = permissionTextsFor(key, lang)!;
          expect(texts.$1, isNot(key), reason: '$key $lang');
          expect(texts.$1, isNotEmpty, reason: '$key $lang');
          expect(texts.$2, isNotEmpty, reason: '$key $lang hint');
        }
      }
    },
  );

  test('Turkmen is asked for as tk or as the app\'s own tm', () {
    expect(
      permissionTextsFor('orders.debt', 'tm'),
      permissionTextsFor('orders.debt', 'tk'),
    );
  });

  test('a key nobody described is shown as it comes, under its own area', () {
    expect(permissionTextsFor('orders.teleport', 'ru'), isNull);
    expect(permissionGroupOf('orders.teleport', 'Other'), 'orders');
    expect(
      permissionGroupOrder('teleports'),
      greaterThan(permissionGroupOrder('orders')),
    );
  });

  test('an unknown role reads as words, not SCREAMING_CASE', () {
    expect(readableRoleName('NIGHT_GUARD'), 'Night guard');
  });

  test('a box older than 1.1.16 does not say whether a password is set', () {
    final old = StaffMember.fromJson({'id': 'u', 'phone': '+99361000001'});
    expect(old.hasPassword, isNull);
    final current = StaffMember.fromJson({
      'id': 'u',
      'phone': '+99361000001',
      'hasPassword': false,
    });
    expect(current.hasPassword, isFalse);
  });
}

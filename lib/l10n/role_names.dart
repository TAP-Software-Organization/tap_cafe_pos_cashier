import 'package:flutter/widgets.dart';

import 'app_l10n.dart';
import 'permission_texts.dart';

/// A role's name in the app's language — the same words the «Сотрудники»
/// screen shows.
String localizedRoleName(BuildContext context, String roleName) {
  final l10n = l10nOf(context);
  switch (roleName.toUpperCase()) {
    case 'BRANCH_ADMIN':
      return l10n.roleBranchAdmin;
    case 'CASHIER':
      return l10n.roleCashier;
    case 'WAITER':
      return l10n.roleWaiter;
    case 'KITCHEN':
      return l10n.roleKitchen;
    default:
      // The roles added on 8 Dec 2026 (cook, chef, accountant, assistant,
      // storekeeper) and any the cloud adds later: words if we know them,
      // otherwise the name made readable rather than SCREAMING_CASE.
      return knownRoleTitle(context, roleName) ?? readableRoleName(roleName);
  }
}

/// `NIGHT_GUARD` → `Night guard`.
String readableRoleName(String roleName) {
  final words = roleName.replaceAll('_', ' ').trim().toLowerCase();
  if (words.isEmpty) return roleName;
  return words[0].toUpperCase() + words.substring(1);
}

/// The role codes a box sends in `roles` (1.1.28 on). An older box sends
/// none: then the list is empty and only the name shows.
List<String> rolesFromJson(Object? raw) => raw is List
    ? [
        for (final r in raw)
          if (r is String && r.trim().isNotEmpty) r.trim(),
      ]
    : const [];

/// «Официант, Кассир» (Rasul, 9 Dec 2026: the role next to a staff name
/// wherever someone is picked). Empty when there is no role.
String staffRolesLabel(BuildContext context, Iterable<String> roles) {
  final seen = <String>[];
  for (final r in roles) {
    if (r.trim().isEmpty) continue;
    final title = localizedRoleName(context, r);
    if (!seen.contains(title)) seen.add(title);
  }
  return seen.join(', ');
}

/// «Айна · Официант» in one string, for pickers that take plain text.
String staffLabel(BuildContext context, String name, Iterable<String> roles) {
  final r = staffRolesLabel(context, roles);
  return r.isEmpty ? name : '$name · $r';
}

/// A search over staff finds by name, phone, the role code and the role's
/// name in the app's language («офиц» finds the waiters).
bool staffMatches(
  BuildContext context,
  String query, {
  required String name,
  String? phone,
  Iterable<String> roles = const [],
}) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  if (name.toLowerCase().contains(q)) return true;
  if ((phone ?? '').toLowerCase().contains(q)) return true;
  for (final r in roles) {
    if (r.toLowerCase().contains(q) ||
        r.replaceAll('_', ' ').toLowerCase().contains(q) ||
        localizedRoleName(context, r).toLowerCase().contains(q)) {
      return true;
    }
  }
  return false;
}

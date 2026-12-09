import 'package:flutter/material.dart';

import '../l10n/role_names.dart';
import '../utils/colors.dart';

/// «Айна · Официант»: the role muted and a size smaller, next to the name or
/// on a second line in a list. No role — just the name, as before.
class StaffNameText extends StatelessWidget {
  const StaffNameText({
    super.key,
    required this.name,
    required this.roles,
    required this.style,
    this.twoLines = false,
    this.maxLines,
  });

  final String name;
  final Iterable<String> roles;
  final TextStyle style;

  /// Put the role under the name instead of after it.
  final bool twoLines;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final r = staffRolesLabel(context, roles);
    if (r.isEmpty) {
      return Text(name, style: style, maxLines: maxLines, overflow: _overflow);
    }
    final roleStyle = style.copyWith(
      color: AppColors.textTertiary,
      fontWeight: FontWeight.w400,
      fontSize: (style.fontSize ?? 14) * 0.85,
    );
    if (twoLines) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(name, style: style, maxLines: maxLines, overflow: _overflow),
          Text(
            r,
            style: roleStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: name, style: style),
          TextSpan(text: ' · $r', style: roleStyle),
        ],
      ),
      maxLines: maxLines,
      overflow: _overflow,
    );
  }

  TextOverflow? get _overflow =>
      maxLines == null ? null : TextOverflow.ellipsis;
}

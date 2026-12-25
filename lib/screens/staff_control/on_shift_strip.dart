import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/role_names.dart';
import '../../services/auth_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/staff_name.dart';

/// «Кто сейчас на смене» (card #171): the people the box sees at work right
/// now — their app is talking to it over the cafe network, or they pressed
/// «Пришёл». Read from `GET /staff-presence/now` once a minute.
///
/// A box that predates the endpoint answers 404, and then the strip simply
/// is not there: the till works with every box still in use.
class OnShiftStrip extends StatefulWidget {
  const OnShiftStrip({super.key, AuthService? authService})
    : _authService = authService;

  final AuthService? _authService;

  @override
  State<OnShiftStrip> createState() => _OnShiftStripState();
}

class OnShiftPerson {
  const OnShiftPerson({
    required this.name,
    required this.since,
    this.roles = const [],
  });

  final String name;
  final DateTime since;

  /// Role codes (box 1.1.28); empty from an older box.
  final List<String> roles;

  static OnShiftPerson? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final since = DateTime.tryParse('${raw['since']}');
    if (since == null) return null;
    final name = (raw['name'] as String?)?.trim();
    return OnShiftPerson(
      name: name == null || name.isEmpty ? '—' : name,
      since: since.toLocal(),
      roles: rolesFromJson(raw['roles']),
    );
  }
}

class _OnShiftStripState extends State<OnShiftStrip> {
  List<OnShiftPerson>? _people;
  Timer? _timer;

  AuthService get _auth => widget._authService ?? AuthService.instance;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_auth.accessToken == null) return;
    try {
      final res = await _auth.authenticatedDio.get('/staff-presence/now');
      final list = res.data is List ? res.data as List : const [];
      final people = list
          .map(OnShiftPerson.fromJson)
          .whereType<OnShiftPerson>()
          .toList();
      if (mounted) setState(() => _people = people);
    } on DioException {
      // An older box, or the box is away for a moment: show nothing rather
      // than an error over a list that works.
      if (mounted) setState(() => _people = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final people = _people;
    if (people == null) return const SizedBox.shrink();
    final l10n = l10nOf(context);
    String hm(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    return Padding(
      // Стоит между строкой вкладок и карточкой списка; поля экрана уже
      // дал каркас раздела.
      padding: const EdgeInsets.fromLTRB(
        AppSpace.g2,
        0,
        AppSpace.g2,
        AppSpace.g5,
      ),
      child: Wrap(
        spacing: AppSpace.s2,
        runSpacing: AppSpace.s2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            people.isEmpty ? l10n.nobodyOnShift : l10n.onShiftNow,
            style: AppStyle.label.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.ink2,
            ),
          ),
          for (final p in people)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s3,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: AppColors.okSoft,
                borderRadius: AppRadius.all(AppRadius.full),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.ok,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  StaffNameText(
                    name: p.name,
                    roles: p.roles,
                    style: AppStyle.label.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.onShiftSince(hm(p.since)),
                    style: AppStyle.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink2,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

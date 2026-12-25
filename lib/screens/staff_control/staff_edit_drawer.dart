import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../l10n/permission_texts.dart';
import '../../models/staff_member.dart';
import '../../utils/colors.dart';
import '../../utils/phone_input_formatter.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/ds/ds.dart';
import 'invite_staff_card.dart' show localizedRoleName;

/// One person's card: the name on the floor, the phone they sign in with, the
/// role they work under, and a way out of a forgotten PIN.
///
/// There was no way to change any of it. A misspelt name or a new number meant
/// deactivating the account and inviting the person again, and everything they
/// had done stayed behind on the old one — so the same waiter appeared twice
/// in the takings and once in the list of people who still work here.
///
/// Deleting is deliberately the weakest thing on the card: the box refuses it
/// for anyone who has ever closed a bill, and says so. For them the switch in
/// the list is the answer, which stops the account without rewriting history.
class StaffEditDrawer extends StatefulWidget {
  const StaffEditDrawer({super.key, required this.member});

  final StaffMember member;

  @override
  State<StaffEditDrawer> createState() => _StaffEditDrawerState();
}

class _StaffEditDrawerState extends State<StaffEditDrawer> {
  late final TextEditingController _name = TextEditingController(
    text: widget.member.username,
  );
  late final TextEditingController _phone = TextEditingController(
    text: turkmenPhoneDisplay(widget.member.phone),
  );
  final TextEditingController _pin = TextEditingController();
  final TextEditingController _password = TextEditingController();
  late String _roleId = widget.member.roleId;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _pin.dispose();
    _password.dispose();
    super.dispose();
  }

  void _close() =>
      context.read<StaffControlBloc>().add(const StaffControlCloseEdit());

  void _save() {
    final l10n = l10nOfRead(context);
    final name = _name.text.trim();
    if (name.isEmpty) {
      _complain(l10n.enterUsername);
      return;
    }

    final digits = turkmenLocalDigits(_phone.text);
    if (digits.length != TurkmenLocalPhoneFormatter.localDigitsLength) {
      _complain(l10n.enterPhoneNumber);
      return;
    }

    final pin = _pin.text.trim();
    if (pin.isNotEmpty && (pin.length < 4 || pin.length > 6)) {
      _complain(l10n.pinFourDigits);
      return;
    }

    final password = _password.text;
    if (password.isNotEmpty && (password.length < 8 || password.length > 72)) {
      _complain(l10n.staffPasswordLength);
      return;
    }

    final phone = normalizeTurkmenPhone(digits);

    // Only what actually moved is sent. A card opened to read and closed again
    // leaves the account untouched, and an unchanged phone never has to pass
    // the "already taken" check against the account's own number.
    context.read<StaffControlBloc>().add(
      StaffControlSaveStaff(
        userId: widget.member.id,
        username: name == widget.member.username ? null : name,
        phone: phone == widget.member.phone ? null : phone,
        // У человека с несколькими ролями выбора нет, поэтому _roleId равен
        // прежнему и роль в запрос не попадает.
        roleId: _roleId == widget.member.roleId ? null : _roleId,
        newPin: pin.isEmpty ? null : pin,
        newPassword: password.isEmpty ? null : password,
      ),
    );
  }

  void _complain(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _confirmDelete() {
    final l10n = l10nOfRead(context);
    showConfirmDialog(
      context: context,
      title: l10n.deleteStaff,
      message: l10n.deleteStaffConfirm(widget.member.displayName),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.delete,
      confirmIsDestructive: true,
      onConfirm: () => context.read<StaffControlBloc>().add(
        StaffControlDeleteStaff(widget.member.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return Material(
      elevation: 16,
      child: Container(
        width: 480,
        color: AppColors.lightBackground,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.staffCard, style: AppStyle.h3Semibold),
                        const SizedBox(height: 4),
                        Text(
                          widget.member.displayName,
                          style: AppStyle.b2Regular.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _close,
                    icon: const GlassGlyph.of(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: [
                  _field(label: l10n.username, controller: _name),
                  const SizedBox(height: AppSpace.s4),
                  _field(
                    label: l10n.phone,
                    controller: _phone,
                    prefixText: '+993 ',
                    keyboardType: TextInputType.phone,
                    formatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      TurkmenLocalPhoneFormatter(),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s4),
                  ..._roleSection(context),
                  const SizedBox(height: AppSpace.s4),
                  _field(
                    label: l10n.resetPin,
                    controller: _pin,
                    obscure: true,
                    keyboardType: TextInputType.number,
                    formatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    l10n.resetPinHint,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                  // A box older than 1.1.16 neither reports nor takes a
                  // password, so the field is there only when it does.
                  if (widget.member.hasPassword != null) ...[
                    const SizedBox(height: AppSpace.s4),
                    _field(
                      label: l10n.staffNewPassword,
                      controller: _password,
                      obscure: true,
                      formatters: [LengthLimitingTextInputFormatter(72)],
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      widget.member.hasPassword!
                          ? l10n.staffNewPasswordHint
                          : l10n.staffNoPasswordYet,
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpace.s5),
                  BlocBuilder<StaffControlBloc, StaffControlState>(
                    buildWhen: (a, b) => a.error != b.error,
                    builder: (context, state) {
                      if (state.error == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.s4),
                        child: Text(
                          state.error!,
                          style: AppStyle.paraSm.copyWith(
                            color: AppColors.textError,
                          ),
                        ),
                      );
                    },
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: DsButton(
                      label: l10n.deleteStaff,
                      icon: Icons.delete_outline,
                      size: DsButtonSize.sm,
                      onPressed: _confirmDelete,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.borderDefault)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  DsButton(label: l10n.cancel, onPressed: _close),
                  const SizedBox(width: AppSpace.s3),
                  BlocBuilder<StaffControlBloc, StaffControlState>(
                    buildWhen: (a, b) => a.isSaving != b.isSaving,
                    builder: (context, state) => DsButton.primary(
                      label: l10n.save,
                      busy: state.isSaving,
                      onPressed: state.isSaving ? null : _save,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Роль человека: выбор — или честный список, когда выбирать нельзя.
  ///
  /// Бокс отдаёт строку на каждое назначение, и в одном филиале человек может
  /// держать две роли сразу — у Алтына так работает управляющий (BRANCH_ADMIN
  /// и STOREKEEPER). Поменять одну из них из кассы нельзя: `PATCH /staff/:id`
  /// ищет назначение через `findFirst` по userId+branchId, то есть правит
  /// случайное из двух. Пока это не починят в боксе, карточка показывает обе
  /// роли и не предлагает выбор — лучше ничего, чем молча переписать не ту.
  List<Widget> _roleSection(BuildContext context) {
    final l10n = l10nOf(context);
    final roles = widget.member.roles;

    if (roles.length > 1) {
      return [
        Text(
          l10n.staffRoles,
          style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
        ),
        const SizedBox(height: AppSpace.s2),
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s2,
          children: [
            for (final role in roles)
              DsBadge(label: localizedRoleName(context, role.name)),
          ],
        ),
        const SizedBox(height: AppSpace.s2),
        Text(
          l10n.staffManyRolesLocked,
          style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
        ),
      ];
    }

    return [
      DsPickerField<String>(
        label: l10n.role,
        hint: l10n.selectRole,
        selected: _roleId,
        options: [
          for (final role in context.read<StaffControlBloc>().state.roles)
            DsPickerOption(
              value: role.id,
              label: localizedRoleName(context, role.name),
            ),
        ],
        onSelected: (id) => setState(() => _roleId = id),
      ),
      ..._roleHint(context),
    ];
  }

  /// One line under the picker on what the chosen role is for.
  List<Widget> _roleHint(BuildContext context) {
    final roles = context.read<StaffControlBloc>().state.roles;
    final name = roles.where((r) => r.id == _roleId).map((r) => r.name);
    final hint = name.isEmpty ? '' : roleHint(context, name.first);
    if (hint.isEmpty) return const [];
    return [
      const SizedBox(height: AppSpace.s2),
      Text(
        hint,
        style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
      ),
    ];
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    String? prefixText,
    bool obscure = false,
    TextInputType? keyboardType,
    List<TextInputFormatter>? formatters,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      inputFormatters: formatters,
      style: AppStyle.b2Medium,
      decoration: InputDecoration(
        labelText: label,
        prefixText: prefixText,
        fillColor: AppColors.white,
        filled: true,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.borderSubtle),
        ),
      ),
    );
  }
}

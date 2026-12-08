import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../l10n/permission_texts.dart';
import '../../models/iam_role.dart';
import '../../utils/colors.dart';
import '../../utils/phone_input_formatter.dart';
import '../../utils/style.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/buttons.dart';

class InviteStaffCard extends StatefulWidget {
  const InviteStaffCard({super.key, required this.roles});

  final List<IamRole> roles;

  @override
  State<InviteStaffCard> createState() => _InviteStaffCardState();
}

class _InviteStaffCardState extends State<InviteStaffCard> {
  final _phoneController = TextEditingController();
  final _usernameController = TextEditingController();
  final _pinController = TextEditingController();
  String? _selectedRoleId;

  @override
  void initState() {
    super.initState();
    if (widget.roles.isNotEmpty) {
      _selectedRoleId = widget.roles.first.id;
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _usernameController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final bloc = context.read<StaffControlBloc>();
    if (bloc.state.isSaving) return;

    final localDigits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (localDigits.length != TurkmenLocalPhoneFormatter.localDigitsLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).enterPhoneNumber)),
      );
      return;
    }

    final username = _usernameController.text.trim();
    if (username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).enterUsername)),
      );
      return;
    }

    final pin = _pinController.text.trim();
    if (pin.length < 4 || pin.length > 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).enterInitialPin)),
      );
      return;
    }

    final roleId = _selectedRoleId;
    if (roleId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10nOfRead(context).selectRole)));
      return;
    }

    context.read<StaffControlBloc>().add(
      StaffControlInviteStaff(
        phone: normalizeTurkmenPhone(localDigits),
        username: username,
        roleId: roleId,
        initialPin: pin,
      ),
    );

    await bloc.stream.firstWhere((state) => !state.isSaving);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10nOf(context).addStaff, style: AppStyle.h3Semibold),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _phoneField()),
              const SizedBox(width: 12),
              Expanded(child: _usernameField()),
              const SizedBox(width: 12),
              Expanded(child: _roleField()),
              const SizedBox(width: 12),
              SizedBox(width: 140, child: _pinField()),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppButton.secondary(
                onPressed: () => context.read<StaffControlBloc>().add(
                  const StaffControlHideInviteForm(),
                ),
                text: l10nOf(context).cancel,
                style: AppStyle.b1Semibold,
                color: AppColors.backgroundDefault,
                boxShadow: [],
                padding: const EdgeInsets.symmetric(
                  horizontal: 23,
                  vertical: 8,
                ),
              ),
              const SizedBox(width: 12),
              BlocBuilder<StaffControlBloc, StaffControlState>(
                buildWhen: (previous, current) =>
                    previous.isSaving != current.isSaving,
                builder: (context, state) {
                  return AppButton.primary(
                    onPressed: state.isSaving ? () {} : _submit,
                    text: l10nOf(context).save,
                    style: AppStyle.b1Semibold,
                    boxShadow: [],
                    padding: const EdgeInsets.symmetric(
                      horizontal: 38,
                      vertical: 8,
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _phoneField() {
    return TextField(
      controller: _phoneController,
      keyboardType: TextInputType.phone,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        TurkmenLocalPhoneFormatter(),
      ],
      decoration: InputDecoration(
        labelText: l10nOf(context).phone,
        prefixText: '+993 ',
        fillColor: AppColors.white,
        filled: true,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      style: AppStyle.b2Medium,
    );
  }

  Widget _usernameField() {
    return TextField(
      controller: _usernameController,
      decoration: InputDecoration(
        labelText: l10nOf(context).username,
        fillColor: AppColors.white,
        filled: true,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      style: AppStyle.b2Medium,
    );
  }

  Widget _roleField() {
    return DsPickerField<String>(
      label: l10nOf(context).role,
      hint: l10nOf(context).role,
      selected: _selectedRoleId,
      options: [
        for (final role in widget.roles)
          DsPickerOption(
            value: role.id,
            label: localizedRoleName(context, role.name),
          ),
      ],
      onSelected: (id) => setState(() => _selectedRoleId = id),
    );
  }

  Widget _pinField() {
    return TextField(
      controller: _pinController,
      obscureText: true,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      decoration: InputDecoration(
        labelText: l10nOf(context).initialPin,
        fillColor: AppColors.white,
        filled: true,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      style: AppStyle.b2Medium,
    );
  }
}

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

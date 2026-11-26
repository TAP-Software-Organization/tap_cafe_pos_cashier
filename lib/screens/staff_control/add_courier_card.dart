import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../models/courier.dart';
import '../../utils/colors.dart';
import '../../utils/phone_input_formatter.dart';
import '../../utils/style.dart';
import '../../widgets/courier_labels.dart';
import '../../widgets/ds/ds.dart';

/// Taking a courier on.
///
/// A password, not a PIN: a courier signs in to a phone app of their own
/// against the cloud, and the account created here syncs up so that number
/// works there. Everyone else on this screen signs in at a till with a PIN.
class AddCourierCard extends StatefulWidget {
  const AddCourierCard({super.key});

  @override
  State<AddCourierCard> createState() => _AddCourierCardState();
}

class _AddCourierCardState extends State<AddCourierCard> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  CourierVehicle _vehicle = CourierVehicle.bike;
  bool _showPassword = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final bloc = context.read<CouriersBloc>();
    if (bloc.state.isSaving) return;
    final l10n = l10nOfRead(context);
    final messenger = ScaffoldMessenger.of(context);

    if (_nameController.text.trim().isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.enterUsername)));
      return;
    }

    final localDigits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (localDigits.length != TurkmenLocalPhoneFormatter.localDigitsLength) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.enterPhoneNumber)));
      return;
    }

    if (_passwordController.text.length < 4) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.courierPasswordTooShort)),
      );
      return;
    }

    bloc.add(
      CouriersCreate(
        name: _nameController.text.trim(),
        phone: normalizeTurkmenPhone(localDigits),
        password: _passwordController.text,
        vehicle: _vehicle,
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
          Text(l10nOf(context).addCourier, style: AppStyle.h3Semibold),
          const SizedBox(height: 4),
          Text(
            l10nOf(context).addCourierNote,
            style: AppStyle.b3Medium.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _nameField()),
              const SizedBox(width: 12),
              Expanded(child: _phoneField()),
              const SizedBox(width: 12),
              Expanded(child: _passwordField()),
              const SizedBox(width: 12),
              Expanded(child: _vehicleField()),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              DsButton(
                label: l10nOf(context).cancel,
                onPressed: () => context.read<CouriersBloc>().add(
                  const CouriersHideAddForm(),
                ),
              ),
              const SizedBox(width: 12),
              BlocBuilder<CouriersBloc, CouriersState>(
                buildWhen: (previous, current) =>
                    previous.isSaving != current.isSaving,
                builder: (context, state) => DsButton.primary(
                  label: l10nOf(context).save,
                  busy: state.isSaving,
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String label, {String? prefix, Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixText: prefix,
      suffixIcon: suffix,
      fillColor: AppColors.white,
      filled: true,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.borderSubtle),
      ),
    );
  }

  Widget _nameField() {
    return TextField(
      controller: _nameController,
      decoration: _decoration(l10nOf(context).courierName),
      style: AppStyle.b2Medium,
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
      decoration: _decoration(l10nOf(context).courierPhone, prefix: '+993 '),
      style: AppStyle.b2Medium,
    );
  }

  Widget _passwordField() {
    return TextField(
      controller: _passwordController,
      obscureText: !_showPassword,
      decoration: _decoration(
        l10nOf(context).courierPassword,
        // Read back out loud to the courier standing at the counter, so it
        // has to be legible for a moment.
        suffix: IconButton(
          icon: Icon(
            _showPassword
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            size: 18,
            color: AppColors.textTertiary,
          ),
          onPressed: () => setState(() => _showPassword = !_showPassword),
        ),
      ),
      style: AppStyle.b2Medium,
    );
  }

  Widget _vehicleField() {
    return DsPickerField<CourierVehicle>(
      label: l10nOf(context).courierVehicle,
      hint: l10nOf(context).courierVehicle,
      selected: _vehicle,
      options: [
        for (final vehicle in CourierVehicle.values)
          DsPickerOption(value: vehicle, label: vehicleLabel(context, vehicle)),
      ],
      onSelected: (vehicle) => setState(() => _vehicle = vehicle),
    );
  }
}

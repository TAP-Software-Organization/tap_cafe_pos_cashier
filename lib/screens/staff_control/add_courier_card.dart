import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/blocs.dart';
import '../../l10n/app_l10n.dart';
import '../../models/courier.dart';
import '../../utils/colors.dart';
import '../../utils/phone_input_formatter.dart';
import '../../utils/style.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/courier_labels.dart';

/// Taking a courier on: a phone, a name, and what they drive. No PIN — a
/// courier does not sign in to anything on this till, and asking for one
/// would only invent a credential nobody uses.
class AddCourierCard extends StatefulWidget {
  const AddCourierCard({super.key});

  @override
  State<AddCourierCard> createState() => _AddCourierCardState();
}

class _AddCourierCardState extends State<AddCourierCard> {
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  CourierVehicle _vehicle = CourierVehicle.bike;

  @override
  void dispose() {
    _phoneController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final bloc = context.read<CouriersBloc>();
    if (bloc.state.isSaving) return;

    final localDigits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (localDigits.length != TurkmenLocalPhoneFormatter.localDigitsLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10nOfRead(context).enterPhoneNumber)),
      );
      return;
    }

    bloc.add(
      CouriersCreate(
        phone: normalizeTurkmenPhone(localDigits),
        username: _nameController.text.trim(),
        vehicleType: _vehicle,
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
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _phoneField()),
              const SizedBox(width: 12),
              Expanded(child: _nameField()),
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
                onPressed: () =>
                    context.read<CouriersBloc>().add(const CouriersHideAddForm()),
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

  InputDecoration _decoration(String label, {String? prefix}) {
    return InputDecoration(
      labelText: label,
      prefixText: prefix,
      fillColor: AppColors.white,
      filled: true,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.borderSubtle),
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
      decoration: _decoration(l10nOf(context).courierPhone, prefix: '+993 '),
      style: AppStyle.b2Medium,
    );
  }

  Widget _nameField() {
    return TextField(
      controller: _nameController,
      decoration: _decoration(l10nOf(context).courierName),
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

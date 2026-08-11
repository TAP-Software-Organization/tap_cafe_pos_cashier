import 'package:flutter/services.dart';

/// Formats local Turkmen digits as `## ######` for display.
/// The `+993` prefix is shown separately in the UI.
class TurkmenLocalPhoneFormatter extends TextInputFormatter {
  static const int localDigitsLength = 8;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > localDigitsLength
        ? digits.substring(0, localDigitsLength)
        : digits;

    final buffer = StringBuffer();
    for (var index = 0; index < limited.length; index++) {
      if (index == 2) {
        buffer.write(' ');
      }
      buffer.write(limited[index]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

String normalizeTurkmenPhone(String localDigits) {
  final digits = localDigits.replaceAll(RegExp(r'\D'), '');
  if (digits.length != TurkmenLocalPhoneFormatter.localDigitsLength) {
    throw FormatException('Phone number must contain 8 digits after +993.');
  }
  return '+993$digits';
}

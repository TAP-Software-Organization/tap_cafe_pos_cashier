import 'package:flutter/services.dart';

/// Formats local Turkmen digits as `## ######` for display.
/// The `+993` prefix is shown separately in the UI.
class TurkmenLocalPhoneFormatter extends TextInputFormatter {
  static const int localDigitsLength = 8;

  /// Те же `## ######`, но для номера, который кассе подставили, а не
  /// набрали: подсказка гостя должна лечь в поле ровно так, как легла бы
  /// из-под пальца.
  static String format(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > localDigitsLength
        ? digits.substring(0, localDigitsLength)
        : digits;
    final buffer = StringBuffer();
    for (var index = 0; index < limited.length; index++) {
      if (index == 2) buffer.write(' ');
      buffer.write(limited[index]);
    }
    return buffer.toString();
  }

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

/// Номер в том виде, в каком его хранят: `+993` и восемь цифр.
///
/// Пока цифр меньше восьми — отдаёт то, что набрано. Касса пишет номер в
/// заказ по букве, а кассир набирает его по одной цифре, и падать на каждой
/// промежуточной нельзя: [normalizeTurkmenPhone] для готового номера, этот —
/// для поля, в котором ещё печатают.
///
/// Без него лист заказа клал в корзину ровно то, что показывала маска —
/// `62 363231`, без кода страны, — и заказ с кассы уезжал с таким номером,
/// тогда как тот же номер с гостевого сайта приходил как `+99362363231`.
String turkmenPhoneOrPartial(String input) {
  final digits = input.replaceAll(RegExp(r'\D'), '');
  return digits.length == TurkmenLocalPhoneFormatter.localDigitsLength
      ? '+993$digits'
      : digits;
}

/// Местные цифры хранимого номера — то, что показывают в поле под маской.
String turkmenLocalDigits(String stored) {
  var digits = stored.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('993') &&
      digits.length > TurkmenLocalPhoneFormatter.localDigitsLength) {
    digits = digits.substring(3);
  }
  if (digits.length > TurkmenLocalPhoneFormatter.localDigitsLength) {
    digits = digits.substring(
      digits.length - TurkmenLocalPhoneFormatter.localDigitsLength,
    );
  }
  return digits;
}

/// Хранимый номер, разбитый маской `## ######`, — для начального значения
/// поля: форматтер правит только то, что набирают руками.
String turkmenPhoneDisplay(String stored) {
  final digits = turkmenLocalDigits(stored);
  if (digits.length <= 2) return digits;
  return '${digits.substring(0, 2)} ${digits.substring(2)}';
}

/// Набран ли номер целиком — то есть можно ли по нему позвонить.
bool isFullTurkmenPhone(String? stored) =>
    turkmenLocalDigits(stored ?? '').length ==
    TurkmenLocalPhoneFormatter.localDigitsLength;

/// Money formatting for the console.
///
/// Prices used to be printed inline with either `TMT` or `man` depending on the
/// screen. The design labels the whole console TMT, so that is the one form.
class Money {
  const Money._();

  /// ISO code shown after an amount.
  static const String currency = 'TMT';

  /// `12.00 TMT`.
  static String format(num amount) => '${amount.toStringAsFixed(2)} $currency';

  /// `12.00` — for places that render the currency separately, such as a
  /// text field with a suffix.
  static String amount(num value) => value.toStringAsFixed(2);

  /// `+3.00 TMT`, for an extra or a modifier that adds to the line.
  static String addition(num value) => '+${format(value)}';
}

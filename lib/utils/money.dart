// Kept in step by hand with the copy in the sibling app: the guest tablet
// and the till are meant to look like one product, so a token changed here
// is changed there too.
/// Money formatting for the guest tablet.
///
/// Every price on this screen used to be assembled at the call site, and five
/// of the dozen places drifted onto a different currency label than the rest —
/// the menu card said `man` while the drawer it opened said `TMT`. There is
/// one form now, and it lives here.
///
/// Kept in step with `Money` in the console app deliberately: a guest looking
/// at the tablet and a cashier looking at the same order should read the same
/// figure written the same way.
class Money {
  const Money._();

  /// ISO code shown after an amount.
  static const String currency = 'TMT';

  /// `12.00 TMT`.
  static String format(num amount) => '${amount.toStringAsFixed(2)} $currency';

  /// `12.00` — for places that render the currency separately, or none at
  /// all, such as the value inside a text field.
  static String amount(num value) => value.toStringAsFixed(2);

  /// `+3.00 TMT`, for an extra or a combo option that adds to the line.
  static String addition(num value) => '+${format(value)}';
}

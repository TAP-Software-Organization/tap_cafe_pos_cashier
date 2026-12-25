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

  /// Знак маната после суммы.
  ///
  /// Не ISO-код: «TMT» — это для переводов и банковских выписок, а в зале
  /// манат пишут одной буквой, как на ценнике. Три заглавных после каждой
  /// цены — это ещё и три лишних знака в карточке, которой ширины и так в
  /// обрез.
  static const String currency = 'm';

  /// Сумма для показа на экране: `12 m`, `12.50 m`.
  ///
  /// Решение владельца (25.12.2026): если копейки нулевые — показываем целое
  /// число, если нет — два знака. Одного знака не бывает: `12.5` → `12.50`.
  /// Это только показ. Расчёты, хранение, обмен с боксом и печать чеков и
  /// отчётов сюда не ходят и остаются с двумя знаками.
  static String format(num amount) => '${Money.amount(amount)} $currency';

  /// `12` или `12.50` — сумма без знака валюты, для мест, где он стоит
  /// отдельно или не нужен.
  static String amount(num value) {
    final String fixed = value.toStringAsFixed(2);
    if (!fixed.endsWith('.00')) return fixed;
    final String whole = fixed.substring(0, fixed.length - 3);
    // −0.001 округляется до «-0.00»; минус перед нулём на экране не нужен.
    return whole == '-0' ? '0' : whole;
  }

  /// `12.00` — всегда два знака: начальное значение поля ввода суммы и всё,
  /// что потом разбирается обратно в число.
  static String input(num value) => value.toStringAsFixed(2);

  /// Приводит к виду показа сумму, пришедшую строкой (`"12.00"` → `12`).
  /// Что не разбирается как число, возвращается как есть.
  static String amountOf(String raw) {
    final num? parsed = num.tryParse(raw.trim());
    return parsed == null ? raw : amount(parsed);
  }

  /// `+3 m`, for an extra or a combo option that adds to the line.
  static String addition(num value) => '+${format(value)}';
}

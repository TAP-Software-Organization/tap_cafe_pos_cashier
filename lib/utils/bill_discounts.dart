import 'snapshot_name.dart';

/// What the money came off for, as lines a guest can read.
///
/// The same rule as the printed receipt's
/// (`tap_cafe_pos_local_backend/src/modules/orders/bill-discounts.ts`), and
/// written out twice because there is no code these two share. If one of them
/// changes, the other has to: a bill that disagrees with the paper it prints
/// is worse than either of them being vague.
///
/// The rule: a named line per promotion that took money off, then whatever the
/// promotions do not explain — a cashier's own discount, usually — on a plain
/// line, so the figures add up to the total beside them.
class DiscountLine {
  const DiscountLine(this.label, this.amount);

  final String label;
  final double amount;
}

class AppliedPromotion {
  const AppliedPromotion({
    required this.name,
    required this.amount,
    this.nameRu,
    this.nameTm,
  });

  /// The name the promotion had when it applied — English, which every
  /// promotion has.
  final String name;

  /// The same, in the languages it had at that moment. Null when it had none,
  /// or when the order came over sync from a server older than the columns.
  final String? nameRu;
  final String? nameTm;

  final double amount;

  /// Which of the three to put on the bill. No catalog to fall back on: a
  /// promotion that has since been renamed must not rewrite a bill, which is
  /// the whole reason the name was snapshotted.
  String nameForLang(String lang) =>
      resolveSnapshotName(lang, name, nameRu, nameTm, () => null);
}

List<DiscountLine> discountLines({
  required double discountTotal,
  required List<AppliedPromotion> promotions,
  required String plainLabel,
}) {
  final total = _cents(discountTotal);
  if (total <= 0) return const [];

  final named = [
    for (final p in promotions)
      if (_cents(p.amount) > 0 && p.name.trim().isNotEmpty)
        DiscountLine(p.name.trim(), _cents(p.amount)),
  ];

  final accounted = _cents(named.fold<double>(0, (sum, l) => sum + l.amount));
  final rest = _cents(total - accounted);

  // The ledger claims more than the bill took off. Say one honest thing rather
  // than several confident wrong ones.
  if (rest < 0) return [DiscountLine(plainLabel, total)];

  return [...named, if (rest > 0) DiscountLine(plainLabel, rest)];
}

/// Money, to the cent, away from binary floating point's own opinion.
double _cents(double value) => (value * 100).roundToDouble() / 100;

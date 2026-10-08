import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/utils/bill_discounts.dart';

/// The console's half of the rule the printed receipt follows. Written out
/// twice because there is no code the two share, so this suite exists to make
/// a divergence fail here rather than on a guest's paper.
void main() {
  const plain = 'Скидка';

  List<(String, double)> lines({
    required double total,
    List<AppliedPromotion> promotions = const [],
  }) => discountLines(
    discountTotal: total,
    promotions: promotions,
    plainLabel: plain,
  ).map((l) => (l.label, l.amount)).toList();

  test('names the promotion that took the money off', () {
    expect(
      lines(
        total: 8.40,
        promotions: const [AppliedPromotion(name: '10% завтрак', amount: 8.40)],
      ),
      [('10% завтрак', 8.40)],
    );
  });

  test('gives each promotion its own line', () {
    expect(
      lines(
        total: 13,
        promotions: const [
          AppliedPromotion(name: '10% завтрак', amount: 8),
          AppliedPromotion(name: 'Кофе в подарок', amount: 5),
        ],
      ),
      [('10% завтрак', 8.0), ('Кофе в подарок', 5.0)],
    );
  });

  test('accounts for money no promotion explains', () {
    // A cashier took five off by hand. Without this line the bill's figures
    // would not add up to the bill's own total.
    expect(
      lines(
        total: 13,
        promotions: const [AppliedPromotion(name: '10% завтрак', amount: 8)],
      ),
      [('10% завтрак', 8.0), (plain, 5.0)],
    );
  });

  test('says nothing when nothing came off', () {
    expect(lines(total: 0), isEmpty);
  });

  test('falls back to one honest line when the ledger claims more', () {
    // Which is what a split bill looks like: the ledger covers the whole
    // order, the discount in front of this guest does not.
    expect(
      lines(
        total: 5,
        promotions: const [AppliedPromotion(name: '10% завтрак', amount: 8)],
      ),
      [(plain, 5.0)],
    );
  });

  test('ignores a promotion that took nothing off', () {
    expect(
      lines(
        total: 8,
        promotions: const [
          AppliedPromotion(name: '10% завтрак', amount: 8),
          AppliedPromotion(name: 'Пустая акция', amount: 0),
        ],
      ),
      [('10% завтрак', 8.0)],
    );
  });

  test('keeps the cents honest across several promotions', () {
    // 0.1 + 0.2 is not 0.3 in binary, and a stray cent prints an extra line
    // claiming the bill does not add up.
    expect(
      lines(
        total: 0.30,
        promotions: const [
          AppliedPromotion(name: 'A', amount: 0.10),
          AppliedPromotion(name: 'B', amount: 0.20),
        ],
      ),
      [('A', 0.10), ('B', 0.20)],
    );
  });
}

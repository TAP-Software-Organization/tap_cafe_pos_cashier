import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/pos_order.dart';
import '../providers/providers.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Picks what goes on this bill.
///
/// Most bills are the whole order and everything starts ticked, so the common
/// case is still one press. A table splitting it unticks the half the other
/// party is paying for; those dishes stay on the order and get their own paper
/// afterwards.
///
/// A line of three coffees can be split too — the stepper takes one or two of
/// them onto this bill and leaves the rest.
class BillPickerDrawer extends StatefulWidget {
  const BillPickerDrawer({super.key, required this.order});

  final PosOrder order;

  @override
  State<BillPickerDrawer> createState() => _BillPickerDrawerState();
}

class _BillPickerDrawerState extends State<BillPickerDrawer> {
  /// itemId → how many of that line go on this bill.
  ///
  /// Opens on what has not been on a paper yet. The first bill is the whole
  /// order, so that is still everything; asking for the rest afterwards opens
  /// with the rest already ticked, and the cashier does not have to remember
  /// what the first paper held.
  late final Map<String, int> _picked = {
    for (final item in _billable) item.id: _defaultFor(item),
  };

  /// Whether anything on this order has never been billed. When nothing has,
  /// this is a reprint and every line starts on again.
  late final bool _anythingLeft = _billable.any((i) => i.unbilledQuantity > 0);

  int _defaultFor(PosOrderItem item) =>
      _anythingLeft ? item.unbilledQuantity : item.quantity;

  bool _busy = false;
  String? _error;

  /// A written-off or refused dish is not on the bill, so it is not something
  /// to choose either.
  List<PosOrderItem> get _billable =>
      widget.order.items.where((i) => i.billed).toList();

  int get _chosenCount =>
      _picked.values.fold(0, (sum, quantity) => sum + quantity);

  bool get _isWholeOrder =>
      _billable.every((i) => _picked[i.id] == i.quantity);

  /// What this bill comes to, as the server will work it out: the chosen food,
  /// less its share of the discount, plus service on what is left.
  ///
  /// Shown so the cashier is not printing blind. The figure that gets charged
  /// is still the server's — this only has to agree with it.
  double get _estimate {
    final order = widget.order;
    final food = _billable.fold<double>(
      0,
      (sum, item) => sum + item.unitPrice * (_picked[item.id] ?? 0),
    );
    if (order.subtotal <= 0) return food;

    final share = food / order.subtotal;
    final discount = _isWholeOrder
        ? order.discountTotal
        : order.discountTotal * share;
    final service = order.serviceChargePercent != null
        ? (food - discount) * order.serviceChargePercent! / 100
        : 0;
    final delivery = _isWholeOrder ? order.deliveryFee : 0;
    return food - discount + service + delivery;
  }

  void _setQuantity(PosOrderItem item, int quantity) {
    setState(() {
      _picked[item.id] = quantity.clamp(0, item.quantity);
    });
  }

  /// The billable lines, grouped by the trip they came on.
  List<({int round, List<PosOrderItem> items})> get _rounds {
    final byRound = <int, List<PosOrderItem>>{};
    for (final item in _billable) {
      byRound.putIfAbsent(item.roundNumber, () => []).add(item);
    }
    final numbers = byRound.keys.toList()..sort();
    return [for (final n in numbers) (round: n, items: byRound[n]!)];
  }

  bool get _severalRounds => _rounds.length > 1;

  /// Whether a round is wholly on the bill, wholly off, or partly — the
  /// tri-state a group checkbox needs.
  bool? _roundState(List<PosOrderItem> items) {
    final full = items.any((i) => i.unbilledQuantity > 0)
        ? (PosOrderItem i) => i.unbilledQuantity
        : (PosOrderItem i) => i.quantity;
    final on = items.where((i) => (_picked[i.id] ?? 0) == full(i)).length;
    final off = items.where((i) => (_picked[i.id] ?? 0) == 0).length;
    if (on == items.length) return true;
    if (off == items.length) return false;
    return null;
  }

  /// Off if any of it is on, otherwise all of it on — the way a group
  /// checkbox is expected to behave.
  void _toggleRound(List<PosOrderItem> items) {
    final anyOn = items.any((i) => (_picked[i.id] ?? 0) > 0);
    // A round with something left goes back on as what is left of it; a round
    // already paid for goes back on whole, which is a reprint.
    final left = items.any((i) => i.unbilledQuantity > 0);
    setState(() {
      for (final item in items) {
        _picked[item.id] = anyOn
            ? 0
            : (left ? item.unbilledQuantity : item.quantity);
      }
    });
  }

  void _all() => setState(() {
    for (final item in _billable) {
      _picked[item.id] = _defaultFor(item);
    }
  });

  void _none() => setState(() {
    for (final item in _billable) {
      _picked[item.id] = 0;
    }
  });

  Future<void> _print() async {
    final provider = context.read<OrderProvider>();
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await provider.requestBill(
        widget.order.id,
        // The whole order is sent as no selection at all: that is the plain
        // "bill this order" the server has always taken, and it keeps the
        // delivery fee and the full discount on the paper.
        lines: _isWholeOrder
            ? null
            : [
                for (final entry in _picked.entries)
                  if (entry.value > 0)
                    (itemId: entry.key, quantity: entry.value),
              ],
      );
      navigator.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return DsDrawerSheet(
      title: l10n.billPickerTitle,
      subtitle: '#${widget.order.orderNumber}',
      footer: DsButton.primary(
        label: l10n.billPickerPrint(Money.format(_estimate)),
        expand: true,
        busy: _busy,
        onPressed: _chosenCount > 0 && !_busy ? _print : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.billPickerHint,
            style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: AppSpace.s3),
          Row(
            children: [
              DsButton(
                label: l10n.billPickerAll,
                size: DsButtonSize.sm,
                onPressed: _all,
              ),
              const SizedBox(width: AppSpace.s2),
              DsButton(
                label: l10n.billPickerNone,
                size: DsButtonSize.sm,
                onPressed: _none,
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.s3),
            Container(
              padding: const EdgeInsets.all(AppSpace.s3),
              decoration: BoxDecoration(
                color: AppColors.backgroundErrorSoft,
                borderRadius: BorderRadius.circular(AppRadius.r10),
              ),
              child: Text(
                _error!,
                style: AppStyle.paraSm.copyWith(color: AppColors.textError),
              ),
            ),
          ],
          const SizedBox(height: AppSpace.s4),
          // Grouped by the trip to the table. A table splitting the bill
          // almost always splits it along "what we ordered first" and "what we
          // ordered after", so the round is the control and the dishes inside
          // it are there for the times it is not that simple.
          for (final group in _rounds) ...[
            if (_severalRounds)
              _RoundToggle(
                round: group.round,
                label: l10n.roundLabel(group.round),
                state: _roundState(group.items),
                onToggle: () => _toggleRound(group.items),
              ),
            for (final item in group.items)
              _BillLine(
                item: item,
                quantity: _picked[item.id] ?? 0,
                indented: _severalRounds,
                onChanged: (q) => _setQuantity(item, q),
              ),
            const SizedBox(height: AppSpace.s3),
          ],
          const SizedBox(height: AppSpace.s2),
          // What stays behind, so the cashier knows there is another paper
          // coming before they walk to the table.
          if (!_isWholeOrder)
            Container(
              padding: const EdgeInsets.all(AppSpace.s3),
              decoration: BoxDecoration(
                color: AppColors.backgroundWarningSoft,
                borderRadius: BorderRadius.circular(AppRadius.r10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 18,
                    color: AppColors.textWarning,
                  ),
                  const SizedBox(width: AppSpace.s2),
                  Expanded(
                    child: Text(
                      l10n.billPickerRest(
                        Money.format(widget.order.total - _estimate),
                      ),
                      style: AppStyle.paraSm.copyWith(
                        color: AppColors.textWarning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A whole trip to the table, on or off the bill in one press.
class _RoundToggle extends StatelessWidget {
  const _RoundToggle({
    required this.round,
    required this.label,
    required this.state,
    required this.onToggle,
  });

  final int round;
  final String label;

  /// True all on, false all off, null partly — a round can be split further
  /// with the steppers underneath.
  final bool? state;

  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(AppRadius.r8),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Row(
          children: [
            Container(
              height: 22,
              width: 22,
              decoration: BoxDecoration(
                color: state == false
                    ? AppColors.white
                    : AppColors.accentBrand,
                borderRadius: BorderRadius.circular(AppRadius.r6),
                border: Border.all(
                  color: state == false
                      ? AppColors.borderStrong
                      : AppColors.accentBrand,
                ),
              ),
              child: state == false
                  ? null
                  : Icon(
                      state == null ? Icons.remove : Icons.check,
                      size: 15,
                      color: AppColors.white,
                    ),
            ),
            const SizedBox(width: AppSpace.s2),
            Text(
              label,
              style: AppStyle.b3Semibold.copyWith(
                color: AppColors.textSecondary,
                letterSpacing: 12 * 0.06,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One dish, and how many of it go on this bill.
class _BillLine extends StatelessWidget {
  const _BillLine({
    required this.item,
    required this.quantity,
    required this.onChanged,
    this.indented = false,
  });

  final PosOrderItem item;
  final int quantity;
  final ValueChanged<int> onChanged;

  /// Sits under its round's heading when there is more than one.
  final bool indented;

  @override
  Widget build(BuildContext context) {
    final on = quantity > 0;

    return Container(
      margin: EdgeInsets.only(bottom: 6, left: indented ? 20 : 0),
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: on ? AppColors.primary50 : AppColors.backgroundDefault,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        border: Border.all(
          color: on ? AppColors.accentBrand : AppColors.borderDefault,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.nameForLang(LanguageProvider.instance.lang),
                  style: AppStyle.labelSm.copyWith(
                    color: on ? AppColors.textPrimary : AppColors.textTertiary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${Money.format(item.unitPrice)} × ${item.quantity}',
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
                // Ticking it again is a reprint, which is sometimes what the
                // cashier wants — so it is said, not forbidden.
                if (item.billedQuantity > 0)
                  Text(
                    l10nOf(context).billPickerAlready(item.billedQuantity),
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textWarning,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          // A stepper rather than a tick: a line of three coffees can go onto
          // two different bills.
          _QuantityStepper(
            value: quantity,
            max: item.quantity,
            onChanged: onChanged,
          ),
          const SizedBox(width: AppSpace.s3),
          Text(
            Money.format(item.unitPrice * quantity),
            style: AppStyle.labelSm.copyWith(
              color: on ? AppColors.textPrimary : AppColors.textFaint,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove,
            onTap: value > 0 ? () => onChanged(value - 1) : null,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 22),
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: AppStyle.b3Semibold.copyWith(color: AppColors.textPrimary),
            ),
          ),
          _StepButton(
            icon: Icons.add,
            onTap: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppRadius.r8),
    child: SizedBox(
      height: 28,
      width: 28,
      child: Icon(
        icon,
        size: 14,
        color: onTap == null ? AppColors.textDisabled : AppColors.textPrimary,
      ),
    ),
  );
}

/// Opens the bill picker for one order.
Future<void> showBillPicker(BuildContext context, {required PosOrder order}) {
  return showDsDrawer<void>(
    context: context,
    builder: (_) => BillPickerDrawer(order: order),
  );
}

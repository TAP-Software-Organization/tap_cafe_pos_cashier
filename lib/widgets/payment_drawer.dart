import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/app_permissions.dart';
import '../models/pos_order.dart';
import '../providers/providers.dart';
import '../screens/table_time/table_time_billing.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'debt_close_sheet.dart';
import 'ds/ds.dart';

enum _Method { cash, card }

/// Takes money against a bill, one payment at a time.
///
/// A table splitting the bill pays part in cash and part on a card, so the
/// screen is built around **what is still owed** rather than the total. The
/// drawer stays open after each payment and shows the new remainder, because
/// the second half is what happens next — it used to close, leaving the
/// cashier to find the order again and work out what was left.
///
/// A bill can also be closed without the rest of the money ever arriving: the
/// owner ate on the house, a guest walked out. That is not a payment and is
/// not pretended to be one — it is a write-off with a reason and an author.
class PaymentDrawer extends StatefulWidget {
  const PaymentDrawer({super.key, required this.order});

  final PosOrder order;

  @override
  State<PaymentDrawer> createState() => _PaymentDrawerState();
}

class _PaymentDrawerState extends State<PaymentDrawer> {
  /// How much the guest handed over by the chosen method. The one number the
  /// cashier types — what lands on the bill and what comes back as change are
  /// worked out from it.
  final TextEditingController _receivedController = TextEditingController();
  final TextEditingController _lastFour = TextEditingController();
  final TextEditingController _writeOff = TextEditingController();

  _Method _method = _Method.cash;
  bool _busy = false;
  String? _error;

  /// True while the cashier is writing off the rest instead of taking it.
  bool _closingShort = false;

  /// What has already been taken, so a split bill can be read back.
  List<Map<String, dynamic>> _payments = const [];

  /// Tracks the order as it is paid down — the widget is handed one snapshot
  /// and the drawer outlives several payments.
  late PosOrder _order = widget.order;

  @override
  void initState() {
    super.initState();
    _receivedController.text = Money.amount(_suggested);
    _loadPayments();
  }

  @override
  void dispose() {
    _receivedController.dispose();
    _lastFour.dispose();
    _writeOff.dispose();
    super.dispose();
  }

  Future<void> _loadPayments() async {
    try {
      final rows = await context.read<OrderProvider>().paymentsFor(_order.id);
      if (mounted) setState(() => _payments = rows);
    } catch (_) {
      // The list is a convenience; failing to load it must not stop the
      // cashier taking the money.
    }
  }

  double get _due => _order.amountDue;

  /// What to put in the field to begin with.
  ///
  /// The last printed bill, when it asked for less than the whole remainder —
  /// a table splitting the bill is paying for the paper in their hand, not for
  /// the table's whole tab.
  double get _suggested {
    final asked = _order.billAmount;
    if (asked == null || asked <= 0 || asked >= _due) return _due;
    return asked;
  }

  /// What the guest handed over.
  double get _received =>
      double.tryParse(_receivedText.replaceAll(',', '.')) ?? 0;
  String get _receivedText => _receivedController.text;

  /// What of it the bill can take. Cash over the remainder comes back as
  /// change; a card is never charged more than is owed.
  double get _applied => _received > _due ? _due : _received;

  /// Only cash makes change — a card is charged the exact amount.
  double get _change =>
      _method == _Method.cash && _received > _due ? _received - _due : 0;

  bool get _cardOverpaid => _method == _Method.card && _received > _due + 0.001;

  bool get _canTake => !_busy && _received > 0 && !_cardOverpaid;

  bool get _canWriteOff => !_busy && _writeOff.text.trim().length >= 3;

  void _setReceived(double value) {
    _receivedController.text = Money.amount(value);
    setState(() {});
  }

  Future<void> _take() async {
    // Два нажатия, пришедшие в один кадр, оба застают кнопку живой: кадр с
    // заблокированной кнопкой ещё не нарисован. Флаг — до первого await.
    if (!_canTake) return;
    _busy = true;
    final provider = context.read<OrderProvider>();
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await provider.payOrder(
        _order.id,
        // The bill takes what it is owed; the rest of a cash handover is
        // change, and the server records both.
        _applied,
        type: _method == _Method.cash ? 'CASH' : 'CARD',
        givenAmount: _method == _Method.cash ? _received : null,
        cardLastFour: _method == _Method.card ? _lastFour.text : null,
      );
    } catch (e) {
      if (!mounted) return;
      if (isStillPlaying(e.toString())) {
        final host = Navigator.of(context).context;
        Navigator.of(context).pop();
        await showStillPlaying(
          host,
          orderId: _order.id,
          message: apiErrorMessage(e),
        );
        return;
      }
      setState(() {
        _busy = false;
        _error = e.toString();
      });
      return;
    }

    if (!mounted) return;

    // Re-read the order rather than doing the arithmetic here: the server
    // decides what is left and whether the bill is now closed.
    final fresh = provider.orders.where((o) => o.id == _order.id);
    if (fresh.isEmpty || fresh.first.amountDue <= 0.001) {
      Navigator.of(context).pop();
      return;
    }

    // Поле остаётся пустым, а не с остатком: шторка не закрывается после
    // части оплаты, и второе случайное «Принять» с готовой суммой оплачивало
    // следующий заход (Lounge Bar, 6 дек). Остаток — кнопкой «Всё» или руками.
    setState(() {
      _order = fresh.first;
      _busy = false;
      _lastFour.clear();
      _receivedController.clear();
    });
    await _loadPayments();
  }

  Future<void> _writeOffRest() async {
    final provider = context.read<OrderProvider>();
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await provider.closeOrder(
        _order.id,
        writeOffReason: _writeOff.text.trim(),
      );
      navigator.pop();
    } catch (e) {
      if (!mounted) return;
      if (isStillPlaying(e.toString())) {
        final host = Navigator.of(context).context;
        Navigator.of(context).pop();
        await showStillPlaying(
          host,
          orderId: _order.id,
          message: apiErrorMessage(e),
        );
        return;
      }
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  /// «В долг»: the rest of the bill is owed by a customer or one of the
  /// staff. A delivery can go on a tab too (Rasul, 8 Dec 2026), for the bill
  /// without the delivery fee — the fee is the courier's. Box 1.1.12+.
  bool get _mayPutOnTab {
    try {
      return context.read<AuthProvider>().user?.canPutOnTab ?? false;
    } on ProviderNotFoundException {
      // A drawer opened without a signed-in session around it (a test, a
      // preview) offers no tab.
      return false;
    }
  }

  /// What goes on the tab: for a delivery the bill less the courier's fee.
  double get _tabAmount {
    if (_order.orderType != 'DELIVERY') return _due;
    final left = _order.total - _order.deliveryFee - _order.amountPaid;
    return left > 0 ? left : 0;
  }

  Future<void> _putOnTab() async {
    final provider = context.read<OrderProvider>();
    final navigator = Navigator.of(context);
    final done = await showDebtCloseSheet(
      context,
      orderId: _order.id,
      orderLabel: '#${_order.publicNumber}',
      amount: _tabAmount,
    );
    if (!done) return;
    await provider.fetchOrders();
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return DsDrawerSheet(
      title: l10n.paymentTitle,
      subtitle: '#${_order.publicNumber}',
      footer: _closingShort
          ? DsButton(
              label: l10n.writeOffConfirm(Money.format(_due)),
              variant: DsButtonVariant.danger,
              expand: true,
              busy: _busy,
              onPressed: _canWriteOff ? _writeOffRest : null,
            )
          : DsButton.primary(
              label: l10n.paymentTake(Money.format(_applied)),
              expand: true,
              busy: _busy,
              onPressed: _canTake ? _take : null,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DueSummary(order: _order, payments: _payments),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.s3),
            _ErrorNote(message: _error!),
          ],
          const SizedBox(height: AppSpace.s5),
          if (_closingShort)
            ..._writeOffFields(l10n)
          else
            ..._paymentFields(l10n),
        ],
      ),
    );
  }

  List<Widget> _paymentFields(AppLocalizations l10n) => [
    _MethodPicker(
      value: _method,
      onChanged: (m) => setState(() => _method = m),
    ),
    const SizedBox(height: AppSpace.s5),
    // One number, not two. It used to ask for a "payment amount" and then,
    // for cash, a separate "given by the guest" — two fields for the one
    // thing the cashier actually knows: what was handed over.
    DsField(
      label: l10n.paymentReceived,
      controller: _receivedController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() {}),
      errorText: _cardOverpaid ? l10n.paymentCardTooBig : null,
      hintText: Money.amount(_due),
    ),
    const SizedBox(height: AppSpace.s2),
    Row(
      children: [
        DsButton(
          label: l10n.paymentHalf,
          size: DsButtonSize.sm,
          onPressed: () =>
              _setReceived(double.parse((_due / 2).toStringAsFixed(2))),
        ),
        const SizedBox(width: AppSpace.s2),
        DsButton(
          label: l10n.paymentAll,
          size: DsButtonSize.sm,
          onPressed: () => _setReceived(_due),
        ),
        const SizedBox(width: AppSpace.s3),
        Expanded(
          child: Text(
            _method == _Method.cash
                ? l10n.paymentReceivedHintCash
                : l10n.paymentReceivedHintCard,
            style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
          ),
        ),
      ],
    ),
    // What the bill will actually take, whenever that is not the whole of
    // what was handed over — otherwise the cashier has to do the subtraction.
    if (_change > 0) ...[
      const SizedBox(height: AppSpace.s3),
      _ChangeRow(amount: _change, label: l10n.paymentChange),
    ] else if (_received > 0 && _received < _due) ...[
      const SizedBox(height: AppSpace.s3),
      _AppliedNote(
        applied: _applied,
        left: _due - _applied,
        appliedLabel: l10n.paymentApplied,
        leftLabel: l10n.paymentDue,
      ),
    ],
    if (_method == _Method.card) ...[
      const SizedBox(height: AppSpace.s5),
      DsField(
        label: l10n.paymentCardLastFour,
        controller: _lastFour,
        hintText: '4242',
        keyboardType: TextInputType.number,
        maxLength: 4,
        onChanged: (_) => setState(() {}),
      ),
    ],
    const SizedBox(height: AppSpace.s5),
    // The way out for a bill that will not be paid. Deliberately plain and at
    // the bottom: it is the rare case, and it costs the branch money.
    Wrap(
      spacing: AppSpace.s2,
      runSpacing: AppSpace.s2,
      children: [
        DsButton(
          label: l10n.writeOffOpen,
          size: DsButtonSize.sm,
          icon: Icons.money_off,
          onPressed: () => setState(() {
            _closingShort = true;
            _error = null;
          }),
        ),
        if (_mayPutOnTab)
          DsButton(
            label: l10n.putOnTab,
            size: DsButtonSize.sm,
            icon: Icons.assignment_ind_outlined,
            onPressed: _busy ? null : _putOnTab,
          ),
      ],
    ),
  ];

  List<Widget> _writeOffFields(AppLocalizations l10n) => [
    Container(
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: AppColors.backgroundWarningSoft,
        borderRadius: BorderRadius.circular(AppRadius.r10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 18,
            color: AppColors.textWarning,
          ),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Text(
              l10n.writeOffExplain(Money.format(_due)),
              style: AppStyle.paraSm.copyWith(color: AppColors.textWarning),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: AppSpace.s4),
    DsField(
      label: l10n.writeOffReason,
      controller: _writeOff,
      hintText: l10n.writeOffReasonHint,
      onChanged: (_) => setState(() {}),
    ),
    const SizedBox(height: AppSpace.s3),
    Align(
      alignment: Alignment.centerLeft,
      child: DsButton(
        label: l10n.back,
        size: DsButtonSize.sm,
        icon: Icons.arrow_back,
        onPressed: () => setState(() {
          _closingShort = false;
          _error = null;
        }),
      ),
    ),
  ];
}

/// Total, what has come in, and what is still owed — the figure the whole
/// screen is about, set apart from the rest.
class _DueSummary extends StatelessWidget {
  const _DueSummary({required this.order, required this.payments});

  final PosOrder order;
  final List<Map<String, dynamic>> payments;

  double _sumOf(String type) => payments
      .where((p) => p['type'] == type && p['status'] == 'CAPTURED')
      .fold<double>(
        0,
        (sum, p) => sum + (double.tryParse('${p['amount']}') ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final cash = _sumOf('CASH');
    final card = _sumOf('CARD');

    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.backgroundDefault,
        borderRadius: BorderRadius.circular(AppRadius.r12),
      ),
      child: Column(
        children: [
          _row(l10n.paymentTotal, Money.format(order.total)),
          if (order.amountPaid > 0) ...[
            const SizedBox(height: 6),
            _row(
              l10n.paymentPaid,
              Money.format(order.amountPaid),
              color: AppColors.textSuccess,
            ),
            // Which halves, not just how much: 20 in cash and 20 on a card is
            // a different conversation with the guest than 40 on a card.
            if (cash > 0 && card > 0) ...[
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${l10n.paymentCash} ${Money.amount(cash)} · '
                  '${l10n.paymentCard} ${Money.amount(card)}',
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            ],
          ],
          const SizedBox(height: AppSpace.s2),
          const Divider(height: 1, color: AppColors.borderDefault),
          const SizedBox(height: AppSpace.s2),
          _row(l10n.paymentDue, Money.format(order.amountDue), emphasis: true),
        ],
      ),
    );
  }

  Widget _row(
    String label,
    String value, {
    Color? color,
    bool emphasis = false,
  }) => Row(
    children: [
      Text(
        label,
        style: (emphasis ? AppStyle.labelSm : AppStyle.paraSm).copyWith(
          color: color ?? AppColors.textSecondary,
        ),
      ),
      const Spacer(),
      Text(
        value,
        style: (emphasis ? AppStyle.h4Semibold : AppStyle.labelSm).copyWith(
          color: color ?? AppColors.textPrimary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

/// Cash or card, as two things to press rather than a segmented control —
/// this is the one choice on the screen and it deserves the room.
class _MethodPicker extends StatelessWidget {
  const _MethodPicker({required this.value, required this.onChanged});

  final _Method value;
  final ValueChanged<_Method> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return Row(
      children: [
        Expanded(
          child: _MethodTile(
            icon: Icons.payments_outlined,
            label: l10n.paymentCash,
            selected: value == _Method.cash,
            onTap: () => onChanged(_Method.cash),
          ),
        ),
        const SizedBox(width: AppSpace.s3),
        Expanded(
          child: _MethodTile(
            icon: Icons.credit_card,
            label: l10n.paymentCard,
            selected: value == _Method.card,
            onTap: () => onChanged(_Method.card),
          ),
        ),
      ],
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.r12),
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary50 : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.r12),
          border: Border.all(
            color: selected ? AppColors.accentBrand : AppColors.borderDefault,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 22,
              color: selected ? AppColors.accentBrand : AppColors.textTertiary,
            ),
            const SizedBox(width: AppSpace.s2),
            Flexible(
              child: Text(
                label,
                style: AppStyle.labelSm.copyWith(
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpace.s3),
    decoration: BoxDecoration(
      color: AppColors.backgroundErrorSoft,
      borderRadius: BorderRadius.circular(AppRadius.r10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_outline, size: 18, color: AppColors.textError),
        const SizedBox(width: AppSpace.s2),
        Expanded(
          child: Text(
            message,
            style: AppStyle.paraSm.copyWith(color: AppColors.textError),
          ),
        ),
      ],
    ),
  );
}

/// A part payment: what the bill takes now and what is still owed after it.
class _AppliedNote extends StatelessWidget {
  const _AppliedNote({
    required this.applied,
    required this.left,
    required this.appliedLabel,
    required this.leftLabel,
  });

  final double applied;
  final double left;
  final String appliedLabel;
  final String leftLabel;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpace.s3),
    decoration: BoxDecoration(
      color: AppColors.backgroundDefault,
      borderRadius: BorderRadius.circular(AppRadius.r10),
    ),
    child: Row(
      children: [
        // The words give way, never the figures.
        Flexible(
          child: Text(
            appliedLabel,
            style: AppStyle.paraSm.copyWith(color: AppColors.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpace.s2),
        Text(
          Money.format(applied),
          style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            '$leftLabel ${Money.format(left)}',
            style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    ),
  );
}

class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this.amount, required this.label});

  final double amount;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: AppColors.backgroundWarningSoft,
        borderRadius: BorderRadius.circular(AppRadius.r10),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.currency_exchange,
            size: 18,
            color: AppColors.textWarning,
          ),
          const SizedBox(width: AppSpace.s2),
          Text(
            label,
            style: AppStyle.labelSm.copyWith(color: AppColors.textWarning),
          ),
          const Spacer(),
          Text(
            Money.format(amount),
            style: AppStyle.h4Semibold.copyWith(
              color: AppColors.textWarning,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Открывает шторку — одну.
///
/// Нажатия, накопившиеся, пока тяжёлая карточка перерисовывалась, приходили
/// в старое дерево, и каждое открывало свою шторку поверх предыдущей. Пока
/// поверх карточки уже что-то открыто, её маршрут не верхний — нажатие
/// ничего не делает. Без общего флага: шторка, закрытая как угодно, не
/// оставит его поднятым.
Future<void> showPaymentDrawer(
  BuildContext context, {
  required PosOrder order,
}) async {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  await showDsDrawer<void>(
    context: context,
    builder: (_) => PaymentDrawer(order: order),
  );
}

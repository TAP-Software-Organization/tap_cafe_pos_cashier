import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/pos_order.dart';
import '../providers/providers.dart';
import '../screens/table_time/table_time_billing.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Picks which rounds go on this bill.
///
/// A bill covers whole rounds. The printer cannot put half a dish on paper and
/// the till cannot charge for half of one, so the round is the only thing that
/// can be picked — the dishes beneath it are there to be read, not touched.
/// Offering steppers promised a split the system never performed.
///
/// It opens on what has not been on a paper yet: the common case is one press.
class BillPickerDrawer extends StatefulWidget {
  const BillPickerDrawer({super.key, required this.order});

  final PosOrder order;

  @override
  State<BillPickerDrawer> createState() => _BillPickerDrawerState();
}

/// One trip to the table, as this drawer reads it.
class _Round {
  const _Round({
    required this.number,
    required this.items,
    required this.billable,
    required this.subtotal,
    required this.printed,
    this.time,
  });

  final int number;

  /// Everything that came on this trip, cancelled dishes included — they are
  /// shown struck through so the cashier can see why the total is short.
  final List<PosOrderItem> items;

  /// What is actually chargeable out of [items].
  final List<PosOrderItem> billable;

  final double subtotal;

  /// Already on a paper. Picking it again is a reprint, so it is locked and
  /// gets its own button rather than a tick that quietly duplicates a bill.
  final bool printed;

  final DateTime? time;
}

class _BillPickerDrawerState extends State<BillPickerDrawer> {
  /// One bill for the whole table. A row of the list rather than a pair of
  /// "all / none" buttons: it is a choice about this bill, like the others.
  bool _all = false;

  late final Set<int> _picked = {
    for (final round in _rounds)
      if (!round.printed) round.number,
  };

  bool _busy = false;
  String? _error;

  late final List<_Round> _rounds = _groupRounds();

  /// What the table was charged for being held, as it stood when this drawer
  /// opened, and whether the cashier is still charging it.
  ///
  /// The fee lands by itself on an order opened at a booked table, which is
  /// right nearly always and wrong sometimes — the booking was the cafe's
  /// own, the guest was moved, the manager waived it. Keeping the original
  /// here is what lets the tick be put back after it has been taken off.
  late final double _bookingFee = widget.order.bookingFee;
  late bool _chargeBooking = _bookingFee > 0;
  bool _savingBooking = false;

  List<_Round> _groupRounds() {
    final byRound = <int, List<PosOrderItem>>{};
    for (final item in widget.order.items) {
      byRound.putIfAbsent(item.roundNumber, () => []).add(item);
    }

    final numbers = byRound.keys.toList()..sort();
    return [
      for (final number in numbers)
        if (byRound[number]!.isNotEmpty)
          () {
            final items = byRound[number]!;
            final billable = items.where((i) => i.billed).toList();
            return _Round(
              number: number,
              items: items,
              billable: billable,
              subtotal: billable.fold<double>(
                0,
                (sum, i) => sum + i.unitPrice * i.quantity,
              ),
              // Every chargeable dish of the round is already on a paper.
              printed:
                  billable.isNotEmpty &&
                  billable.every((i) => i.unbilledQuantity == 0),
              time: items
                  .map((i) => i.lockedAt)
                  .whereType<DateTime>()
                  .fold<DateTime?>(
                    null,
                    (earliest, at) => earliest == null || at.isBefore(earliest)
                        ? at
                        : earliest,
                  ),
            );
          }(),
    ];
  }

  List<_Round> get _chosen => _all
      ? _rounds.where((r) => r.billable.isNotEmpty).toList()
      : _rounds.where((r) => _picked.contains(r.number)).toList();

  bool get _isWholeOrder =>
      _all ||
      _rounds
          .where((r) => r.billable.isNotEmpty)
          .every((r) => _picked.contains(r.number));

  /// What a selection comes to, as the server will work it out: the food, less
  /// its share of the discount, plus service on what is left.
  ///
  /// Shown so nobody prints blind. The figure charged is still the server's —
  /// this only has to agree with it.
  double _quote(Iterable<_Round> rounds) {
    final order = widget.order;
    final food = rounds.fold<double>(0, (sum, r) => sum + r.subtotal);
    if (order.subtotal <= 0) return food;

    final share = food / order.subtotal;
    final discount = order.discountTotal * share;
    final service = order.serviceChargePercent != null
        ? (food - discount) * order.serviceChargePercent! / 100
        : 0;
    final whole = food >= order.subtotal - 0.001;
    return food -
        discount +
        service +
        _servicesOn(food - discount, whole: whole);
  }

  double get _food => _chosen.fold<double>(0, (sum, r) => sum + r.subtotal);

  double get _discount => widget.order.subtotal <= 0
      ? 0
      : widget.order.discountTotal * (_food / widget.order.subtotal);

  double get _service => widget.order.serviceChargePercent == null
      ? 0
      : (_food - _discount) * widget.order.serviceChargePercent! / 100;

  /// Charged once for the whole order, like the delivery fee — so it belongs
  /// on a bill for the whole order and not on one round of it.
  double get _booking => _isWholeOrder && _chargeBooking ? _bookingFee : 0;

  /// Что игра стоит этому счёту: часы минус доли тех, кто рассчитался
  /// отдельно. Ниже нуля не опускается — то же, что считает коробка.
  double get _timeNet {
    var sum = 0.0;
    for (final service in widget.order.serviceCharges) {
      if (!service.isTableTime) continue;
      sum += service.isDiscount ? -service.amount : service.amount;
    }
    return sum < 0 ? 0 : sum;
  }

  /// Услуги филиала на этой бумаге, со знаком: наценки плюсом, скидки
  /// минусом.
  ///
  /// Правило то же, что на коробке, и повторено здесь намеренно: этот экран
  /// показывает кассиру, что он сейчас напечатает, и разойтись с сервером он
  /// не имеет права. Процентная услуга следует за едой этого счёта и за
  /// временем стола, услуга суммой — только на бумаге, закрывающей заказ
  /// целиком: половины VIP-комнаты не бывает.
  ///
  /// Время попадает в базу процента только на бумаге за весь заказ — на
  /// ней же оно и оплачивается. Печатая один круг еды, кассир игру не делит.
  double _servicesOn(double taxable, {required bool whole}) {
    final base = whole ? taxable + _timeNet : taxable;
    var sum = 0.0;
    for (final service in widget.order.serviceCharges) {
      if (service.isTableTime) {
        // Строка игры — не процент и не услуга филиала: она просто стоит
        // столько, сколько наиграли, и только на целом счёте.
        if (!whole) continue;
        sum += service.isDiscount ? -service.amount : service.amount;
        continue;
      }
      final amount = service.isPercent
          ? base * service.amount / 100
          : (whole ? service.amount : 0);
      if (amount <= 0) continue;
      sum += service.isDiscount ? -amount : amount;
    }
    return sum;
  }

  double get _services => _servicesOn(_food - _discount, whole: _isWholeOrder);

  /// Во что обойдётся одна услуга на том, что сейчас выбрано.
  double _amountOf(PosOrderServiceCharge service) {
    if (service.isTableTime) return _isWholeOrder ? service.amount : 0;
    final base = _food - _discount + (_isWholeOrder ? _timeNet : 0);
    return service.isPercent
        ? base * service.amount / 100
        : (_isWholeOrder ? service.amount : 0);
  }

  double get _estimate {
    final delivery = _isWholeOrder ? widget.order.deliveryFee : 0;
    final total =
        _food - _discount + _service + delivery + _booking + _services;
    return total < 0 ? 0 : total;
  }

  /// Taking the tick off waives the fee on the order itself, not just on
  /// this screen: the bill the server prints has to say the same thing.
  Future<void> _toggleBooking(bool charge) async {
    final provider = context.read<OrderProvider>();
    setState(() {
      _chargeBooking = charge;
      _savingBooking = true;
    });
    try {
      await provider.setBookingFee(widget.order.id, charge ? _bookingFee : 0);
    } catch (_) {
      // Put the tick back: a screen saying the fee is off while the order
      // still carries it prints the wrong bill.
      if (mounted) setState(() => _chargeBooking = !charge);
    } finally {
      if (mounted) setState(() => _savingBooking = false);
    }
  }

  /// На счёте нет ни одного блюда, зато есть время игры. Бильярдная без
  /// кухни живёт так весь вечер: гость платит за час и уходит.
  bool get _servicesOnly =>
      _rounds.isEmpty &&
      widget.order.serviceCharges.any((s) => _amountOf(s) > 0);

  int get _chosenDishes => _chosen.fold(0, (sum, r) => sum + r.billable.length);

  void _toggleRound(_Round round) {
    if (round.printed || _all) return;
    setState(() {
      if (_picked.contains(round.number)) {
        _picked.remove(round.number);
      } else {
        _picked.add(round.number);
      }
    });
  }

  /// Prints the chosen rounds, or asks again for one already on paper.
  Future<void> _print({_Round? reprint}) async {
    final provider = context.read<OrderProvider>();
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });

    final rounds = reprint != null ? [reprint] : _chosen;
    try {
      await provider.requestBill(
        widget.order.id,
        // The whole order goes as no selection at all: that is the plain "bill
        // this order" the server has always taken, and it keeps the delivery
        // fee and the full discount on the paper.
        lines: reprint == null && _isWholeOrder
            ? null
            : [
                for (final round in rounds)
                  for (final item in round.billable)
                    (itemId: item.id, quantity: item.quantity),
              ],
      );
      navigator.pop();
    } catch (e) {
      if (!mounted) return;
      if (isStillPlaying(e.toString())) {
        final host = Navigator.of(context).context;
        Navigator.of(context).pop();
        await showStillPlaying(
          host,
          orderId: widget.order.id,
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

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final chosen = _chosen;

    return DsDrawerSheet(
      title: l10n.billPickerTitle,
      subtitle: '#${widget.order.publicNumber} · ${l10n.billPickerByRounds}',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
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
            const SizedBox(height: AppSpace.s3),
          ],
          // What the paper will say, before it says it.
          _SumLine(
            label: chosen.isEmpty
                ? l10n.billPickerNothingPicked
                : '${_whoLabel(l10n, chosen)} · '
                      '${l10n.billPickerDishes(_chosenDishes)}',
            value: Money.amount(_food),
          ),
          if (widget.order.serviceChargePercent != null)
            _SumLine(
              label: l10n.billPickerService(
                widget.order.serviceChargePercent!.round(),
              ),
              value: Money.amount(_service),
            ),
          if (_discount > 0)
            _SumLine(
              label: l10n.billPickerDiscountShare,
              value: '−${Money.amount(_discount)}',
              color: AppColors.textSuccess,
            ),
          // Своей строкой, как и на карточке: кассир должен видеть, из чего
          // сложилась бумага, до того как её напечатает.
          for (final service in widget.order.serviceCharges)
            if (_amountOf(service) > 0)
              _SumLine(
                label: service.isPercent
                    ? '${service.nameForLang(LanguageProvider.instance.lang)} '
                          '${service.amount.round()}%'
                    : service.nameForLang(LanguageProvider.instance.lang),
                value: service.isDiscount
                    ? '−${Money.amount(_amountOf(service))}'
                    : Money.amount(_amountOf(service)),
                color: service.isDiscount ? AppColors.textSuccess : null,
              ),
          // The table charge, with a tick. It used not to appear on this
          // screen at all, so a cashier printing a bill could neither see it
          // nor take it off.
          if (_bookingFee > 0 && _isWholeOrder)
            Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _chargeBooking,
                    onChanged: _savingBooking
                        ? null
                        : (v) => _toggleBooking(v ?? false),
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: Text(
                    l10n.bookingFee,
                    style: AppStyle.paraSm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  Money.amount(_bookingFee),
                  style: AppStyle.paraSm.copyWith(
                    color: _chargeBooking
                        ? AppColors.textPrimary
                        : AppColors.textDisabled,
                    decoration: _chargeBooking
                        ? null
                        : TextDecoration.lineThrough,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Divider(height: 1, color: AppColors.borderDefault),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  l10n.billPickerOnTheBill,
                  style: AppStyle.labelSm.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                Money.format(_estimate),
                style: AppStyle.h4Semibold.copyWith(
                  color: AppColors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s3),
          DsButton.primary(
            label: _printLabel(l10n, chosen),
            icon: Icons.print_outlined,
            expand: true,
            busy: _busy,
            onPressed: (chosen.isEmpty && !_servicesOnly) || _busy
                ? null
                : () => _print(),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Выбирать нечего: на счёте одно время. Ряд «все заказы одним
          // счётом» над пустотой выглядел поломкой.
          if (_servicesOnly)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s2),
              child: Text(
                l10n.billPickerTimeOnly,
                style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
              ),
            )
          else ...[
            // The whole-table case is a row of the same list, not a pair of
            // "select all / none" buttons floating above it.
            _AllRoundsRow(
              on: _all,
              total: Money.amount(
                _quote(_rounds.where((r) => r.billable.isNotEmpty)),
              ),
              label: l10n.billPickerAllInOne,
              onTap: () => setState(() => _all = !_all),
            ),
            const SizedBox(height: 10),
            for (final round in _rounds) ...[
              _RoundCard(
                round: round,
                picked: !_all && _picked.contains(round.number),
                dimmed: _all,
                busy: _busy,
                onToggle: () => _toggleRound(round),
                onReprint: () => _print(reprint: round),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }

  String _whoLabel(AppLocalizations l10n, List<_Round> chosen) =>
      chosen.length == 1
      ? l10n.billPickerRound(chosen.first.number)
      : l10n.billPickerRoundsCount(chosen.length);

  String _printLabel(AppLocalizations l10n, List<_Round> chosen) {
    if (_servicesOnly) return l10n.billPickerPrintAll;
    if (_all) return l10n.billPickerPrintAll;
    if (chosen.length == 1) {
      return l10n.billPickerPrintRound(chosen.first.number);
    }
    return l10n.billPickerPrintRounds(chosen.length);
  }
}

/// One line of the running total under the list.
class _SumLine extends StatelessWidget {
  const _SumLine({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          Text(
            value,
            style: AppStyle.paraSm.copyWith(
              color: color ?? AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// The square tick the rows share.
class _Tick extends StatelessWidget {
  const _Tick({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: on ? AppColors.accentBrand : AppColors.white,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: on ? AppColors.accentBrand : AppColors.borderStrong,
          width: 1.5,
        ),
      ),
      child: on
          ? const Icon(Icons.check, size: 15, color: AppColors.white)
          : null,
    );
  }
}

/// "Everything on one bill" — the first row of the list.
class _AllRoundsRow extends StatelessWidget {
  const _AllRoundsRow({
    required this.on,
    required this.total,
    required this.label,
    required this.onTap,
  });

  final bool on;
  final String total;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.r12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: on ? AppColors.primary50 : AppColors.backgroundDefault,
          borderRadius: BorderRadius.circular(AppRadius.r12),
          border: Border.all(
            color: on ? AppColors.accentBrand : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            _Tick(on: on),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Text(
                label,
                style: AppStyle.labelSm.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Text(
              total,
              style: AppStyle.labelSm.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One round: the tick, what it holds, and what it comes to.
class _RoundCard extends StatelessWidget {
  const _RoundCard({
    required this.round,
    required this.picked,
    required this.dimmed,
    required this.busy,
    required this.onToggle,
    required this.onReprint,
  });

  final _Round round;
  final bool picked;

  /// The whole table is going on one bill, so the individual rounds are not
  /// the question any more.
  final bool dimmed;

  final bool busy;
  final VoidCallback onToggle;
  final VoidCallback onReprint;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;

    return Opacity(
      opacity: dimmed ? 0.6 : 1,
      child: Container(
        decoration: BoxDecoration(
          color: picked ? AppColors.primary50 : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.r14),
          border: Border.all(
            color: picked ? AppColors.accentBrand : AppColors.borderDefault,
            width: picked ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: round.printed || dimmed ? null : onToggle,
              child: Container(
                color: round.printed
                    ? AppColors.backgroundTertiary
                    : Colors.transparent,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    // A round already on paper is locked rather than ticked:
                    // ticking it again would quietly print a second bill for
                    // money that has been asked for once.
                    if (round.printed)
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: Icon(
                          Icons.lock_outline,
                          size: 16,
                          color: AppColors.textFaint,
                        ),
                      )
                    else
                      _Tick(on: picked),
                    const SizedBox(width: AppSpace.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _heading(l10n),
                            style: AppStyle.labelSm.copyWith(
                              color: round.printed
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (round.printed)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.check,
                                  size: 13,
                                  color: AppColors.textSuccess,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l10n.billPickerAlreadyPrinted,
                                  style: AppStyle.paraXs.copyWith(
                                    color: AppColors.textSuccess,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            )
                          else
                            Text(
                              _meta(l10n),
                              style: AppStyle.paraXs.copyWith(
                                color: AppColors.textTertiary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.s3),
                    Text(
                      Money.amount(round.subtotal),
                      style: AppStyle.labelMd.copyWith(
                        color: round.printed
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // The dishes, for reading only. With no control here the drawer
            // never offers a split it cannot print.
            Padding(
              padding: const EdgeInsets.only(
                left: 50,
                right: 14,
                bottom: AppSpace.s3,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final item in round.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.nameForLang(lang),
                              style: _lineStyle(item),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${item.quantity} × ${Money.amount(item.unitPrice)}',
                            style: _lineStyle(item).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // Asking again for a paper that has already been out is sometimes
            // exactly what the cashier wants — so it is said, not forbidden,
            // and it is a button of its own rather than a tick.
            if (round.printed)
              InkWell(
                onTap: busy ? null : onReprint,
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    border: Border(
                      top: BorderSide(color: AppColors.borderDefault),
                    ),
                  ),
                  child: Text(
                    l10n.billPickerReprint,
                    style: AppStyle.b3Semibold.copyWith(
                      color: AppColors.textBrand,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _heading(AppLocalizations l10n) {
    final label = l10n.billPickerRound(round.number);
    final at = round.time;
    if (at == null) return label;
    final time =
        '${at.hour.toString().padLeft(2, '0')}:'
        '${at.minute.toString().padLeft(2, '0')}';
    return '$label · $time';
  }

  String _meta(AppLocalizations l10n) {
    final live = round.billable.length;
    final off = round.items.length - live;
    final dishes = l10n.billPickerDishes(live);
    return off > 0 ? '$dishes · ${l10n.billPickerCancelled(off)}' : dishes;
  }

  TextStyle _lineStyle(PosOrderItem item) => AppStyle.paraSm.copyWith(
    color: item.billed ? AppColors.textSecondary : AppColors.textFaint,
    decoration: item.billed ? null : TextDecoration.lineThrough,
  );
}

/// Открывает шторку — одну.
///
/// Нажатия, накопившиеся, пока тяжёлая карточка перерисовывалась, приходили
/// в старое дерево, и каждое открывало свою шторку поверх предыдущей. Пока
/// поверх карточки уже что-то открыто, её маршрут не верхний — нажатие
/// ничего не делает. Без общего флага: шторка, закрытая как угодно, не
/// оставит его поднятым.
Future<void> showBillPicker(
  BuildContext context, {
  required PosOrder order,
}) async {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  await showDsDrawer<void>(
    context: context,
    builder: (_) => BillPickerDrawer(order: order),
  );
}

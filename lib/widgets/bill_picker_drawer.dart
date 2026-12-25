import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/pos_order.dart';
import '../providers/providers.dart';
import '../screens/table_time/table_time_billing.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'glass_order_window_parts.dart';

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
      // Окно могли закрыть, пока бокс отвечал: чужой маршрут не снимаем.
      if (!mounted) return;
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
    final lang = LanguageProvider.instance.lang;
    final chosen = _chosen;
    final table = widget.order.tableName?.trim() ?? '';

    final paper = <Widget>[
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
          color: AppColors.ok,
        ),
      // Своей строкой, как и на карточке: кассир должен видеть, из чего
      // сложилась бумага, до того как её напечатает.
      for (final service in widget.order.serviceCharges)
        if (_amountOf(service) > 0)
          _SumLine(
            label: service.isPercent
                ? '${service.nameForLang(lang)} ${service.amount.round()}%'
                : service.nameForLang(lang),
            value: service.isDiscount
                ? '−${Money.amount(_amountOf(service))}'
                : Money.amount(_amountOf(service)),
            color: service.isDiscount ? AppColors.ok : null,
          ),
      // The table charge, with a tick. It used not to appear on this
      // screen at all, so a cashier printing a bill could neither see it
      // nor take it off.
      if (_bookingFee > 0 && _isWholeOrder)
        Semantics(
          checked: _chargeBooking,
          child: InkWell(
            key: const ValueKey('bill-booking-fee'),
            borderRadius: BorderRadius.circular(AppRadius.inner),
            onTap: _savingBooking
                ? null
                : () => _toggleBooking(!_chargeBooking),
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  GlassWindowTick(on: _chargeBooking),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.bookingFee,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.body.copyWith(color: AppColors.ink),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    Money.amount(_bookingFee),
                    maxLines: 1,
                    softWrap: false,
                    style: AppStyle.body.copyWith(
                      color: _chargeBooking ? AppColors.ink : AppColors.ink3,
                      decoration: _chargeBooking
                          ? null
                          : TextDecoration.lineThrough,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ];

    final perRow = GlassLayout.of(context).narrow ? 1 : 2;

    return GlassOrderWindow(
      title: glassOrderWindowTitle(l10n, widget.order),
      subtitle: glassOrderWindowSubtitle(l10n, widget.order),
      check: GlassWindowCheck(order: widget.order),
      backEnabled: !_busy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassWindowHead(
            title: l10n.billPickerTitle,
            subtitle: [
              table.isEmpty ? '№ ${widget.order.publicNumber}' : table,
              l10n.billPickerByRounds,
            ].join(' · '),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Выбирать нечего: на счёте одно время. Ряд «все заказы
                  // одним счётом» над пустотой выглядел поломкой.
                  if (_servicesOnly)
                    Text(
                      l10n.billPickerTimeOnly,
                      style: AppStyle.body.copyWith(
                        color: AppColors.ink3,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else ...[
                    // The whole-table case is a row of the same list, not a
                    // pair of "select all / none" buttons floating above it.
                    _AllRoundsRow(
                      on: _all,
                      total: Money.amount(
                        _quote(_rounds.where((r) => r.billable.isNotEmpty)),
                      ),
                      label: l10n.billPickerAllInOne,
                      onTap: () => setState(() => _all = !_all),
                    ),
                    // На узком окне (1024) карточки идут по одной в ряд: в
                    // две колонки обрезались и названия блюд, и «счёт уже
                    // напечатан», и «Напечатать повторно».
                    for (var i = 0; i < _rounds.length; i += perRow) ...[
                      const SizedBox(height: 10),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var j = i; j < i + perRow; j++) ...[
                              if (j > i) const SizedBox(width: 10),
                              Expanded(
                                child: j < _rounds.length
                                    ? _RoundCard(
                                        round: _rounds[j],
                                        picked:
                                            !_all &&
                                            _picked.contains(_rounds[j].number),
                                        dimmed: _all,
                                        busy: _busy,
                                        onToggle: () =>
                                            _toggleRound(_rounds[j]),
                                        onReprint: () =>
                                            _print(reprint: _rounds[j]),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            GlassWindowNote(text: _error!, maxLines: 6),
          ],
          const SizedBox(height: 12),
          const GlassHair(),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: paper,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Container(width: 1, color: AppColors.hair),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              l10n.billPickerOnTheBill,
                              maxLines: 1,
                              style: const TextStyle(
                                fontFamily: AppStyle.fontFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink2,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  Money.format(_estimate),
                                  maxLines: 1,
                                  softWrap: false,
                                  style: AppStyle.tableNumber.copyWith(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w800,
                                    height: 44 / 40,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      GlassPrimaryButton(
                        key: const ValueKey('bill-picker-print'),
                        label: _printLabel(l10n, chosen),
                        icon: Icons.print_outlined,
                        busy: _busy,
                        onPressed: (chosen.isEmpty && !_servicesOnly) || _busy
                            ? null
                            : () => _print(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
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

/// One line of the running total under the list: 36 px, 15/600 и 15/700.
class _SumLine extends StatelessWidget {
  const _SumLine({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.body.copyWith(
                color: AppColors.ink2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          Text(
            value,
            maxLines: 1,
            softWrap: false,
            style: AppStyle.body.copyWith(color: color ?? AppColors.ink),
          ),
        ],
      ),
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
    return Material(
      color: on ? AppColors.soft : AppColors.glassStrong,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r14),
        side: BorderSide(
          color: on ? AppColors.ink : Colors.transparent,
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                GlassWindowTick(on: on),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppStyle.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.s3),
                Text(
                  total,
                  maxLines: 1,
                  softWrap: false,
                  style: AppStyle.sum.copyWith(color: AppColors.ink),
                ),
              ],
            ),
          ),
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
    final headInk = round.printed ? AppColors.ink2 : AppColors.ink;

    return Opacity(
      opacity: dimmed ? 0.6 : 1,
      child: GlassSurface(
        level: GlassLevel.strong,
        radius: AppRadius.r14,
        blur: false,
        clip: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: round.printed || dimmed ? null : onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      // A round already on paper is locked rather than
                      // ticked: ticking it again would quietly print a second
                      // bill for money that has been asked for once.
                      Opacity(
                        opacity: round.printed ? 0.55 : 1,
                        child: GlassWindowTick(
                          on: picked,
                          locked: round.printed,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _heading(l10n),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppStyle.body.copyWith(
                                color: headInk,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 1),
                            if (round.printed)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const GlassGlyph.of(
                                    Icons.check,
                                    size: 14,
                                    color: AppColors.ok,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      l10n.billPickerAlreadyPrinted,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppStyle.caption.copyWith(
                                        color: AppColors.ok,
                                        fontWeight: FontWeight.w700,
                                        height: 16 / 13,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else
                              Text(
                                _meta(l10n),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppStyle.caption.copyWith(
                                  color: AppColors.ink3,
                                  height: 16 / 13,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        Money.amount(round.subtotal),
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontFamily: AppStyle.fontFamily,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: headInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // The dishes, for reading only. With no control here the window
            // never offers a split it cannot print.
            Padding(
              padding: const EdgeInsets.fromLTRB(54, 4, 14, 12),
              child: Opacity(
                opacity: 0.7,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final item in round.items)
                      SizedBox(
                        height: 30,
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
                              maxLines: 1,
                              softWrap: false,
                              style: _lineStyle(item),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Asking again for a paper that has already been out is sometimes
            // exactly what the cashier wants — so it is said, not forbidden,
            // and it is a button of its own rather than a tick.
            if (round.printed) ...[
              const Spacer(),
              Padding(
                padding: const EdgeInsets.fromLTRB(54, 0, 14, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GlassWindowSoftPill(
                    label: l10n.billPickerReprint,
                    icon: Icons.print_outlined,
                    height: 48,
                    onPressed: busy ? null : onReprint,
                  ),
                ),
              ),
            ],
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

  TextStyle _lineStyle(PosOrderItem item) => AppStyle.body.copyWith(
    fontWeight: FontWeight.w600,
    height: 18 / 15,
    color: item.billed ? AppColors.ink2 : AppColors.ink3,
    decoration: item.billed ? null : TextDecoration.lineThrough,
  );
}

/// Открывает окно — одно.
///
/// Нажатия, накопившиеся, пока тяжёлая карточка перерисовывалась, приходили
/// в старое дерево, и каждое открывало своё окно поверх предыдущего. Пока
/// поверх карточки уже что-то открыто, её маршрут не верхний — нажатие
/// ничего не делает. Без общего флага: окно, закрытое как угодно, не
/// оставит его поднятым.
Future<void> showBillPicker(
  BuildContext context, {
  required PosOrder order,
  String? backLabel,
}) async {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  await showGlassOrderWindow<void>(
    context: context,
    backLabel: backLabel,
    builder: (_) => BillPickerDrawer(order: order),
  );
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../blocs/couriers/couriers_bloc.dart';
import '../blocs/couriers/couriers_event.dart';
import '../blocs/couriers/couriers_state.dart';
import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/app_permissions.dart';
import '../models/auth_user.dart';
import '../models/courier_delivery.dart';
import '../models/pos_order.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'confirm_dialog.dart';
import 'courier_drawers.dart';
import 'courier_labels.dart';
import 'delivery_stage.dart';
import 'ds/ds.dart';

/// Reads one delivery order's run and hands its [DeliveryStage] down.
///
/// Asks the box for the run on its first build, so the stage badge works on
/// a folded card too — before, the run was only read once the courier block
/// was on screen. The bloc drops a second ask while the first is in the air.
class DeliveryStageBuilder extends StatefulWidget {
  const DeliveryStageBuilder({
    super.key,
    required this.order,
    required this.builder,
  });

  final PosOrder order;
  final Widget Function(
    BuildContext context,
    DeliveryStage stage,
    CouriersState couriers,
  )
  builder;

  @override
  State<DeliveryStageBuilder> createState() => _DeliveryStageBuilderState();
}

class _DeliveryStageBuilderState extends State<DeliveryStageBuilder> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant DeliveryStageBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The list reuses card elements as orders move between rows.
    if (oldWidget.order.id != widget.order.id) _load();
  }

  void _load() {
    final orderId = widget.order.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CouriersBloc>().add(CouriersLoadForOrder(orderId));
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CouriersBloc, CouriersState>(
      builder: (context, couriers) => widget.builder(
        context,
        deliveryStage(widget.order, couriers.deliveryFor(widget.order.id))!,
        couriers,
      ),
    );
  }
}

/// What is going on in the work this panel can be busy with.
enum _Busy { pay, card, foodBack, reassign, delivered }

/// Everything about the delivery on the order's own card: who carries it,
/// where it has got to, the money, and the one thing to press next.
///
/// Replaces the courier block for a box that sends `courierDue`. The courier
/// pays the cafe at pickup — the bill without the delivery fee — so the money
/// button is here, beside the courier, rather than the card's general
/// "Pay". A failed run is settled here as well: the food comes back and the
/// courier gets their money back, or the order goes to someone else.
class OrderDeliveryPanel extends StatefulWidget {
  const OrderDeliveryPanel({
    super.key,
    required this.order,
    required this.stage,
    required this.couriers,
  });

  final PosOrder order;
  final DeliveryStage stage;
  final CouriersState couriers;

  @override
  State<OrderDeliveryPanel> createState() => _OrderDeliveryPanelState();
}

class _OrderDeliveryPanelState extends State<OrderDeliveryPanel> {
  _Busy? _busy;

  /// Said under the button, not in a snackbar: this is money, and a snackbar
  /// is gone before anyone has read it.
  String? _error;

  /// Ticks the "on the way N min" line over while a paid courier is out.
  Timer? _ticker;

  PosOrder get _order => widget.order;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _keepTicking(bool wanted) {
    if (wanted && _ticker == null) {
      _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!wanted && _ticker != null) {
      _ticker!.cancel();
      _ticker = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final stage = widget.stage;
    final couriers = widget.couriers;
    final delivery = couriers.deliveryFor(_order.id);

    _keepTicking(stage == DeliveryStage.paidOnTheWay);

    if (stage == DeliveryStage.cancelled) return const SizedBox.shrink();
    if (stage == DeliveryStage.delivered) {
      return _deliveredLine(l10n, delivery);
    }

    // Until the box has answered there is nothing honest to draw — "waiting
    // for a courier" would be a guess. A box that could not answer is said
    // out loud, though: a silent card would hide the money button with it.
    if (!couriers.knows(_order.id)) {
      if (!couriers.failedToLoad(_order.id)) return const SizedBox.shrink();
      return _box(null, [
        Text(
          l10n.courierLoadFailed,
          style: AppStyle.caption.copyWith(color: AppColors.ink3),
        ),
        const SizedBox(height: AppSpace.s2),
        GlassPanelPill(
          key: const ValueKey('delivery-retry'),
          label: l10n.retry,
          icon: Icons.refresh,
          onPressed: () => context.read<CouriersBloc>().add(
            CouriersLoadForOrder(_order.id, force: true),
          ),
        ),
      ]);
    }

    return _box(deliveryStagePanelTone(stage), [
      _courierRow(l10n, delivery!),
      ..._stageLines(l10n, stage, delivery),
      ..._actions(l10n, stage, delivery),
      if (_error != null) ...[
        const SizedBox(height: AppSpace.s2),
        _errorLine(_error!),
      ],
    ]);
  }

  // ---------------------------------------------------------------- pieces

  Widget _box(DsTone? tone, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.s2),
    child: Container(
      key: const ValueKey('delivery-panel'),
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: tone?.fill ?? AppColors.soft,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    ),
  );

  Widget _courierRow(AppLocalizations l10n, CourierDelivery delivery) {
    final status = delivery.status;
    return Row(
      children: [
        const GlassGlyph.of(
          Icons.local_shipping_outlined,
          size: 18,
          color: AppColors.ink2,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            delivery.courier?.name ?? l10n.waitingForCourier,
            style: AppStyle.label.copyWith(
              color: delivery.hasCourier ? AppColors.ink : AppColors.ink2,
              fontWeight: delivery.hasCourier
                  ? FontWeight.w800
                  : FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (delivery.hasCourier && status != null) ...[
          const SizedBox(width: AppSpace.s2),
          // Gives way before the name does: "Ждёт ответа" beside a long name
          // overflowed the 280px column.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: GlassChip(
              label: deliveryStatusLabel(context, status),
              kind: deliveryStatusChipKind(status),
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _stageLines(
    AppLocalizations l10n,
    DeliveryStage stage,
    CourierDelivery delivery,
  ) {
    final money = DeliveryMoney.of(_order);
    final courier = delivery.courier?.name ?? '';
    switch (stage) {
      case DeliveryStage.deliveredAwaitingCard:
        final at = delivery.deliveredAt;
        return _stageLine(
          DsTone.warning,
          Icons.credit_card,
          l10n.stageDeliveredAwaitingCard,
          at == null ? null : DateFormat('HH:mm').format(at.toLocal()),
        );
      case DeliveryStage.takenUnpaid:
        return _stageLine(
          DsTone.warning,
          Icons.warning_amber,
          l10n.stageTakenUnpaid,
          courier.isEmpty
              ? null
              : l10n.stageTakenUnpaidOwes(courier, Money.format(money.toPay)),
        );
      case DeliveryStage.paidOnTheWay:
        final since = delivery.pickedUpAt;
        return _stageLine(
          DsTone.success,
          Icons.check,
          l10n.stagePaidOnTheWay,
          since == null
              ? Money.format(money.due)
              : l10n.stageOnTheWayFor(
                  Money.format(money.due),
                  DateTime.now().difference(since).inMinutes.clamp(0, 9999),
                ),
        );
      case DeliveryStage.paidWaiting:
        return _stageLine(
          DsTone.success,
          Icons.check,
          l10n.stagePaidWaiting,
          l10n.stagePaidWaitingSub(Money.format(money.due)),
        );
      case DeliveryStage.paidOnline:
        return _stageLine(
          DsTone.success,
          Icons.credit_card,
          l10n.stagePaidOnline,
          null,
        );
      case DeliveryStage.failed:
        final reason = failReasonLabel(l10n, delivery.failReason);
        final at = delivery.failedAt;
        return _stageLine(
          DsTone.error,
          Icons.error_outline,
          reason == null ? l10n.statusFailed : l10n.stageNotDelivered(reason),
          at == null ? null : DateFormat('HH:mm').format(at.toLocal()),
        );
      case DeliveryStage.cancelled:
      case DeliveryStage.delivered:
      case DeliveryStage.courierToPay:
      case DeliveryStage.cooking:
      case DeliveryStage.noCourier:
        return const [];
    }
  }

  List<Widget> _stageLine(
    DsTone tone,
    IconData icon,
    String title,
    String? subtitle,
  ) => [
    const SizedBox(height: AppSpace.s2),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassGlyph.of(icon, size: 18, color: tone.foreground),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: AppStyle.label.copyWith(color: tone.foreground),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: AppStyle.caption.copyWith(
                    color: tone == DsTone.error
                        ? AppColors.tintInk
                        : AppColors.ink2,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  ];

  List<Widget> _actions(
    AppLocalizations l10n,
    DeliveryStage stage,
    CourierDelivery delivery,
  ) {
    final user = context.watch<AuthProvider>().user;
    final canPay = user?.canCapturePayments ?? false;
    final canAssign = user?.canAssignDeliveries ?? false;
    final money = DeliveryMoney.of(_order);

    switch (stage) {
      case DeliveryStage.noCourier:
        return [
          ..._courierControls(l10n, delivery, canAssign),
          if (money.toPay > 0) ...[
            const SizedBox(height: AppSpace.s2),
            _caption(l10n.courierWillPayOnPickup(Money.format(money.toPay))),
          ],
        ];
      case DeliveryStage.cooking:
      case DeliveryStage.courierToPay:
        return [
          ..._courierPaidButton(
            l10n,
            money,
            primary: stage == DeliveryStage.courierToPay,
            allowed: canPay,
          ),
          ..._courierControls(l10n, delivery, canAssign),
        ];
      case DeliveryStage.takenUnpaid:
        return _courierPaidButton(l10n, money, primary: true, allowed: canPay);
      case DeliveryStage.deliveredAwaitingCard:
        return _cardReceivedButton(l10n, allowed: canPay);
      case DeliveryStage.paidOnline:
        return [
          ..._courierControls(l10n, delivery, canAssign),
          ..._deliveredButton(l10n, allowed: canPay || canAssign),
        ];
      case DeliveryStage.paidWaiting:
        // The courier's money is in: changing hands now would leave it with
        // the wrong person. Only an order nobody carries can be given out.
        // Either way the cafe can say it was delivered — the order used to
        // stay "Оплачено курьером" for good when the courier did not tap
        // Delivered in their app (Rasul, 4 Dec 2026).
        return [
          if (!delivery.hasCourier)
            ..._courierControls(l10n, delivery, canAssign),
          ..._deliveredButton(l10n, allowed: canPay || canAssign),
        ];
      case DeliveryStage.paidOnTheWay:
        return _deliveredButton(l10n, allowed: canPay || canAssign);
      case DeliveryStage.failed:
        return _failedActions(l10n, money, canPay, canAssign, user);
      case DeliveryStage.cancelled:
      case DeliveryStage.delivered:
        return const [];
    }
  }

  /// Name, change or take off the courier — what the till could always do,
  /// for whoever may hand out deliveries.
  List<Widget> _courierControls(
    AppLocalizations l10n,
    CourierDelivery delivery,
    bool canAssign,
  ) {
    if (!canAssign) return const [];
    if (!delivery.hasCourier) {
      return [
        const SizedBox(height: AppSpace.s2),
        // Чёрная таблетка — подсказка следующего шага; красная кнопка на
        // карточке одна, и это деньги.
        GlassPanelPill(
          key: const ValueKey('delivery-assign'),
          label: l10n.assignCourier,
          icon: Icons.local_shipping_outlined,
          next: true,
          busy: widget.couriers.isSaving,
          onPressed: _pickCourier,
        ),
      ];
    }
    final status = delivery.status;
    // Once the courier has set off the run is theirs; whatever happens next
    // arrives by sync.
    if (status == null || !status.isBeforeTheRoad) return const [];
    return [
      const SizedBox(height: AppSpace.s2),
      GlassPanelPill(
        key: const ValueKey('delivery-reassign'),
        label: l10n.reassignCourier,
        onPressed: _pickCourier,
      ),
      const SizedBox(height: AppSpace.s2),
      GlassPanelPill(
        key: const ValueKey('delivery-unassign'),
        label: l10n.unassignCourier,
        danger: true,
        onPressed: _unassign,
      ),
    ];
  }

  List<Widget> _courierPaidButton(
    AppLocalizations l10n,
    DeliveryMoney money, {
    required bool primary,
    required bool allowed,
  }) {
    if (money.toPay <= 0) return const [];
    return [
      const SizedBox(height: AppSpace.s3),
      _gated(
        allowed: allowed,
        hint: l10n.needsPaymentRight,
        // No icon: in the 280px column the label needs every pixel —
        // "Курьер оплатил 1250.00 TMT" only fits without one.
        // Главная кнопка панели, когда заказ готов; до того — тихая таблетка.
        button: primary
            ? GlassPrimaryButton.compact(
                key: const ValueKey('courier-paid'),
                label: l10n.courierPaidAction(Money.format(money.toPay)),
                expand: true,
                busy: _busy == _Busy.pay,
                onPressed: allowed && _busy == null ? _courierPaid : null,
              )
            : GlassPanelPill(
                key: const ValueKey('courier-paid'),
                label: l10n.courierPaidAction(Money.format(money.toPay)),
                busy: _busy == _Busy.pay,
                onPressed: allowed && _busy == null ? _courierPaid : null,
              ),
      ),
      const SizedBox(height: AppSpace.s1),
      _caption(l10n.courierWillCollect(Money.format(money.fromGuest))),
    ];
  }

  /// "Доставлен": the courier has handed the food over and did not tap it
  /// in their app. The box marks the run delivered and closes the order the
  /// courier has paid for.
  List<Widget> _deliveredButton(
    AppLocalizations l10n, {
    required bool allowed,
  }) {
    return [
      const SizedBox(height: AppSpace.s3),
      _gated(
        allowed: allowed,
        hint: l10n.needsPaymentRight,
        button: GlassPanelPill(
          key: const ValueKey('delivery-delivered'),
          label: l10n.markDeliveredAction,
          icon: Icons.check,
          busy: _busy == _Busy.delivered,
          onPressed: allowed && _busy == null ? _markDelivered : null,
        ),
      ),
      const SizedBox(height: AppSpace.s1),
      _caption(l10n.markDeliveredCaption),
    ];
  }

  /// A card order delivered and paid at the door: record the card payment
  /// for what is still due — the whole total on an unpaid order — and the
  /// box closes it.
  List<Widget> _cardReceivedButton(
    AppLocalizations l10n, {
    required bool allowed,
  }) {
    final amount = _order.amountDue;
    if (amount <= 0) return const [];
    return [
      const SizedBox(height: AppSpace.s3),
      _gated(
        allowed: allowed,
        hint: l10n.needsPaymentRight,
        // The sum goes underneath: "Оплата картой получена — 1250.00 TMT"
        // is cut short in the 280px column, and the figure is what matters.
        button: GlassPrimaryButton.compact(
          key: const ValueKey('card-received'),
          label: l10n.cardPaymentReceivedAction,
          expand: true,
          busy: _busy == _Busy.card,
          onPressed: allowed && _busy == null ? _cardReceived : null,
        ),
      ),
      const SizedBox(height: AppSpace.s1),
      _caption(
        l10n.cardPaymentAmountCaption(Money.format(amount)),
        color: AppColors.ink2,
      ),
    ];
  }

  List<Widget> _failedActions(
    AppLocalizations l10n,
    DeliveryMoney money,
    bool canPay,
    bool canAssign,
    AuthUser? user,
  ) {
    // Whoever takes the courier's money may give it back (Rasul, 17 Oct).
    final canReturn = user?.canReturnCourierMoney ?? false;
    final paid = money.courierHasPaidSomething;
    // Handing it on gives the first courier their money back, so it needs
    // both: the right to name couriers and the right to the money.
    final canHandOn = canAssign && (!paid || canReturn);
    return [
      const SizedBox(height: AppSpace.s3),
      _gated(
        allowed: canReturn,
        hint: l10n.needsPaymentRight,
        // Белая таблетка с красной подписью: на бледно-красной панели
        // сорванной поездки она читается кнопкой и без обводки.
        button: GlassPanelPill(
          key: const ValueKey('food-returned'),
          label: l10n.foodReturned,
          icon: Icons.arrow_back,
          danger: true,
          busy: _busy == _Busy.foodBack,
          onPressed: canReturn && _busy == null ? _foodReturned : null,
        ),
      ),
      const SizedBox(height: AppSpace.s1),
      _caption(
        paid
            ? l10n.foodReturnedCaption(Money.format(money.paidByCourier))
            : l10n.foodReturnedCaptionNoMoney,
        color: AppColors.ink2,
      ),
      const SizedBox(height: AppSpace.s2),
      _gated(
        allowed: canHandOn,
        hint: canAssign ? l10n.needsPaymentRight : l10n.needsAssignRight,
        button: GlassPanelPill(
          key: const ValueKey('failed-reassign'),
          label: l10n.reassignCourier,
          busy: _busy == _Busy.reassign,
          onPressed: canHandOn && _busy == null ? _reassignAfterFailure : null,
        ),
      ),
      const SizedBox(height: AppSpace.s2),
      _caption(l10n.waitingForFoodBack),
    ];
  }

  /// A button this person may not press stays on screen, greyed, with why
  /// underneath — a button that vanishes leaves nobody knowing it exists.
  Widget _gated({
    required bool allowed,
    required String hint,
    required Widget button,
  }) {
    if (allowed) return button;
    return Tooltip(
      message: hint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          button,
          const SizedBox(height: AppSpace.s1),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const GlassGlyph.of(
                Icons.lock_outline,
                size: 14,
                color: AppColors.ink3,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  hint,
                  style: AppStyle.caption.copyWith(color: AppColors.ink3),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _unassign() =>
      context.read<CouriersBloc>().add(CouriersUnassign(_order.id));

  /// «Снять с заказа» в окне курьера — тогда же, когда кнопка есть в панели:
  /// курьер назван и ещё не выехал.
  VoidCallback? _unassignIfAllowed(CourierDelivery? delivery) {
    final status = delivery?.status;
    final allowed =
        (delivery?.hasCourier ?? false) &&
        status != null &&
        status.isBeforeTheRoad;
    return allowed ? _unassign : null;
  }

  Widget _caption(String text, {Color color = AppColors.ink3}) => Text(
    text,
    textAlign: TextAlign.center,
    style: AppStyle.caption.copyWith(color: color),
  );

  Widget _errorLine(String text) => Row(
    key: const ValueKey('delivery-error'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const GlassGlyph.of(
        Icons.error_outline,
        size: 16,
        color: AppColors.tintInk,
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          text,
          style: AppStyle.caption.copyWith(
            color: AppColors.tintInk,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );

  Widget _deliveredLine(AppLocalizations l10n, CourierDelivery? delivery) {
    final at = delivery?.deliveredAt ?? _order.updatedAt;
    final time = at == null ? '' : DateFormat('HH:mm').format(at.toLocal());
    final name = delivery?.courier?.name;
    final money = DeliveryMoney.of(_order);
    final text = name == null
        ? l10n.deliveredAtTime(time)
        : _order.isCardPayment || money.due <= 0
        ? '$name · ${l10n.deliveredAtTime(time)}'
        : l10n.deliveredSummary(name, Money.format(money.due), time);
    return Padding(
      key: const ValueKey('delivery-history'),
      padding: const EdgeInsets.only(top: AppSpace.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GlassGlyph.of(Icons.check, size: 16, color: AppColors.ink3),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Text(
              text,
              style: AppStyle.caption.copyWith(color: AppColors.ink2),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- actions

  /// Runs one money move with the button busy, and puts what went wrong
  /// under it. On failure the list is re-read: if the box did take the money
  /// after all, the stage moves on by itself and the button goes away —
  /// which is the guard against paying twice.
  Future<bool> _run(_Busy what, Future<void> Function() action) async {
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    setState(() {
      _busy = what;
      _error = null;
    });
    try {
      await action();
      return true;
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiRefusal
              ? error.message
              : error is BoxTooOld
              ? l10n.markDeliveredNeedsBoxUpdate
              : l10n.moneyNotSaved,
        );
      }
      try {
        await orders.softRefresh();
      } catch (_) {
        // The line under the button already says it did not go through.
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _courierPaid() async {
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    final money = DeliveryMoney.of(_order);
    final amount = money.toPay;
    final courier = widget.couriers.deliveryFor(_order.id)?.courier?.name ?? '';

    final ok = await showConfirmDialog(
      context: context,
      title: l10n.courierPaidConfirmTitle(Money.format(amount)),
      message: l10n.courierPaidConfirmBody(
        courier,
        Money.format(money.fromGuest),
      ),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.paymentTake(Money.format(amount)),
    );
    if (ok != true || !mounted) return;
    // An ordinary cash payment on the box, into the open shift. No change to
    // give and no amount to type: the courier hands over exactly this.
    await _run(
      _Busy.pay,
      () =>
          orders.payOrder(_order.id, amount, type: 'CASH', givenAmount: amount),
    );
  }

  Future<void> _cardReceived() async {
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    final amount = _order.amountDue;

    final ok = await showConfirmDialog(
      context: context,
      title: l10n.cardPaymentConfirmTitle(Money.format(amount)),
      message: l10n.cardPaymentConfirmBody,
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.paymentTake(Money.format(amount)),
    );
    if (ok != true || !mounted) return;
    // The ordinary card payment on the box. Once the whole total is in, the
    // box closes a delivered card order by itself.
    await _run(
      _Busy.card,
      () => orders.payOrder(_order.id, amount, type: 'CARD'),
    );
  }

  Future<void> _markDelivered() async {
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    final couriers = context.read<CouriersBloc>();

    final ok = await showConfirmDialog(
      context: context,
      title: l10n.markDeliveredConfirmTitle,
      message: l10n.markDeliveredConfirmBody,
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.markDeliveredAction,
    );
    if (ok != true || !mounted) return;
    final done = await _run(
      _Busy.delivered,
      () => orders.markDelivered(_order.id),
    );
    if (done) couriers.add(CouriersLoadForOrder(_order.id, force: true));
  }

  Future<void> _foodReturned() async {
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    final couriers = context.read<CouriersBloc>();
    final money = DeliveryMoney.of(_order);
    final paid = money.courierHasPaidSomething;
    final amount = Money.format(money.paidByCourier);

    final ok = await showConfirmDialog(
      context: context,
      title: paid
          ? l10n.foodReturnedConfirmTitle(amount)
          : l10n.cancelOrderTitle,
      message: paid
          ? l10n.foodReturnedConfirmBody
          : l10n.foodReturnedConfirmBodyNoMoney,
      cancelLabel: l10n.cancel,
      confirmLabel: paid ? l10n.giveBack(amount) : l10n.cancelOrderAction,
      confirmIsDestructive: true,
    );
    if (ok != true || !mounted) return;
    final done = await _run(
      _Busy.foodBack,
      () => orders.courierReturned(_order.id),
    );
    if (done) couriers.add(CouriersLoadForOrder(_order.id, force: true));
  }

  /// After a failed run: another courier gets it. The first one's money goes
  /// back to them first, and the new one pays at pickup — no courier ever
  /// owes another (Rasul, 17 Oct). The same courier trying again keeps their
  /// money where it is.
  Future<void> _reassignAfterFailure() async {
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    final bloc = context.read<CouriersBloc>();
    final money = DeliveryMoney.of(_order);
    final previous = bloc.state.deliveryFor(_order.id)?.courier;

    final courierId = await showAssignCourierDrawer(
      context: context,
      couriers: bloc.state.assignable,
      order: _order,
      delivery: bloc.state.deliveryFor(_order.id),
    );
    if (courierId == null || !mounted) return;

    if (money.courierHasPaidSomething && courierId != previous?.id) {
      final amount = Money.format(money.paidByCourier);
      final ok = await showConfirmDialog(
        context: context,
        title: l10n.reassignCourier,
        message: l10n.reassignRefundBody(amount, previous?.name ?? ''),
        cancelLabel: l10n.cancel,
        confirmLabel: l10n.giveBack(amount),
      );
      if (ok != true || !mounted) return;
      final refunded = await _run(
        _Busy.reassign,
        () => orders.courierReturned(_order.id, cancel: false),
      );
      if (!refunded) return;
    }
    bloc.add(CouriersAssign(orderId: _order.id, courierId: courierId));
  }

  Future<void> _pickCourier() async {
    final bloc = context.read<CouriersBloc>();
    final delivery = bloc.state.deliveryFor(_order.id);
    final courierId = await showAssignCourierDrawer(
      context: context,
      couriers: bloc.state.assignable,
      order: _order,
      delivery: delivery,
      onUnassign: _unassignIfAllowed(delivery),
    );
    if (courierId == null) return;
    bloc.add(CouriersAssign(orderId: _order.id, courierId: courierId));
  }
}

/// Кнопка панели доставки и блока курьера: белая таблетка 44 px во всю
/// ширину колонки (`GlassPill`), опасная — красной подписью, подсказка
/// следующего шага ([next]) — чёрная. Пока её дело идёт, не нажимается и
/// крутит колесо справа.
class GlassPanelPill extends StatelessWidget {
  const GlassPanelPill({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.danger = false,
    this.next = false,
    this.busy = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool danger;

  /// Чёрная: то, что на этом заказе делают следующим («Назначить»).
  final bool next;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final pill = GlassPill(
      label: label,
      icon: icon,
      height: AppLayout.touchMin,
      horizontalPadding: 12,
      tone: next
          ? GlassPillTone.selected
          : (danger ? GlassPillTone.danger : GlassPillTone.strong),
      blur: false,
      expand: true,
      onPressed: busy ? null : onPressed,
    );
    if (!busy) return pill;
    return Stack(
      alignment: Alignment.centerRight,
      children: [
        pill,
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: next ? AppColors.onSelected : AppColors.ink3,
            ),
          ),
        ),
      ],
    );
  }
}

/// Чип состояния поездки в красках «Стекла».
GlassChipKind deliveryStatusChipKind(DeliveryRunStatus status) =>
    switch (deliveryStatusTone(status)) {
      DsTone.success => GlassChipKind.ok,
      DsTone.warning => GlassChipKind.wait,
      DsTone.error => GlassChipKind.tint,
      DsTone.info => GlassChipKind.book,
      _ => GlassChipKind.soft,
    };

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/courier_delivery.dart';
import '../models/pos_order.dart';
import 'ds/ds.dart';

/// Where a delivery order stands, money and courier together.
///
/// The courier pays the cafe at pickup — the bill without the delivery fee —
/// and the order only closes once they have delivered it. Neither the order
/// status nor the run status says that alone: an order back at READY after a
/// failed run looks like a fresh one, and a paid one is not closed any more.
/// So the stage is worked out here, once, and every part of the card and the
/// delivery list draws from it rather than reading `orderStatus` itself.
///
/// Ordered as the design table reads, top to bottom; [deliveryStage] takes
/// the first that matches.
enum DeliveryStage {
  /// The order came off. History.
  cancelled,

  /// Delivered (and, for cash, paid by the courier). History.
  delivered,

  /// The courier could not deliver. The food is on its way back, or back.
  failed,

  /// The guest paid by card online; the courier owes nothing.
  paidOnline,

  /// The courier paid and is on the road.
  paidOnTheWay,

  /// The courier paid and has not collected the food yet.
  paidWaiting,

  /// The courier is on the road — or has even delivered — without paying.
  takenUnpaid,

  /// Delivered, paid by card at the door, and the card payment is not on
  /// the till yet. The courier owes nothing; the cashier records the card
  /// payment, and the box closes the order once the whole total is in.
  deliveredAwaitingCard,

  /// The food is ready and a courier is named: take their money.
  courierToPay,

  /// A courier is named, the kitchen is still on it.
  cooking,

  /// Nobody is carrying it yet (or the one asked said no).
  noCourier;

  /// Only these two are finished with; everything else stays in the live
  /// list and in the delivery tile's count, even once the money is in.
  bool get isHistory =>
      this == DeliveryStage.cancelled || this == DeliveryStage.delivered;

  bool get isActive => !isHistory;

  /// The courier's money is with the cafe (or the guest paid online).
  bool get isSettled =>
      this == DeliveryStage.paidOnline ||
      this == DeliveryStage.paidOnTheWay ||
      this == DeliveryStage.paidWaiting;

  /// The courier paid the cafe at pickup and the order is not closed yet —
  /// the «Оплачено курьером» list, which the cashier closes in one go. A card
  /// paid online is not here: no courier's money changed hands for it.
  bool get isPaidByCourier =>
      this == DeliveryStage.paidWaiting || this == DeliveryStage.paidOnTheWay;

  /// Where the stage sorts in the live delivery list — the more urgent, the
  /// higher. Within a rank the server's order stands.
  int get urgency => switch (this) {
    DeliveryStage.failed => 0,
    DeliveryStage.takenUnpaid => 1,
    DeliveryStage.deliveredAwaitingCard => 1,
    DeliveryStage.courierToPay => 2,
    DeliveryStage.noCourier => 3,
    DeliveryStage.cooking => 4,
    DeliveryStage.paidWaiting => 5,
    DeliveryStage.paidOnTheWay => 6,
    DeliveryStage.paidOnline => 6,
    DeliveryStage.delivered => 7,
    DeliveryStage.cancelled => 8,
  };
}

/// Below this a sum is nothing — the box rounds to the tetrit, the doubles
/// here do not.
const double _kCent = 0.005;

/// The money a delivery stage is drawn with.
///
/// Read off what the box sends ([PosOrder.courierDue] / `courierDueLeft`)
/// rather than worked out here, so the till and the box can never disagree
/// about what the courier owes.
class DeliveryMoney {
  const DeliveryMoney({
    required this.toPay,
    required this.due,
    required this.fee,
    required this.paidByCourier,
  });

  factory DeliveryMoney.of(PosOrder order) {
    // Paid by card: the courier pays nothing at pickup, whether or not the
    // card payment has gone through — the box says 0 and so does the cloud.
    // Forced here too, so a stale copy of the order cannot ask for money.
    if (order.isCardPayment) {
      return DeliveryMoney(
        toPay: 0,
        due: 0,
        fee: order.deliveryFee,
        paidByCourier: 0,
      );
    }
    final due = order.courierDue ?? 0;
    final left = order.courierDueLeft ?? due;
    return DeliveryMoney(
      toPay: left < 0 ? 0 : left,
      due: due < 0 ? 0 : due,
      fee: order.deliveryFee,
      // What a "food is back" refund gives the courier: the box refunds every
      // captured payment.
      paidByCourier: order.amountPaid,
    );
  }

  /// X — what the courier pays the cafe now.
  final double toPay;

  /// X0 — what the courier pays in all, for the history lines.
  final double due;

  /// The delivery fee, which the courier collects from the guest and keeps.
  final double fee;

  /// What the courier has handed over so far.
  final double paidByCourier;

  /// Y — what the courier will collect from the guest.
  double get fromGuest => toPay + fee;

  bool get courierHasPaidSomething => paidByCourier > _kCent;
}

/// Whether this order is drawn the new way — the courier pays at pickup.
///
/// A box older than that change sends no `courierDue`; for it the till keeps
/// drawing a delivery exactly as before, payment button and all. Null for
/// anything that is not a delivery.
bool isCourierPrepayDelivery(PosOrder order) =>
    order.orderType.toUpperCase() == 'DELIVERY' && order.courierDue != null;

/// The stage of a delivery order, or null when the order is not drawn the
/// new way: not a delivery, or a delivery from a box that does not send
/// `courierDue` (see [isCourierPrepayDelivery]).
///
/// [delivery] is the run as the box last told it, null while it is still
/// being read. Without it nothing is guessed about the courier: the order
/// alone can still say cancelled, delivered, paid or on the road (the order
/// status turns OUT_FOR_DELIVERY when the courier collects), and everything
/// else is [DeliveryStage.noCourier] — which shows the order's own status and
/// no money button.
DeliveryStage? deliveryStage(PosOrder order, CourierDelivery? delivery) {
  if (!isCourierPrepayDelivery(order)) return null;

  final status = order.orderStatus.toUpperCase();
  final run = delivery?.status;
  final isCard = order.isCardPayment;
  final paidOnline = isCard && order.amountDue <= _kCent;
  final prepaid = !isCard && (order.courierDueLeft ?? 0) <= _kCent;

  if (status == 'CANCELLED') return DeliveryStage.cancelled;

  final delivered =
      status == 'DELIVERED' ||
      status == 'CLOSED' ||
      run == DeliveryRunStatus.delivered;
  if (delivered) {
    // A delivered order the courier never paid for is not history: the box
    // keeps it open until the money is in, and so does the till.
    if (status != 'CLOSED' && !isCard && !prepaid) {
      return DeliveryStage.takenUnpaid;
    }
    // Card at the door: the courier owes nothing, but the guest's card
    // payment still has to reach the till. Until it does the box keeps the
    // order DELIVERED and unpaid — sent to history here, the money was lost.
    if (status != 'CLOSED' && isCard && !paidOnline) {
      return DeliveryStage.deliveredAwaitingCard;
    }
    return DeliveryStage.delivered;
  }

  if (run == DeliveryRunStatus.failed) return DeliveryStage.failed;
  if (paidOnline) return DeliveryStage.paidOnline;

  final onTheRoad =
      run == DeliveryRunStatus.pickedUp ||
      run == DeliveryRunStatus.onTheRoad ||
      status == 'OUT_FOR_DELIVERY';

  if (prepaid) {
    return onTheRoad ? DeliveryStage.paidOnTheWay : DeliveryStage.paidWaiting;
  }

  final courierNamed =
      delivery != null &&
      delivery.hasCourier &&
      (run == DeliveryRunStatus.pendingAcceptance ||
          run == DeliveryRunStatus.assigned);

  // Card, not paid yet: the courier owes nothing, so there is no money
  // stage — only whether someone is carrying it. The order's own status
  // ("В пути") speaks for a courier on the road.
  if (isCard) {
    return courierNamed || onTheRoad
        ? DeliveryStage.cooking
        : DeliveryStage.noCourier;
  }

  if (onTheRoad) return DeliveryStage.takenUnpaid;
  if (!courierNamed) return DeliveryStage.noCourier;

  return status == 'READY' ? DeliveryStage.courierToPay : DeliveryStage.cooking;
}

/// The live delivery list cut in two: what still needs the cashier, and
/// what the courier has already paid for at pickup («Оплачено курьером»).
///
/// The cafe used to keep the paid ones in the same list until each was
/// marked delivered by hand, and on a busy evening they buried the ones
/// still owing money (Rasul for Lounge Bar, 6 Dec 2026). The order of each
/// half is the order [orders] came in.
({List<PosOrder> open, List<PosOrder> courierPaid}) splitCourierPaid(
  List<PosOrder> orders,
  CourierDelivery? Function(String orderId) runOf,
) {
  final open = <PosOrder>[];
  final paid = <PosOrder>[];
  for (final order in orders) {
    final stage = deliveryStage(order, runOf(order.id));
    (stage?.isPaidByCourier ?? false ? paid : open).add(order);
  }
  return (open: open, courierPaid: paid);
}

/// Why the courier could not deliver, in the console's language. Null when
/// the box did not say.
String? failReasonLabel(AppLocalizations l10n, String? reason) {
  switch (reason?.toUpperCase()) {
    case null:
    case '':
      return null;
    case 'NO_ANSWER':
      return l10n.failReasonNoAnswer;
    case 'WRONG_ADDRESS':
      return l10n.failReasonWrongAddress;
    case 'REFUSED':
      return l10n.failReasonRefused;
    default:
      return l10n.failReasonOther;
  }
}

/// What the header badge says for a stage, or null where the order's own
/// status badge is the right one (no courier yet, still cooking, cancelled).
({String label, DsTone tone, IconData icon})? deliveryStageBadge(
  AppLocalizations l10n,
  DeliveryStage stage,
  CourierDelivery? delivery,
) {
  switch (stage) {
    case DeliveryStage.cancelled:
    case DeliveryStage.noCourier:
    case DeliveryStage.cooking:
      return null;
    case DeliveryStage.delivered:
      return (
        label: l10n.orderStatusDelivered,
        tone: DsTone.neutral,
        icon: Icons.check_circle_outline,
      );
    case DeliveryStage.failed:
      final reason = failReasonLabel(l10n, delivery?.failReason);
      return (
        label: reason == null
            ? l10n.statusFailed
            : l10n.stageNotDelivered(reason),
        tone: DsTone.error,
        icon: Icons.report_gmailerrorred,
      );
    case DeliveryStage.paidOnline:
      return (
        label: l10n.stagePaidOnline,
        tone: DsTone.success,
        icon: Icons.credit_card,
      );
    case DeliveryStage.paidOnTheWay:
      return (
        label: l10n.stagePaidOnTheWay,
        tone: DsTone.success,
        icon: Icons.delivery_dining,
      );
    case DeliveryStage.paidWaiting:
      return (
        label: l10n.stagePaidWaiting,
        tone: DsTone.success,
        icon: Icons.check_circle,
      );
    case DeliveryStage.deliveredAwaitingCard:
      return (
        label: l10n.stageDeliveredAwaitingCard,
        tone: DsTone.warning,
        icon: Icons.credit_card,
      );
    case DeliveryStage.takenUnpaid:
      return (
        label: l10n.stageTakenUnpaid,
        tone: DsTone.warning,
        icon: Icons.warning_amber,
      );
    case DeliveryStage.courierToPay:
      return (
        label: l10n.stageCourierToPay,
        tone: DsTone.info,
        icon: Icons.payments_outlined,
      );
  }
}

/// The tone the delivery panel is tinted with; null keeps it the plain grey
/// of a stage where nothing has happened to the money yet.
DsTone? deliveryStagePanelTone(DeliveryStage stage) => switch (stage) {
  DeliveryStage.takenUnpaid ||
  DeliveryStage.deliveredAwaitingCard => DsTone.warning,
  DeliveryStage.paidOnTheWay ||
  DeliveryStage.paidWaiting ||
  DeliveryStage.paidOnline => DsTone.success,
  DeliveryStage.failed => DsTone.error,
  _ => null,
};

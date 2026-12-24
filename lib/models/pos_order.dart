import '../utils/menu_id_registry.dart';
import '../utils/snapshot_name.dart';
import '../utils/bill_discounts.dart';
import '../utils/order_number.dart';

double parseApiDecimal(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

class PosOrder {
  const PosOrder({
    required this.id,
    required this.orderNumber,
    required this.orderType,
    required this.orderStatus,
    required this.total,
    this.subtotal = 0,
    this.discountTotal = 0,
    this.promotions = const [],
    this.amountPaid = 0,
    this.billAmount,
    this.writeOffAmount = 0,
    this.writeOffReason,
    this.cancelledReason,
    this.serviceCharge = 0,
    this.serviceChargePercent,
    this.deliveryAddress,
    this.deliveryRegionId,
    this.deliveryRegion,
    this.hasMapPoint = false,
    this.deliveryFee = 0,
    this.bookingFee = 0,
    this.courierDue,
    this.courierDueLeft,
    this.deliveryFeeToCafe,
    this.paymentMethod,
    required this.items,
    this.tableId,
    this.splitFromOrderId,
    this.tableName,
    this.billRequestedAt,
    this.servedAt,
    this.sentAt,
    this.note,
    this.customerName,
    this.customerPhone,
    bool? awaitingAcceptance,
    this.createdAt,
    this.scheduledFor,
    this.updatedAt,
    this.closedAt,
    this.closedByName,
    this.cancelledAt,
    this.serviceCharges = const [],
    this.serviceNote,
  }) : _awaitingAcceptance = awaitingAcceptance;

  final String id;
  final int orderNumber;

  /// Номер для людей, 1…100 — тот, что бокс печатает на чеках.
  int get publicNumber => publicOrderNumber(orderNumber);
  final String orderType;
  final String orderStatus;
  final String? tableId;

  /// Отдельный счёт того же стола: новые гости или вынесенная часть. Null у
  /// основного — в него и ложатся блюда, посланные просто «на стол».
  final String? splitFromOrderId;

  /// Name of the table this order sits on, sent alongside `tableId` by the
  /// API. Null for takeaway orders, which have no table.
  final String? tableName;

  /// When the guest asked for the bill. Closing an order is two moves —
  /// the bill prints, then they pay — and this is how far along it is.
  final DateTime? billRequestedAt;

  /// True once the bill has been printed for this order.
  bool get billRequested => billRequestedAt != null;

  /// When the food actually reached the guest — the waiter's "served" in the
  /// hall, the cashier's "handed over" at the counter. Separate from payment:
  /// takeaway is paid for while it is still being packed, so a closed order
  /// can still be waiting on the pass.
  final DateTime? servedAt;

  /// True once somebody recorded that the guest got their order.
  bool get handedOver => servedAt != null;

  /// When the kitchen was told about this order. Until then there is nothing
  /// cooking and nothing to collect — which is why a courier cannot be given
  /// the run yet.
  final DateTime? sentAt;

  /// True once the kitchen has the order.
  bool get inTheKitchen => sentAt != null;

  /// Whether a courier may be named on this order yet.
  ///
  /// The kitchen having it is what the box checks. But the box hands an
  /// accepted order to the kitchen a moment after it has already answered the
  /// accept — the answer and the ORDER_UPDATED it sends both still say OPEN,
  /// without sentAt — and a box from before 1.1.1 never says anything more.
  /// The till kept that copy, and an accepted delivery ("Принят") showed no
  /// "Назначить" until the list was read again for some other reason.
  ///
  /// So an order somebody here has accepted counts too: not PENDING, every
  /// line taken, something on it to cook. By the time anyone presses the
  /// button the box has stamped sentAt. A guest's request nobody has answered
  /// is still left alone, as before.
  bool get readyForCourier =>
      inTheKitchen ||
      (orderStatus.toUpperCase() != 'PENDING' &&
          !isSettled &&
          !awaitingAcceptance &&
          items.isNotEmpty);

  /// Something on this order has never been on a bill — the guest ordered
  /// again after the first paper, or the first paper was only part of the
  /// order.
  bool get hasUnbilledItems => items.any((i) => i.unbilledQuantity > 0);
  final String? note;
  final String? customerName;
  final String? customerPhone;
  final double total;

  /// What the items came to before anything was added or taken off.
  final double subtotal;
  final double discountTotal;

  /// What the discount was for, under the name each promotion had when it
  /// applied. Empty on an order that only ever had a discount typed in by
  /// hand — see [discountLines], which puts that on its own plain line.
  final List<AppliedPromotion> promotions;

  /// Charged on top of the order, after any discount — `taxTotal` on the wire.
  /// What has already been taken. A bill can be settled in several goes, so
  /// this is not simply 0 or [total].
  final double amountPaid;

  /// What the last printed bill asked for. Usually the whole remaining sum,
  /// but a split bill asks for part of it — the payment screen offers this
  /// rather than the whole remainder.
  final double? billAmount;

  /// What the branch decided not to collect on this bill, and why. Zero on
  /// every ordinary order.
  final double writeOffAmount;
  final String? writeOffReason;

  /// Why the order came off, in the words of whoever took it off. The only
  /// record of what happened — an order that vanished with a red pill and
  /// nothing else made every cancellation look the same.
  final String? cancelledReason;

  /// What is still owed. Never negative — the server refuses a payment that
  /// would overshoot.
  double get amountDue {
    final left = total - amountPaid;
    return left < 0 ? 0 : left;
  }

  bool get isPartlyPaid => amountPaid > 0 && amountDue > 0;

  final double serviceCharge;
  final double? serviceChargePercent;

  /// Where a delivery order is going, and what the courier is charged for.
  final String? deliveryAddress;

  /// Район курьерской службы. Есть — заказ везёт она, и цена поездки её.
  final int? deliveryRegionId;
  final String? deliveryRegion;

  /// Гость сам поставил точку на карте: район службе не нужен.
  final bool hasMapPoint;

  /// Куда везти, районом вперёд: «Нур, школа 6, Мир 3, дом 8».
  String? get fullAddress {
    final parts = [
      for (final part in [deliveryRegion, deliveryAddress])
        if (part != null && part.trim().isNotEmpty) part,
    ];
    return parts.isEmpty ? null : parts.join(', ');
  }

  final double deliveryFee;

  /// Charged once for holding the table, on top of the order and after the
  /// discount — like the delivery fee, and like it the service percent is not
  /// taken on it.
  final double bookingFee;

  /// What the courier pays the cafe at pickup for a delivery: the bill
  /// without the delivery fee, which they collect from the guest and keep.
  /// Worked out by the box, so the till never does the sum itself.
  ///
  /// Null for anything that is not a delivery — and for every order from a
  /// box older than the courier-prepay change, which does not send it. That
  /// null is what keeps this till drawing a delivery the old way for such a
  /// box. Zero for a delivery the guest already paid online by card.
  final double? courierDue;

  /// What is still to take from the courier, given what has been paid.
  final double? courierDueLeft;

  /// Кому идёт плата за доставку этого заказа: true — ресторану (курьер
  /// сдаёт всё), false — курьеру. Null — не доставка или бокс старше 1.1.39.
  final bool? deliveryFeeToCafe;

  /// How the guest is paying — `CASH` or `CARD` on the wire. Only CARD
  /// matters here: a delivery paid online by card owes nothing at pickup.
  /// Null on a box that does not send it.
  final String? paymentMethod;

  /// The guest paid online by card, so the courier owes nothing at pickup.
  bool get isCardPayment => paymentMethod?.toUpperCase() == 'CARD';

  bool get hasMoneyBreakdown =>
      discountTotal > 0 ||
      serviceCharge > 0 ||
      // Услуга теперь строка, а не число на заказе: без неё счёт, где к еде
      // прибавилось одно обслуживание, показывал итог больше еды и ничем
      // эту разницу не объяснял.
      serviceCharges.isNotEmpty ||
      deliveryFee > 0 ||
      bookingFee > 0;
  final DateTime? createdAt;

  /// Приготовить к: к какому часу заказ должен быть готов. null — как можно скорее,
  /// и у бокса старше 1.1.9, который поля не шлёт.
  final DateTime? scheduledFor;
  final DateTime? updatedAt;

  /// Когда счёт закрыли и когда заказ сняли. Ровно один из двух заполнен у
  /// settled-заказа, и оба пусты, пока он живой.
  final DateTime? closedAt;
  final DateTime? cancelledAt;

  /// Кто закрыл заказ — имя сотрудника, принявшего последнюю оплату. Null у
  /// заказов, закрытых до того, как бокс начал это записывать, и у бокса
  /// старше 1.1.8: тогда в карточке просто «закрыт 19:12», без имени.
  final String? closedByName;

  /// Когда заказ перестал быть живым, чем бы это ни кончилось.
  DateTime? get settledAt => closedAt ?? cancelledAt;

  /// Услуги филиала, поставленные на этот заказ: VIP-комната, пробковый
  /// сбор, «Персонал — минус 20%».
  final List<PosOrderServiceCharge> serviceCharges;

  /// Чем кассир объяснил снятую услугу. Пишется там же, где переставляют
  /// птички, и остаётся на заказе — иначе «а почему тут нет обслуживания?»
  /// не на что ответить.
  final String? serviceNote;
  final List<PosOrderItem> items;

  /// The order's lines, grouped by the trip to the table they came on and in
  /// the order those trips happened.
  ///
  /// A guest who orders a burger and a mojito, eats, then orders cake and tea
  /// has two rounds. The waiter carried them separately and the guest thinks
  /// of them separately, so every screen that lists the order shows them that
  /// way — and a bill is split along them more often than along anything else.
  List<({int round, List<PosOrderItem> items})> get rounds {
    final byRound = <int, List<PosOrderItem>>{};
    for (final item in items) {
      byRound.putIfAbsent(item.roundNumber, () => []).add(item);
    }
    final numbers = byRound.keys.toList()..sort();
    return [
      for (final number in numbers) (round: number, items: byRound[number]!),
    ];
  }

  /// Кто добавил подзаказ: имя первого сотрудника, записанного на его
  /// строках. Null, если автора нет — гость сам заказал с планшета, или
  /// строки старше этой записи.
  static String? roundAuthor(List<PosOrderItem> items) {
    for (final item in items) {
      final name = item.addedByName;
      if (name != null) return name;
    }
    return null;
  }

  /// True once the guest has been back for more — below that a single group
  /// is just the order, and heading it "round 1" is noise.
  bool get hasSeveralRounds => rounds.length > 1;

  /// Lines a guest added after this order was accepted. They are on the bill
  /// but not with the kitchen until someone accepts them.
  List<PosOrderItem> get itemsAwaitingAcceptance =>
      items.where((item) => item.awaitsAcceptance).toList();

  /// A PENDING order is waiting as a whole, which the accept-order action
  /// already covers — this is only about follow-up lines.
  /// Lines a waiter asked to take off and nobody has settled yet.
  List<PosOrderItem> get itemsAwaitingCancelDecision =>
      items.where((item) => item.awaitsCancelDecision).toList();

  bool get hasItemsAwaitingCancelDecision =>
      itemsAwaitingCancelDecision.isNotEmpty;

  bool get hasItemsAwaitingAcceptance =>
      orderStatus.toUpperCase() != 'PENDING' &&
      itemsAwaitingAcceptance.isNotEmpty;

  final bool? _awaitingAcceptance;

  /// Whether anyone here has taken this order at all.
  ///
  /// Answered by the server, which works it out from the same columns this app
  /// receives — one right answer instead of three apps each deciding. An order
  /// that arrived over sync is OPEN with nothing accepted: live on the server
  /// that took it, untouched on this floor. Falls back to counting the lines
  /// when talking to a server that does not send it.
  bool get awaitingAcceptance {
    // A settled order is waiting for nobody, whatever its lines say. A bill
    // that was closed, or an order that came off, can still hold a line
    // nothing ever locked — a guest adding from the app onto an order that
    // was already finished. The card paints this badge before it looks at
    // the status, so such an order read "waiting to be accepted" with no way
    // to accept anything: that button only exists while the order is PENDING.
    //
    // Guarded here rather than only on the box, so a till talking to a box
    // from before this release is right too.
    if (isSettled) return false;
    return _awaitingAcceptance ?? itemsAwaitingAcceptance.isNotEmpty;
  }

  /// Paid for, or taken off. Either way nothing more is going to happen to it.
  bool get isSettled {
    final status = orderStatus.toUpperCase();
    return status == 'CLOSED' || status == 'CANCELLED';
  }

  factory PosOrder.fromJson(Map<String, dynamic> json) {
    final itemsJson = json['items'] as List<dynamic>? ?? const [];
    return PosOrder(
      id: json['id'] as String,
      orderNumber: (json['orderNumber'] as num).toInt(),
      orderType: json['orderType'] as String,
      orderStatus: json['orderStatus'] as String,
      tableId: json['tableId'] as String?,
      splitFromOrderId: json['splitFromOrderId'] as String?,
      tableName: (json['table'] as Map<String, dynamic>?)?['name'] as String?,
      billRequestedAt: json['billRequestedAt'] != null
          ? DateTime.tryParse(json['billRequestedAt'] as String)
          : null,
      servedAt: json['servedAt'] != null
          ? DateTime.tryParse(json['servedAt'] as String)
          : null,
      sentAt: json['sentAt'] != null
          ? DateTime.tryParse(json['sentAt'] as String)
          : null,
      note: json['note'] as String?,
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      awaitingAcceptance: json['awaitingAcceptance'] as bool?,
      total: parseApiDecimal(json['total']),
      subtotal: parseApiDecimal(json['subtotal']),
      discountTotal: parseApiDecimal(json['discountTotal']),
      promotions: [
        for (final p in (json['orderPromotions'] as List<dynamic>? ?? const []))
          if (p is Map)
            AppliedPromotion(
              name: (p['nameSnapshot'] as String?)?.trim() ?? '',
              nameRu: (p['nameRuSnapshot'] as String?)?.trim(),
              nameTm: (p['nameTmSnapshot'] as String?)?.trim(),
              amount: parseApiDecimal(p['discountAmount']),
            ),
      ],
      amountPaid: parseApiDecimal(json['amountPaid']),
      billAmount: json['billAmount'] == null
          ? null
          : parseApiDecimal(json['billAmount']),
      writeOffAmount: parseApiDecimal(json['writeOffAmount']),
      writeOffReason: json['writeOffReason'] as String?,
      cancelledReason: json['cancelledReason'] as String?,
      serviceCharge: parseApiDecimal(json['taxTotal']),
      serviceChargePercent: (json['taxPercent'] as num?)?.toDouble(),
      deliveryAddress: json['deliveryAddress'] as String?,
      deliveryRegionId: (json['deliveryRegionId'] as num?)?.toInt(),
      deliveryRegion: json['deliveryRegion'] as String?,
      hasMapPoint: json['deliveryLat'] != null,
      deliveryFee: parseApiDecimal(json['deliveryFee']),
      bookingFee: parseApiDecimal(json['bookingFee']),
      courierDue: json['courierDue'] == null
          ? null
          : parseApiDecimal(json['courierDue']),
      courierDueLeft: json['courierDueLeft'] == null
          ? null
          : parseApiDecimal(json['courierDueLeft']),
      deliveryFeeToCafe: json['deliveryFeeToCafe'] as bool?,
      paymentMethod: json['paymentMethod'] as String?,
      scheduledFor: DateTime.tryParse(
        json['scheduledFor'] as String? ?? '',
      )?.toLocal(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      closedAt: json['closedAt'] != null
          ? DateTime.tryParse(json['closedAt'] as String)
          : null,
      cancelledAt: json['cancelledAt'] != null
          ? DateTime.tryParse(json['cancelledAt'] as String)
          : null,
      closedByName: _nonEmpty(json['closedByName']),
      serviceNote: json['serviceNote'] as String?,
      serviceCharges: (json['serviceCharges'] as List<dynamic>? ?? const [])
          .map(
            (e) => PosOrderServiceCharge.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
      items: itemsJson
          .map((item) => PosOrderItem.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PosOrderItem {
  const PosOrderItem({
    required this.id,
    required this.itemType,
    this.dishId,
    this.comboId,
    required this.nameSnapshot,
    this.nameRuSnapshot,
    this.nameTmSnapshot,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    this.discountAmount = 0,
    this.imageIdSnapshot,
    this.imageUrl,
    this.note,
    this.lockedAt,
    this.served = false,
    this.status = 'PENDING',
    this.billed = true,
    this.roundNumber = 1,
    this.addedByName,
    this.createdAt,
    this.cancelRequestedAt,
    this.billedQuantity = 0,
    this.cancelReason,
    this.cancelNote,
    this.variantName,
    this.variantNameRu,
    this.variantNameTm,
    this.extras = const [],
    this.comboSlots = const [],
  });

  final String id;
  final String itemType;

  /// Which catalog entry this line came from. Needed to look up what extras
  /// the dish offers when a cashier changes the line.
  final String? dishId;
  final String? comboId;
  final String nameSnapshot;

  /// The other two languages of the same snapshot, when the server that took
  /// the order recorded them.
  final String? nameRuSnapshot;
  final String? nameTmSnapshot;

  /// The dish or combo name as the console is currently set. Falls back to the
  /// live catalog, then to the English snapshot — see [resolveSnapshotName].
  String nameForLang(String lang) => resolveSnapshotName(
    lang,
    nameSnapshot,
    nameRuSnapshot,
    nameTmSnapshot,
    () => isCombo
        ? (comboId == null
              ? null
              : MenuIdRegistry.instance.comboName(comboId!, lang))
        : (dishId == null
              ? null
              : MenuIdRegistry.instance.dishName(dishId!, lang)),
  );

  /// Which portion of the dish this is — "Большая", "0.5 л". Null for a dish
  /// that comes one way only.
  ///
  /// Snapshotted on the line like the dish name, in the three languages the
  /// server that took the order had. A line that does not say which portion
  /// was ordered is a line the kitchen and the cashier have to guess at, and
  /// the price alone does not tell them: two portions of two dishes can come
  /// to the same money.
  final String? variantName;
  final String? variantNameRu;
  final String? variantNameTm;

  String? variantForLang(String lang) {
    final snapshot = variantName;
    if (snapshot == null || snapshot.trim().isEmpty) return null;
    return resolveSnapshotName(
      lang,
      snapshot,
      variantNameRu,
      variantNameTm,
      () => null,
    );
  }

  final int quantity;
  final double unitPrice;
  final double totalPrice;

  /// What the offers on this order took off THIS line, as the server shared
  /// them out. Item-scope only: an offer taken off the order as a whole
  /// belongs to no dish and stays in the order's own discount.
  final double discountAmount;

  /// What the guest actually pays for this line.
  double get discountedTotal => totalPrice - discountAmount;

  /// True when an offer reached this line, so the card has an old price to
  /// strike through and a new one to put beside it.
  bool get hasDiscount => discountAmount > 0;
  final String? imageIdSnapshot;

  /// The dish's picture as it was when this line was taken, relative to the
  /// API root. The backend builds it from [imageIdSnapshot], so a dish that
  /// has since been rephotographed or dropped from the menu still shows the
  /// guest what they ordered. Null when the dish had no photo.
  final String? imageUrl;

  /// What the guest asked for about this dish in particular — "no onions",
  /// "well done". Printed on the kitchen ticket and shown on the kitchen
  /// screen.
  final String? note;

  /// When a waiter accepted this line. Null means a guest added it to an
  /// order that was already accepted, and it is not with the kitchen yet.
  final DateTime? lockedAt;

  /// The line's single status, derived by the server so all three apps agree.
  final String status;

  /// Whether this line is still on the bill. A refusal the cashier decided to
  /// charge for is cancelled but billed.
  final bool billed;

  /// Which trip to the table this line came on. A guest who orders a burger,
  /// eats, then orders cake has two rounds, and the screens group by it.
  final int roundNumber;

  /// Кто добавил эту строку (подзаказ). Null у старых строк и у того, что
  /// гость заказал сам.
  final String? addedByName;

  /// Когда строку пробили. По самой ранней в раунде карточка показывает,
  /// во сколько этот заход был (Расул, 19 дек 2026). Null у бокса, который
  /// время строки не отдаёт.
  final DateTime? createdAt;

  /// Когда официант попросил снять строку. Новый бокс снимает её сразу и со
  /// счёта (6 дек 2026): строка CANCELLED, а это поле говорит, что убрал
  /// официант, а не кассир.
  final DateTime? cancelRequestedAt;

  /// Официант убрал блюдо, и оно уже не в счёте. Кассир может явно
  /// «взять с гостя» — за уже приготовленное.
  bool get removedByWaiter =>
      isCancelled && cancelRequestedAt != null && !billed;

  /// Убранное официантом блюдо, которое кассир всё же оставил в счёте.
  bool get chargedAfterWaiterRemoval =>
      isCancelled && cancelRequestedAt != null && billed;

  /// How many of this line have already been printed on a bill. A table
  /// splitting the bill pays for the first round, then asks for the rest —
  /// this is what the picker leaves ticked the second time.
  final int billedQuantity;

  /// What is left to put on a bill.
  int get unbilledQuantity =>
      billed ? (quantity - billedQuantity).clamp(0, quantity) : 0;

  final String? cancelReason;
  final String? cancelNote;

  /// The waiter has carried this out to the guest.
  final bool served;

  bool get isCancelled => status == 'CANCELLED';
  bool get awaitsCancelDecision => status == 'CANCEL_REQUESTED';

  /// Кухня эту строку уже видела — значит, снятие её это отмена, а не
  /// удаление: кухне уходит бумага, а кассир решает, платит ли гость.
  ///
  /// Строка, до кухни не дошедшая, снимается молча: отменять нечего.
  bool get kitchenHasIt => status != 'PENDING' && status != 'ACCEPTED';

  /// A plate in front of the guest has nothing left to change about it. They
  /// can still refuse it, which goes through the cancellation flow instead.
  bool get isEditable => !served && !isCancelled && !awaitsCancelDecision;

  final List<PosOrderItemExtra> extras;
  final List<PosOrderComboSlot> comboSlots;

  bool get isCombo => itemType.toUpperCase() == 'COMBO';

  bool get awaitsAcceptance => lockedAt == null;

  factory PosOrderItem.fromJson(Map<String, dynamic> json) {
    final extrasJson = json['extras'] as List<dynamic>? ?? const [];
    final slotsJson = json['comboSlots'] as List<dynamic>? ?? const [];
    return PosOrderItem(
      id: json['id'] as String,
      itemType: json['itemType'] as String,
      dishId: json['dishId'] as String?,
      comboId: json['comboId'] as String?,
      nameSnapshot: json['nameSnapshot'] as String,
      nameRuSnapshot: json['nameRuSnapshot'] as String?,
      nameTmSnapshot: json['nameTmSnapshot'] as String?,
      quantity: (json['quantity'] as num).toInt(),
      unitPrice: parseApiDecimal(json['unitPrice']),
      totalPrice: parseApiDecimal(json['totalPrice']),
      discountAmount: parseApiDecimal(json['discountAmount']),
      imageIdSnapshot: json['imageIdSnapshot'] as String?,
      imageUrl: json['imageUrl'] as String?,
      note: json['note'] as String?,
      variantName: json['variantName'] as String?,
      variantNameRu: json['variantNameRu'] as String?,
      variantNameTm: json['variantNameTm'] as String?,
      served: json['served'] as bool? ?? false,
      status: json['status'] as String? ?? 'PENDING',
      billed: json['billed'] as bool? ?? true,
      roundNumber: (json['roundNumber'] as num?)?.toInt() ?? 1,
      addedByName: _nonEmpty(json['addedByName']),
      createdAt: json['createdAt'] is String
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      cancelRequestedAt: json['cancelRequestedAt'] is String
          ? DateTime.tryParse(json['cancelRequestedAt'] as String)
          : null,
      billedQuantity: (json['billedQuantity'] as num?)?.toInt() ?? 0,
      cancelReason: json['cancelReason'] as String?,
      cancelNote: json['cancelNote'] as String?,
      lockedAt: json['lockedAt'] is String
          ? DateTime.tryParse(json['lockedAt'] as String)
          : null,
      extras: extrasJson
          .map((e) => PosOrderItemExtra.fromJson(e as Map<String, dynamic>))
          .toList(),
      comboSlots: slotsJson
          .map((e) => PosOrderComboSlot.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PosOrderItemExtra {
  const PosOrderItemExtra({
    required this.id,
    required this.nameSnapshot,
    this.nameRuSnapshot,
    this.nameTmSnapshot,
    required this.priceDelta,
    this.extraId,
  });

  /// Id of this line's own extra row — not the catalog's.
  final String id;

  /// The catalog extra this came from. What the API wants back when the set
  /// is changed, and what the current-language name is looked up by. Null
  /// once the extra has been deleted from the menu.
  final String? extraId;

  /// The name as it was when the order was taken. Always English: the server
  /// snapshots `nameEn`. Used as a fallback when the extra is no longer in
  /// the catalog.
  final String nameSnapshot;

  /// The other two languages of the same snapshot, when the server that took
  /// the order recorded them.
  final String? nameRuSnapshot;
  final String? nameTmSnapshot;

  /// The extra's name as the console is currently set.
  String nameForLang(String lang) => resolveSnapshotName(
    lang,
    nameSnapshot,
    nameRuSnapshot,
    nameTmSnapshot,
    () => extraId == null
        ? null
        : MenuIdRegistry.instance.extraNameOrSnapshot(
            extraId,
            nameSnapshot,
            lang,
          ),
  );

  final double priceDelta;

  factory PosOrderItemExtra.fromJson(Map<String, dynamic> json) {
    return PosOrderItemExtra(
      id: json['id'] as String,
      extraId: json['extraId'] as String?,
      nameSnapshot: json['nameSnapshot'] as String,
      nameRuSnapshot: json['nameRuSnapshot'] as String?,
      nameTmSnapshot: json['nameTmSnapshot'] as String?,
      priceDelta: parseApiDecimal(json['priceDelta']),
    );
  }
}

class PosOrderComboSlot {
  const PosOrderComboSlot({
    required this.id,
    required this.nameSnapshot,
    this.nameRuSnapshot,
    this.nameTmSnapshot,
    required this.options,
    this.comboSlotId,
  });

  final String id;

  /// The catalog slot this came from. The order's own id identifies the
  /// snapshot; changing the selection has to name the slot in the combo.
  final String? comboSlotId;

  final String nameSnapshot;

  /// The other two languages of the same snapshot, when the server that took
  /// the order recorded them.
  final String? nameRuSnapshot;
  final String? nameTmSnapshot;

  /// The slot's name as the console is currently set. The catalog fallback
  /// needs the combo it belongs to, which only the line above knows.
  String nameForLang(String lang, {String? comboId}) => resolveSnapshotName(
    lang,
    nameSnapshot,
    nameRuSnapshot,
    nameTmSnapshot,
    () => (comboId == null || comboSlotId == null)
        ? null
        : MenuIdRegistry.instance.comboSlotName(comboId, comboSlotId!, lang),
  );

  final List<PosOrderComboOption> options;

  factory PosOrderComboSlot.fromJson(Map<String, dynamic> json) {
    final optionsJson = json['options'] as List<dynamic>? ?? const [];
    return PosOrderComboSlot(
      id: json['id'] as String,
      comboSlotId: json['comboSlotId'] as String?,
      nameSnapshot: json['nameSnapshot'] as String,
      nameRuSnapshot: json['nameRuSnapshot'] as String?,
      nameTmSnapshot: json['nameTmSnapshot'] as String?,
      options: optionsJson
          .map((e) => PosOrderComboOption.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PosOrderComboOption {
  const PosOrderComboOption({
    required this.id,
    required this.nameSnapshot,
    this.nameRuSnapshot,
    this.nameTmSnapshot,
    required this.priceDelta,
    required this.pick,
    required this.extras,
    this.dishId,
  });

  final String id;

  /// Which dish was picked for this slot.
  final String? dishId;

  final String nameSnapshot;

  /// The other two languages of the same snapshot, when the server that took
  /// the order recorded them.
  final String? nameRuSnapshot;
  final String? nameTmSnapshot;

  /// The chosen dish's name as the console is currently set.
  String nameForLang(String lang) => resolveSnapshotName(
    lang,
    nameSnapshot,
    nameRuSnapshot,
    nameTmSnapshot,
    () =>
        dishId == null ? null : MenuIdRegistry.instance.dishName(dishId!, lang),
  );

  final double priceDelta;
  final int pick;
  final List<PosOrderItemExtra> extras;

  factory PosOrderComboOption.fromJson(Map<String, dynamic> json) {
    final extrasJson = json['extras'] as List<dynamic>? ?? const [];
    return PosOrderComboOption(
      id: json['id'] as String,
      dishId: json['dishId'] as String?,
      nameSnapshot: json['nameSnapshot'] as String,
      nameRuSnapshot: json['nameRuSnapshot'] as String?,
      nameTmSnapshot: json['nameTmSnapshot'] as String?,
      priceDelta: parseApiDecimal(json['priceDelta']),
      pick: (json['pick'] as num?)?.toInt() ?? 1,
      extras: extrasJson
          .map((e) => PosOrderItemExtra.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Услуга филиала, поставленная на заказ.
///
/// Название и цена — снимок на момент применения: справочник живёт своей
/// жизнью, а чек должен остаться таким, каким его выдали.
class PosOrderServiceCharge {
  const PosOrderServiceCharge({
    required this.id,
    required this.serviceChargeId,
    required this.nameSnapshot,
    this.nameRuSnapshot,
    this.nameTmSnapshot,
    required this.direction,
    required this.chargeType,
    required this.amount,
    required this.total,
    this.tableSessionId,
  });

  final String id;

  /// Строка за время стола: она пришла из сеанса игры, а не из справочника.
  /// Касса различает их, потому что процент услуги считается от еды и от
  /// времени вместе (Расул, 17 дек 2026).
  final String? tableSessionId;

  /// Какая услуга справочника за этой строкой. Нужен, чтобы касса знала,
  /// где уже стоит птичка.
  final String serviceChargeId;

  final String nameSnapshot;
  final String? nameRuSnapshot;
  final String? nameTmSnapshot;

  /// `CHARGE` прибавляет к счёту, `DISCOUNT` отнимает.
  final String direction;

  /// `FIXED` — [amount] в манатах, `PERCENT` — проценты от еды после акций
  /// плюс время стола.
  final String chargeType;

  /// Ставка, какой услугу применили.
  final double amount;

  /// Во что она обошлась счёту — всегда неотрицательная, знак несёт
  /// [direction].
  final double total;

  bool get isDiscount => direction == 'DISCOUNT';
  bool get isPercent => chargeType == 'PERCENT';

  /// Строка за игру, а не услуга филиала.
  bool get isTableTime => tableSessionId != null;

  String nameForLang(String lang) => resolveSnapshotName(
    lang,
    nameSnapshot,
    nameRuSnapshot,
    nameTmSnapshot,
    () => null,
  );

  factory PosOrderServiceCharge.fromJson(Map<String, dynamic> json) =>
      PosOrderServiceCharge(
        id: json['id'] as String,
        serviceChargeId: (json['serviceChargeId'] as String?) ?? '',
        nameSnapshot: (json['nameSnapshot'] as String?) ?? '',
        nameRuSnapshot: json['nameRuSnapshot'] as String?,
        nameTmSnapshot: json['nameTmSnapshot'] as String?,
        direction: (json['direction'] as String?) ?? 'CHARGE',
        chargeType: (json['chargeType'] as String?) ?? 'FIXED',
        amount: parseApiDecimal(json['amount']),
        total: parseApiDecimal(json['total']),
        tableSessionId: _nonEmpty(json['tableSessionId']),
      );
}

/// Имя из ответа сервера, или null, если его нет или оно пустое.
String? _nonEmpty(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

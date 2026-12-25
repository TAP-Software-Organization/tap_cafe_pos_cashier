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
import '../utils/glass_layout.dart';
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

/// По каким заказам на экране сейчас идёт ход с деньгами.
///
/// Держится по id заказа и выше строк списка: список пересортировывается от
/// каждого события, строка переезжает, а «занято» должно остаться на своём
/// заказе, а не на месте, где он стоял. Пока заказ занят, второй ход по
/// нему не начинается — ни из строки, ни из панели в раскрытой карточке.
class OrderMoves extends ChangeNotifier {
  final Set<String> _busy = <String>{};
  final Map<String, String> _refusals = <String, String>{};
  bool _disposed = false;

  /// Ход из строки списка не прошёл: экран раскрывает карточку этого
  /// заказа — отказ написан там, под кнопкой, и сам не исчезает.
  void Function(String orderId)? onRefused;

  bool isBusy(String orderId) => _busy.contains(orderId);

  /// Чем кончился последний ход по заказу, если он не прошёл.
  String? refusalOf(String orderId) => _refusals[orderId];

  /// Занять заказ. false — по нему уже идёт ход, второй начинать нельзя.
  /// Новый ход снимает слова о прошлом отказе.
  bool begin(String orderId) {
    if (!_busy.add(orderId)) return false;
    _refusals.remove(orderId);
    _changed();
    return true;
  }

  /// Бокс отказал. Говорится сразу, до перечитывания списка: «занято» при
  /// этом ещё держится — до [end].
  void refuse(String orderId, String message) {
    _refusals[orderId] = message;
    _changed();
    if (!_disposed) onRefused?.call(orderId);
  }

  void end(String orderId) {
    if (_busy.remove(orderId)) _changed();
  }

  void _changed() {
    // Ответ бокса может прийти, когда экран уже закрыли.
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Отдаёт [OrderMoves] строкам и панелям под собой.
class OrderMovesScope extends InheritedNotifier<OrderMoves> {
  const OrderMovesScope({
    super.key,
    required OrderMoves moves,
    required super.child,
  }) : super(notifier: moves);

  /// Подписывает [context]: кнопки перестраиваются, когда заказ занят или
  /// освободился. Null — выше никто ходы не ведёт (карточка вне списка).
  static OrderMoves? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OrderMovesScope>()?.notifier;

  /// То же без подписки — из обработчика нажатия.
  static OrderMoves? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<OrderMovesScope>()?.notifier;
}

/// Как запускается ход с деньгами: [action] идёт под «занято», а отказ
/// показывается там, где нажали. true — ход прошёл.
typedef DeliveryRunner = Future<bool> Function(Future<void> Function() action);

/// Ходы доставки, одни на панель в раскрытой карточке и на кнопки в строке
/// списка: кто может нажать, что спросить перед этим и что уходит в бокс.
/// Панель и строка различаются только тем, где стоит кнопка и где написан
/// отказ, — поэтому способ запуска ([DeliveryRunner]) у каждой свой.
abstract final class DeliveryMoves {
  /// Назначить можно тому, кто раздаёт доставки, и только пока курьера нет.
  static bool offersAssign(CourierDelivery delivery, bool canAssign) =>
      canAssign && !delivery.hasCourier;

  /// Сменить или снять курьера можно, пока он не уехал: дальше доставка
  /// его, а что случится — придёт синхронизацией.
  static bool offersReassign(CourierDelivery delivery, bool canAssign) {
    final status = delivery.status;
    return canAssign &&
        delivery.hasCourier &&
        status != null &&
        status.isBeforeTheRoad;
  }

  /// «Курьер оплатил» есть, пока курьеру есть что отдать.
  static bool offersCourierPaid(PosOrder order) =>
      DeliveryMoney.of(order).toPay > 0;

  /// «Оплата картой получена» есть, пока по заказу что-то должны.
  static bool offersCardReceived(PosOrder order) => order.amountDue > 0;

  /// Выполнить ход. Null — прошёл; иначе слова отказа.
  ///
  /// Отказ отдаётся в [onRefused] сразу, до перечитывания: кассир должен
  /// прочесть «деньги не записаны» раньше, чем дождётся списка. Сам вызов
  /// возвращается только после перечитывания — всё это время кнопка
  /// «занята». Если бокс деньги всё-таки взял, стадия сдвинется сама и
  /// кнопка уйдёт — это защита от второй оплаты.
  static Future<String?> attempt(
    BuildContext context,
    Future<void> Function() action, {
    void Function(String message)? onRefused,
  }) async {
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    try {
      await action();
      return null;
    } catch (error) {
      final message = error is ApiRefusal
          ? error.message
          : error is BoxTooOld
          ? l10n.markDeliveredNeedsBoxUpdate
          : l10n.moneyNotSaved;
      onRefused?.call(message);
      try {
        await orders.softRefresh();
      } catch (_) {
        // Отказ уже назван; перечитать не вышло — скажет следующий опрос.
      }
      return message;
    }
  }

  /// О каком заказе спрашивает окно: номер, гость и адрес, курьер — и уже
  /// потом [body], то, что окно говорило всегда.
  ///
  /// Список пересортировывается сам, и строка может уехать из-под пальца:
  /// без этих слов кассир подтверждал бы деньги, не видя, чьи они.
  static String confirmBody(
    AppLocalizations l10n,
    PosOrder order,
    String? courier,
    String body,
  ) {
    String? said(String? text) {
      final trimmed = text?.trim() ?? '';
      return trimmed.isEmpty ? null : trimmed;
    }

    final courierName = said(courier);
    return [
      [
        l10n.ordersGlassOrderNo('${order.publicNumber}'),
        ?said(order.customerName),
        ?said(order.fullAddress),
      ].join(' · '),
      if (courierName != null) l10n.ordersGlassCourierIs(courierName),
      body,
    ].join('\n');
  }

  /// Выбрать курьера из шторки и назначить его на заказ.
  ///
  /// С [order] окно показывает сам заказ: кто везёт сейчас, суммы поездки и
  /// чек; «Снять с заказа» в нём есть при том же условии, что и кнопка
  /// панели ([offersReassign]), и шлёт то же событие. [backLabel] — куда
  /// вернёт кнопка в полосе окна.
  static Future<void> pickCourier(
    BuildContext context,
    String orderId, {
    PosOrder? order,
    String? backLabel,
  }) async {
    final bloc = context.read<CouriersBloc>();
    final delivery = bloc.state.deliveryFor(orderId);
    final canAssign =
        context.read<AuthProvider>().user?.canAssignDeliveries ?? false;
    final courierId = await showAssignCourierDrawer(
      context: context,
      couriers: bloc.state.assignable,
      order: order,
      delivery: order == null ? null : delivery,
      onUnassign:
          order != null && delivery != null && offersReassign(delivery, canAssign)
          ? () => bloc.add(CouriersUnassign(orderId))
          : null,
      backLabel: backLabel,
    );
    if (courierId == null) return;
    bloc.add(CouriersAssign(orderId: orderId, courierId: courierId));
  }

  /// Курьер отдал кафе деньги за заказ — обычная оплата наличными в открытую
  /// смену. Сдачи нет и набирать нечего: курьер отдаёт ровно эту сумму.
  static Future<void> courierPaid(
    BuildContext context,
    PosOrder order,
    CouriersState couriers,
    DeliveryRunner run,
  ) async {
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    final money = DeliveryMoney.of(order);
    final amount = money.toPay;
    final courier = couriers.deliveryFor(order.id)?.courier?.name ?? '';

    final ok = await showConfirmDialog(
      context: context,
      title: l10n.courierPaidConfirmTitle(Money.format(amount)),
      message: confirmBody(
        l10n,
        order,
        courier,
        l10n.courierPaidConfirmBody(courier, Money.format(money.fromGuest)),
      ),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.paymentTake(Money.format(amount)),
    );
    if (ok != true || !context.mounted) return;
    await run(
      () =>
          orders.payOrder(order.id, amount, type: 'CASH', givenAmount: amount),
    );
  }

  /// Заказ с оплатой картой доставлен и оплачен у двери: записать оплату
  /// картой на то, что осталось. Когда вся сумма внесена, бокс закрывает
  /// заказ сам.
  static Future<void> cardReceived(
    BuildContext context,
    PosOrder order,
    DeliveryRunner run,
  ) async {
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    final amount = order.amountDue;
    final courier = context
        .read<CouriersBloc>()
        .state
        .deliveryFor(order.id)
        ?.courier
        ?.name;

    final ok = await showConfirmDialog(
      context: context,
      title: l10n.cardPaymentConfirmTitle(Money.format(amount)),
      message: confirmBody(l10n, order, courier, l10n.cardPaymentConfirmBody),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.paymentTake(Money.format(amount)),
    );
    if (ok != true || !context.mounted) return;
    await run(() => orders.payOrder(order.id, amount, type: 'CARD'));
  }

  /// «Доставлен»: курьер отдал еду и не нажал это у себя. Бокс отмечает
  /// доставку и закрывает заказ, за который курьер заплатил.
  static Future<void> markDelivered(
    BuildContext context,
    PosOrder order,
    DeliveryRunner run,
  ) async {
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    final couriers = context.read<CouriersBloc>();

    final ok = await showConfirmDialog(
      context: context,
      title: l10n.markDeliveredConfirmTitle,
      message: confirmBody(
        l10n,
        order,
        couriers.state.deliveryFor(order.id)?.courier?.name,
        l10n.markDeliveredConfirmBody,
      ),
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.markDeliveredAction,
    );
    if (ok != true || !context.mounted) return;
    final done = await run(() => orders.markDelivered(order.id));
    if (done) couriers.add(CouriersLoadForOrder(order.id, force: true));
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
    this.backLabel,
  });

  final PosOrder order;
  final DeliveryStage stage;
  final CouriersState couriers;

  /// Куда вернёт окно курьера, открытое из панели; null — «Заказы».
  final String? backLabel;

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

  /// Нажимать нельзя: идёт ход этой панели — или ход по этому же заказу,
  /// начатый из строки списка до того, как карточку раскрыли.
  bool _locked = false;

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
    final moves = OrderMovesScope.maybeOf(context);
    _locked = _busy != null || (moves?.isBusy(_order.id) ?? false);
    // Свой отказ — или отказ хода, начатого из строки списка: карточку
    // раскрыли как раз затем, чтобы его прочли здесь.
    final error = _error ?? moves?.refusalOf(_order.id);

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
        GlassPill(
          key: const ValueKey('delivery-retry'),
          label: l10n.retry,
          icon: Icons.refresh,
          tone: GlassPillTone.flat,
          height: AppLayout.touchMin,
          expand: true,
          blur: false,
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
      if (error != null) ...[
        const SizedBox(height: AppSpace.s2),
        _errorLine(error),
      ],
    ]);
  }

  // ---------------------------------------------------------------- pieces

  Widget _box(DsTone? tone, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.s2),
    // Плотное стекло, как строки гостя в чеке макета. Тон стадии — в
    // значке и слове строки, а не в заливке всей панели.
    child: GlassSurface(
      key: const ValueKey('delivery-panel'),
      level: GlassLevel.strong,
      radius: AppRadius.inner,
      padding: const EdgeInsets.all(AppSpace.g5),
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
        const GlassGlyph(GlassIcons.truck, size: 18, color: AppColors.ink2),
        const SizedBox(width: AppSpace.g4),
        Expanded(
          child: Text(
            delivery.courier?.name ?? l10n.waitingForCourier,
            style: AppStyle.label.copyWith(
              color: delivery.hasCourier ? AppColors.ink : AppColors.ink2,
              fontWeight: delivery.hasCourier
                  ? FontWeight.w800
                  : FontWeight.w600,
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
            constraints: const BoxConstraints(maxWidth: 130),
            child: GlassChip(
              label: deliveryStatusLabel(context, status),
              kind: glassChipOfTone(deliveryStatusTone(status)),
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
          Icons.error_outline,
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

  /// Цвет слова стадии: хорошо — зелёный, ждёт человека — янтарный,
  /// сорвалось — красный.
  static Color _inkOf(DsTone tone) => switch (tone) {
    DsTone.success => AppColors.ok,
    DsTone.warning => AppColors.waitInk,
    DsTone.error => AppColors.tintInk,
    _ => AppColors.ink,
  };

  /// Кнопка панели: таблетка во всю ширину. [next] — подсказка следующего
  /// шага, чёрная; красной в карточке остаётся одна «Принять».
  Widget _button({
    required Key key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    bool next = false,
    bool danger = false,
    bool busy = false,
  }) => GlassPill(
    key: key,
    label: label,
    icon: busy ? Icons.hourglass_empty : icon,
    tone: danger
        ? GlassPillTone.danger
        : next
        ? GlassPillTone.selected
        : GlassPillTone.glass,
    expand: true,
    blur: false,
    horizontalPadding: GlassLayout.of(context).narrow ? 8 : 12,
    onPressed: busy ? null : onPressed,
  );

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
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: GlassGlyph.of(icon, size: 16, color: _inkOf(tone)),
        ),
        const SizedBox(width: AppSpace.g4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: AppStyle.label.copyWith(color: _inkOf(tone))),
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
    if (DeliveryMoves.offersAssign(delivery, canAssign)) {
      return [
        const SizedBox(height: AppSpace.s2),
        _button(
          key: const ValueKey('delivery-assign'),
          label: l10n.assignCourier,
          next: true,
          busy: widget.couriers.isSaving,
          onPressed: _pickCourier,
        ),
      ];
    }
    // Once the courier has set off the run is theirs; whatever happens next
    // arrives by sync.
    if (!DeliveryMoves.offersReassign(delivery, canAssign)) return const [];
    return [
      const SizedBox(height: AppSpace.s2),
      _button(
        key: const ValueKey('delivery-reassign'),
        label: l10n.reassignCourier,
        onPressed: _pickCourier,
      ),
      const SizedBox(height: AppSpace.s2),
      _button(
        key: const ValueKey('delivery-unassign'),
        label: l10n.unassignCourier,
        danger: true,
        onPressed: () =>
            context.read<CouriersBloc>().add(CouriersUnassign(_order.id)),
      ),
    ];
  }

  List<Widget> _courierPaidButton(
    AppLocalizations l10n,
    DeliveryMoney money, {
    required bool primary,
    required bool allowed,
  }) {
    if (!DeliveryMoves.offersCourierPaid(_order)) return const [];
    return [
      const SizedBox(height: AppSpace.s3),
      _gated(
        allowed: allowed,
        hint: l10n.needsPaymentRight,
        button: _button(
          key: const ValueKey('courier-paid'),
          // No icon: in the 280px column the label needs every pixel —
          // "Курьер оплатил 1250.00 TMT" only fits without one.
          label: l10n.courierPaidAction(Money.format(money.toPay)),
          next: primary,
          busy: _busy == _Busy.pay,
          onPressed: allowed && !_locked ? _courierPaid : null,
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
        button: _button(
          key: const ValueKey('delivery-delivered'),
          label: l10n.markDeliveredAction,
          icon: Icons.check,
          busy: _busy == _Busy.delivered,
          onPressed: allowed && !_locked ? _markDelivered : null,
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
    if (!DeliveryMoves.offersCardReceived(_order)) return const [];
    return [
      const SizedBox(height: AppSpace.s3),
      _gated(
        allowed: allowed,
        hint: l10n.needsPaymentRight,
        button: _button(
          key: const ValueKey('card-received'),
          // The sum goes underneath: "Оплата картой получена — 1250.00 TMT"
          // is cut short in the 280px column, and the figure is what matters.
          label: l10n.cardPaymentReceivedAction,
          next: true,
          busy: _busy == _Busy.card,
          onPressed: allowed && !_locked ? _cardReceived : null,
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
        // Опасное — красной подписью на белой таблетке, без заливки.
        button: _button(
          key: const ValueKey('food-returned'),
          label: l10n.foodReturned,
          danger: true,
          busy: _busy == _Busy.foodBack,
          onPressed: canReturn && !_locked ? _foodReturned : null,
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
        button: _button(
          key: const ValueKey('failed-reassign'),
          label: l10n.reassignCourier,
          busy: _busy == _Busy.reassign,
          onPressed: canHandOn && !_locked ? _reassignAfterFailure : null,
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
              const GlassGlyph(
                GlassIcons.lock,
                size: 13,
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

  Widget _caption(String text, {Color color = AppColors.ink3}) => Text(
    text,
    textAlign: TextAlign.center,
    style: AppStyle.caption.copyWith(color: color),
  );

  Widget _errorLine(String text) => Row(
    key: const ValueKey('delivery-error'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Padding(
        padding: EdgeInsets.only(top: 1),
        child: GlassGlyph(GlassIcons.alert, size: 14, color: AppColors.tintInk),
      ),
      const SizedBox(width: 4),
      Expanded(
        child: Text(
          text,
          style: AppStyle.caption.copyWith(color: AppColors.tintInk),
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
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: GlassGlyph(
              GlassIcons.check,
              size: 16,
              color: AppColors.ink3,
            ),
          ),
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
  /// under it — at once, before the re-read. On failure the list is re-read: if the box did take the money
  /// after all, the stage moves on by itself and the button goes away —
  /// which is the guard against paying twice.
  Future<bool> _run(_Busy what, Future<void> Function() action) async {
    if (!mounted) return false;
    final moves = OrderMovesScope.read(context);
    final id = _order.id;
    if (moves != null && !moves.begin(id)) return false;
    setState(() {
      _busy = what;
      _error = null;
    });
    final error = await DeliveryMoves.attempt(
      context,
      action,
      // Сразу, до перечитывания списка: это деньги.
      onRefused: (message) {
        if (mounted) setState(() => _error = message);
      },
    );
    // «Занято» — до конца перечитывания.
    moves?.end(id);
    if (mounted) setState(() => _busy = null);
    return error == null;
  }

  Future<void> _courierPaid() => DeliveryMoves.courierPaid(
    context,
    _order,
    widget.couriers,
    (action) => _run(_Busy.pay, action),
  );

  Future<void> _cardReceived() => DeliveryMoves.cardReceived(
    context,
    _order,
    (action) => _run(_Busy.card, action),
  );

  Future<void> _markDelivered() => DeliveryMoves.markDelivered(
    context,
    _order,
    (action) => _run(_Busy.delivered, action),
  );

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

    // Снять курьера здесь нечем: сорванную доставку передают только через
    // возврат денег первому.
    final courierId = await showAssignCourierDrawer(
      context: context,
      couriers: bloc.state.assignable,
      order: _order,
      delivery: bloc.state.deliveryFor(_order.id),
      backLabel: widget.backLabel ?? l10n.orders,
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

  Future<void> _pickCourier() => DeliveryMoves.pickCourier(
    context,
    _order.id,
    order: _order,
    backLabel: widget.backLabel ?? l10nOfRead(context).orders,
  );
}

/// Тон старого значка состояния — видом чипа «Стекла».
GlassChipKind glassChipOfTone(DsTone tone) => switch (tone) {
  DsTone.success => GlassChipKind.ok,
  DsTone.warning => GlassChipKind.wait,
  DsTone.error => GlassChipKind.tint,
  DsTone.info => GlassChipKind.time,
  _ => GlassChipKind.soft,
};

/// Цвет плашки состояния курьера в окне выбора курьера.
GlassChipKind deliveryStatusChipKind(DeliveryRunStatus status) =>
    glassChipOfTone(deliveryStatusTone(status));

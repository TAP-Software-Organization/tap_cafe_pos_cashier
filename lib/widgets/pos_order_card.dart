import 'dart:async';

import 'package:tap_console/l10n/app_l10n.dart';
import 'package:tap_console/screens/quick_order_screen.dart'
    show scheduledLabel;
import 'package:tap_console/models/models.dart';
import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/providers/providers.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/style.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../utils/money.dart';
import '../utils/glass_layout.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'delivery_stage.dart';
import 'order_courier_block.dart';
import 'order_delivery_panel.dart';
import 'order_line_editor.dart';
import 'order_actions.dart';
import '../providers/language_provider.dart';
import '../l10n/app_localizations.dart';
import '../utils/bill_discounts.dart';
import '../utils/cancel_reasons.dart';
import '../blocs/couriers/couriers_state.dart';
import '../utils/phone_input_formatter.dart';

/// A delivery drawn the courier-prepay way: its stage, and the runs the
/// couriers bloc holds. Null for every other order — and for a delivery from
/// a box that does not send `courierDue`, which is drawn as it always was.
typedef _DeliveryView = ({DeliveryStage stage, CouriersState couriers});

class _AddonRow {
  const _AddonRow(this.label, this.price);

  final String label;
  final double price;
}

/// Блок кнопок строки доставки на узком экране.
const double _kNarrowDeliveryBlock = 218;

class PosOrderCard extends StatelessWidget {
  const PosOrderCard({
    super.key,
    required this.order,
    this.expanded = true,
    this.onToggleExpanded,
    this.game,
    this.rowActions = true,
    this.backLabel,
  });

  /// Куда вернут окна, открытые с карточки («Счёт», «Разделить», «Курьер»,
  /// оплаты): название списка, в котором она стоит, — «Заказы» или стол.
  /// Null — «Заказы».
  final String? backLabel;

  /// Кнопки действий в самой строке списка — как на макетах доставки и «с
  /// собой». Во «Всех заказах» их нет: там строка ведёт внутрь стрелкой.
  final bool rowActions;

  final PosOrder order;

  /// Игра этого счёта: время, которое кассир называет гостю. Видно у
  /// раскрытой карточки, рядом с блюдами. Пусто у всего, что часами не
  /// торгуется, — у доставки, у «с собой», у обычного зала.
  final Widget? game;

  /// Whether the dishes, the money and the buttons are showing. The header
  /// always is: collapsed, a card still says which order it is, whose table,
  /// when, and what state it is in — which is all a cashier scanning the
  /// list needs before they decide to open one.
  final bool expanded;

  /// Null leaves the card uncollapsible, which is what every surface other
  /// than the orders list wants.
  final VoidCallback? onToggleExpanded;

  String _formatOrderDateTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    final time = DateFormat('HH:mm').format(dateTime);
    final date = DateFormat('dd / MM / yyyy').format(dateTime);
    return '$time  $date';
  }

  String _orderTypeLabel(BuildContext context) {
    final l10n = l10nOf(context);
    switch (order.orderType.toUpperCase()) {
      case 'DINE_IN':
        return l10n.orderTypeDineIn;
      case 'TAKEAWAY':
      case 'TAKE_AWAY':
        return l10n.orderTypeTakeaway;
      case 'DELIVERY':
        return l10n.orderTypeDelivery;
      case 'STAFF':
        return l10n.orderTypeStaff;
      default:
        return order.orderType;
    }
  }

  /// Tone for the status badge. CLOSED stays neutral: a closed order is a
  /// finished one, not a good or bad one.
  /// What the badge says. Not the raw status: "OPEN" is a database word, and
  /// on an order that arrived over sync it read as "dealt with" while every
  /// line underneath said "waiting".
  String _statusLabel(BuildContext context) {
    final l10n = l10nOf(context);
    final status = order.orderStatus.toUpperCase();
    if (status == 'PENDING') return l10n.orderStatusPending;
    // An order can be live and still be waiting for this floor to take it.
    if (order.awaitingAcceptance) return l10n.orderStatusAwaitingAcceptance;
    return switch (status) {
      // One word for both: the agreed vocabulary has no separate "open" and
      // "sent to the kitchen" — a guest and a cashier both just call it
      // accepted, and the codes stay as they are underneath.
      'OPEN' || 'SENT_TO_KITCHEN' => l10n.orderStatusAccepted,
      'COOKING' => l10n.orderStatusCooking,
      'READY' => l10n.orderStatusReady,
      'SERVED' => l10n.orderStatusServed,
      'OUT_FOR_DELIVERY' => l10n.orderStatusOutForDelivery,
      'DELIVERED' => l10n.orderStatusDelivered,
      'CLOSED' => l10n.orderStatusClosed,
      'CANCELLED' => l10n.orderStatusCancelled,
      _ => order.orderStatus,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (isCourierPrepayDelivery(order)) {
      return DeliveryStageBuilder(
        order: order,
        builder: (context, stage, couriers) =>
            _buildCard(context, (stage: stage, couriers: couriers)),
      );
    }
    return _buildCard(context, null);
  }

  Widget _buildCard(BuildContext context, _DeliveryView? delivery) {
    // Свёрнутая карточка — строка общего листа: своей заливки и рамки у неё
    // нет, строки делит волосок списка. Раскрытая — белая карточка поверх
    // листа: в ней блюда, деньги и кнопки, и ей нужен свой край.
    return Container(
      decoration: expanded
          ? BoxDecoration(
              color: AppColors.solid,
              borderRadius: BorderRadius.circular(AppRadius.tile),
              border: Border.all(color: AppColors.hair),
              boxShadow: AppShadow.inset,
            )
          : BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.tile)),
      clipBehavior: expanded ? Clip.antiAlias : Clip.none,
      child: Column(
        children: [
          _buildHeader(context, delivery),
          if (expanded) ...[
            const GlassHair(),
            // Вместе с блюдами: свёрнутая карточка отвечает, чей это счёт и
            // на сколько он, а разбор времени нужен, когда её раскрыли.
            ?game,
            ?_buildCancelReason(context),
            _buildContent(context, delivery),
          ],
        ],
      ),
    );
  }

  /// Ждёт человека: заказ никто не принял — или принял, но этот зал ещё нет.
  bool get _waiting =>
      order.orderStatus.toUpperCase() == 'PENDING' || order.awaitingAcceptance;

  /// Цвета блока состояния слева: заливка и текст на ней.
  ///
  /// Красный — только то, что ждёт человека прямо сейчас; готовится —
  /// бирюзовый, готов и подан — зелёный, в пути — фиолетовый, закрытый —
  /// серый, отменённый — бледно-красный с красным текстом.
  (Color, Color) get _stateColors {
    if (_waiting) return (AppColors.stateBusy, AppColors.stateBusyInk);
    return switch (order.orderStatus.toUpperCase()) {
      'OPEN' ||
      'SENT_TO_KITCHEN' ||
      'COOKING' => (AppColors.stateGame, AppColors.stateGameInk),
      'READY' || 'SERVED' => (AppColors.stateFree, AppColors.stateFreeInk),
      'OUT_FOR_DELIVERY' ||
      'DELIVERED' => (AppColors.stateBooked, AppColors.stateBookedInk),
      'CANCELLED' => (AppColors.tint, AppColors.tintInk),
      _ => (AppColors.soft2, AppColors.ink2),
    };
  }

  /// Блок состояния: номер заказа крупно и слово о том, что с ним сейчас.
  ///
  /// Per-shift sequence, not the id — this is the number the kitchen and the
  /// receipt call the order by, so it stays even though the table now says
  /// which order this is.
  Widget _buildStateBlock(BuildContext context) {
    final (fill, ink) = _stateColors;
    return Container(
      width: GlassLayout.of(context).narrow ? 100 : 116,
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.g2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '№ ${order.publicNumber}',
              style: AppStyle.sum.copyWith(
                color: ink,
                fontWeight: FontWeight.w900,
                height: 1.1,
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _statusLabel(context),
              style: AppStyle.tag.copyWith(color: ink),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  /// Что под суммой: стадия доставки, а если сказать о ней нечего — кто
  /// везёт или как платит гость; у остальных — сколько осталось.
  String _sumNote(BuildContext context, _DeliveryView? delivery) {
    final l10n = l10nOf(context);
    final courier = delivery?.couriers.deliveryFor(order.id)?.courier?.name;
    final named = courier != null && courier.trim().isNotEmpty;
    // «Готов · ждёт оплаты курьера» уже сказано блоком слева и чёрной
    // кнопкой; под суммой, как на макете, — кто везёт.
    if (named && delivery?.stage == DeliveryStage.courierToPay) {
      return l10n.ordersGlassCourierIs(courier.trim());
    }
    final stage = _stageLabel(context, delivery);
    if (stage != null) return stage;
    final status = order.orderStatus.toUpperCase();
    if (status == 'CANCELLED') return '—';
    if (status == 'CLOSED') return l10n.paymentPaid;
    if (order.isPartlyPaid) {
      return '${l10n.paymentDue} ${Money.format(order.amountDue)}';
    }
    if (order.orderType.toUpperCase() == 'DELIVERY') {
      if (named) return l10n.ordersGlassCourierIs(courier.trim());
      return order.isCardPayment
          ? l10n.ordersGlassGuestPaysCard
          : l10n.ordersGlassGuestPaysCourier;
    }
    return l10n.paymentDue;
  }

  /// Действия над этим заказом и условия их доступности — общие с экраном
  /// заказа и строками списков ([OrderActions]).
  OrderActions _actions(BuildContext context, _DeliveryView? delivery) =>
      OrderActions.watch(
        context,
        order,
        stage: delivery?.stage,
        couriers: delivery?.couriers,
        backLabel: _backLabel(context),
      );

  String _backLabel(BuildContext context) =>
      backLabel ?? l10nOf(context).orders;

  /// Главная кнопка строки доставки — тот же ход, что стоит в панели
  /// доставки раскрытой карточки: условия, права и вызов бокса — в
  /// [OrderActions]. Где у стадии выбор из двух (доставка сорвалась) или
  /// бокс ещё не ответил про курьера, строка открывает карточку.
  Widget _deliveryRowMain(
    BuildContext context,
    OrderActions actions,
    double width,
  ) {
    final l10n = l10nOf(context);
    final stage = actions.stage;

    final busy = _rowBusy(context);

    Widget courierPaid(String label, _RowTone tone) => _RowMove(
      key: const ValueKey('order-row-courier-paid'),
      orderId: order.id,
      label: label,
      tone: tone,
      width: width,
      allowed: actions.canCourierPaid,
      hint: l10n.needsPaymentRight,
      go: (context, run) => actions.courierPaid(run),
    );

    switch (actions.deliveryNextMove) {
      case DeliveryNextMove.assign:
        return _RowButton(
          key: const ValueKey('order-row-assign'),
          label: l10n.ordersGlassAssignCourier,
          tone: _RowTone.selected,
          width: width,
          onPressed: busy || (actions.couriers?.isSaving ?? false)
              ? null
              : actions.assignCourier,
        );
      case DeliveryNextMove.courierPaid:
        // На любой стадии эта кнопка делает одно: ПРИНИМАЕТ у курьера
        // наличные за заказ в открытую смену. Еду она курьеру не отдаёт и
        // ничего про выдачу не записывает — поэтому подпись говорит про
        // деньги, а не «Отдать курьеру», как на макете. Курьер ещё здесь —
        // «Курьер оплатил X», теми же словами, что кнопка панели; уже уехал
        // без оплаты — «Курьер сдал деньги». Чёрная — когда это следующий
        // шаг: еда готова, курьер назван.
        return stage == DeliveryStage.takenUnpaid
            ? courierPaid(l10n.ordersGlassCourierMoney, _RowTone.glass)
            : courierPaid(
                // На узком экране сумма в кнопку не входит — подпись ужалась
                // бы до нечитаемой; сумму называет окно с вопросом.
                GlassLayout.of(context).narrow
                    ? l10n.ordersGlassCourierPaid
                    : l10n.courierPaidAction(
                        Money.format(DeliveryMoney.of(order).toPay),
                      ),
                stage == DeliveryStage.courierToPay
                    ? _RowTone.selected
                    : _RowTone.glass,
              );
      case DeliveryNextMove.cardReceived:
        return _RowMove(
          key: const ValueKey('order-row-card-received'),
          orderId: order.id,
          label: l10n.cardPaymentReceivedAction,
          tone: _RowTone.selected,
          width: width,
          allowed: actions.canCardReceived,
          hint: l10n.needsPaymentRight,
          go: (context, run) => actions.cardReceived(run),
        );
      case DeliveryNextMove.delivered:
        return _RowMove(
          key: const ValueKey('order-row-delivered'),
          orderId: order.id,
          label: l10n.markDeliveredAction,
          tone: _RowTone.glass,
          width: width,
          allowed: actions.canMarkDelivered,
          hint: l10n.needsPaymentRight,
          go: (context, run) => actions.markDelivered(run),
        );
      case DeliveryNextMove.open:
        return _RowButton(
          key: const ValueKey('order-row-main'),
          label: l10n.ordersGlassOpen,
          width: width,
          onPressed: onToggleExpanded,
        );
    }
  }

  /// По этому заказу уже идёт ход с деньгами: пока бокс не ответил, ни одна
  /// кнопка строки не нажимается — куда бы строка за это время ни переехала.
  bool _rowBusy(BuildContext context) =>
      OrderMovesScope.maybeOf(context)?.isBusy(order.id) ?? false;

  /// Кнопки строки: главное действие и второе рядом. Доступность и сами
  /// действия — те же, что у кнопок раскрытой карточки ([OrderActions]).
  List<Widget> _rowButtons(BuildContext context, _DeliveryView? delivery) {
    final l10n = l10nOf(context);
    final g = GlassLayout.of(context);
    final actions = _actions(context, delivery);
    final status = order.orderStatus.toUpperCase();
    final busy = _rowBusy(context);
    // На узком экране вторая кнопка шире первой подписи не бывает («Выдать»
    // короче, чем «Оплатить» со значком), поэтому место делится почти
    // поровну — иначе «Оплатить» ужималась и читалась мельче «Счёта».
    final mainWidth = g.narrow ? 122.0 : 178.0;
    final secondWidth = g.narrow ? 110.0 : 128.0;
    // Все кнопки строки доставки занимают один и тот же блок. На узком он
    // уже: освободившееся место отдано подписи под суммой, где стоит стадия
    // («Забрал без оплаты») — её нельзя обрезать.
    final deliveryBlock = g.narrow
        ? _kNarrowDeliveryBlock
        : mainWidth + AppSpace.g5 + secondWidth;

    if (_waiting) {
      // Новый заказ открывают, а не принимают вслепую: внутри виден состав
      // и стоит «Принять». Красная — только тому, кто может принять.
      return [
        _RowButton(
          key: const ValueKey('order-row-open'),
          label: actions.mayCreate
              ? l10n.ordersGlassOpenAndAccept
              : l10n.ordersGlassOpen,
          icon: Icons.chevron_right,
          tone: actions.mayCreate ? _RowTone.primary : _RowTone.glass,
          width: delivery != null
              ? deliveryBlock
              : mainWidth + secondWidth + AppSpace.g5,
          onPressed: onToggleExpanded,
        ),
      ];
    }

    Widget pay() => _RowButton(
      key: const ValueKey('order-row-pay'),
      label: l10n.payOrder,
      icon: Icons.credit_card,
      width: secondWidth,
      onPressed: busy ? null : actions.pay,
    );

    Widget? main;
    Widget? second;

    if (delivery != null) {
      if (actions.hasLiveActions) {
        // «Другая оплата»: гость расплатился у стойки, а не курьеру. Случай
        // редкий, а рядом стоит ход с деньгами курьера — поэтому она не
        // вторая «Оплатить» во весь рост, а значок с подсказкой: на виду,
        // но слабее главного хода. Главная кнопка забирает её место.
        if (actions.canPay) {
          second = GlassIconButton(
            key: const ValueKey('order-row-pay'),
            icon: Icons.credit_card,
            tooltip: l10n.otherPayment,
            color: AppColors.ink2,
            blur: false,
            onPressed: busy ? null : actions.pay,
          );
        }
        main = _deliveryRowMain(
          context,
          actions,
          second == null
              ? deliveryBlock
              : deliveryBlock - AppLayout.control - AppSpace.g5,
        );
      }
    } else {
      // Выдать пакет — ход стойки; он переживает оплату.
      if (actions.canHandOver) {
        main = _RowButton(
          key: const ValueKey('order-row-main'),
          label: l10n.handOverOrder,
          tone: status == 'READY' || status == 'CLOSED'
              ? _RowTone.selected
              : _RowTone.glass,
          width: mainWidth,
          // Из строки — с вопросом: отменить «выдан» в кассе нечем.
          onPressed: busy ? null : actions.handOverAsked,
        );
      }
      // Сначала счёт, потом оплата — тот же порядок, что в карточке.
      if (actions.canPay) {
        second = pay();
      } else if (actions.canPrintBill) {
        second = _RowButton(
          key: const ValueKey('order-row-bill'),
          label: l10n.ordersGlassBill,
          icon: Icons.receipt_long,
          width: secondWidth,
          onPressed: busy ? null : actions.printBill,
        );
      }
      // Закрытый заказ: копию чека гость просит и после оплаты.
      if (second == null && actions.canReprintClosed) {
        second = _RowButton(
          key: const ValueKey('order-row-receipt'),
          label: l10n.ordersGlassReceipt,
          icon: Icons.print_outlined,
          width: secondWidth,
          onPressed: busy ? null : actions.reprintClosed,
        );
      }
    }

    return [
      ?main,
      if (main != null && second != null) const SizedBox(width: AppSpace.g5),
      ?second,
      if (main == null && second == null)
        const _RowChevron(icon: Icons.chevron_right),
    ];
  }

  /// Строка списка, как на макетах GlassDelivery / GlassTakeaway /
  /// GlassAllOrders: блок состояния, кто и куда, время, сумма, действия.
  Widget _buildHeader(BuildContext context, _DeliveryView? delivery) {
    final l10n = l10nOf(context);
    final status = order.orderStatus.toUpperCase();
    final cancelled = status == 'CANCELLED';

    final dishes = order.items
        .where((i) => i.status.toUpperCase() != 'CANCELLED')
        .length;
    final cancelReason = cancelled ? order.cancelledReason?.trim() : null;

    final String who;
    final String details;
    if (rowActions) {
      // Список одного вида или счета стола. Первая строка — чей это заказ:
      // стол, имя, телефон; без них — вид заказа, больше назвать нечем.
      // Вторая, серым: куда везти (у доставки — только адрес, как на
      // макете), к какому часу, сколько блюд и что просил гость.
      who = [
        ?order.tableName,
        ?_guestName,
        if (_isOffPremise) ?_customerPhone,
      ].join(' · ');
      details = [
        ?order.fullAddress,
        if (order.scheduledFor != null)
          scheduledLabel(l10n, order.scheduledFor!),
        if (order.fullAddress == null && dishes > 0)
          l10n.ordersGlassDishes(dishes),
        if (_orderNote != null) '«${_orderNote!}»',
      ].join(' · ');
    } else {
      // «Все заказы»: в одном списке лежит всё подряд, поэтому первая
      // строка называет вид и стол, а вторая — кто, куда и сколько.
      who = [_orderTypeLabel(context), ?order.tableName].join(' · ');
      details = [
        ?order.fullAddress,
        ?_guestName,
        if (_isOffPremise && order.fullAddress == null) ?_customerPhone,
        if (dishes > 0) l10n.ordersGlassDishes(dishes),
        if (cancelReason != null && cancelReason.isNotEmpty) cancelReason,
        if (_orderNote != null) '«${_orderNote!}»',
      ].join(' · ');
    }
    // Вторую строку ведёт значок: булавка у адреса, часы у «заберут к».
    final IconData? lead = rowActions && order.fullAddress != null
        ? Icons.location_on_outlined
        : rowActions && order.scheduledFor != null
        ? Icons.schedule
        : null;

    final stage = _stageLabel(context, delivery);
    final taken = _takenAt?.toLocal();

    final row = LayoutBuilder(
      builder: (context, box) {
        final g = GlassLayout.of(context);
        // Тесная строка (узкий экран с раскрытой шторкой разделов): первой
        // уходит колонка времени, потом подпись под суммой сжимается.
        final tight = box.maxWidth < 700;
        final buttons = expanded || onToggleExpanded == null
            ? <Widget>[
                if (onToggleExpanded != null)
                  const _RowChevron(icon: Icons.keyboard_arrow_up),
              ]
            : rowActions
            ? _rowButtons(context, delivery)
            : const <Widget>[_RowChevron(icon: Icons.chevron_right)];

        return SizedBox(
          height: 64,
          child: Row(
            children: [
              _buildStateBlock(context),
              const SizedBox(width: AppSpace.g5),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      who.isEmpty ? _orderTypeLabel(context) : who,
                      style: AppStyle.body.copyWith(color: AppColors.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          if (lead != null) ...[
                            GlassGlyph.of(
                              lead,
                              size: 15,
                              color: AppColors.ink3,
                            ),
                            const SizedBox(width: 5),
                          ],
                          Expanded(
                            child: Text(
                              details,
                              style: AppStyle.caption.copyWith(
                                color: AppColors.ink2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (taken != null && !tight) ...[
                const SizedBox(width: AppSpace.g5),
                SizedBox(
                  width: g.narrow ? 72 : 84,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        DateFormat('HH:mm').format(taken),
                        style: AppStyle.body.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                      ),
                      const SizedBox(height: 1),
                      // Живому — сколько висит; закрытому — какого числа.
                      if (!order.isSettled)
                        _OrderAge(since: _takenAt!)
                      else
                        Text(
                          DateFormat('dd.MM').format(taken),
                          style: AppStyle.caption.copyWith(
                            color: AppColors.ink3,
                          ),
                          maxLines: 1,
                        ),
                    ],
                  ),
                ),
              ],
              // Сумма — пока карточка закрыта: в раскрытой она стоит крупно
              // в итогах, и повторять её в шапке — второй счёт на карточке.
              if (!expanded) ...[
                const SizedBox(width: AppSpace.g5),
                SizedBox(
                  // На узком экране сумме тесно только рядом с кнопками:
                  // во «Всех заказах» их нет, и колонка держит полную
                  // ширину; у доставки под суммой стоит стадия.
                  width: !g.narrow || !rowActions
                      ? 170
                      : delivery != null
                      ? 136
                      : 112,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          Money.format(order.total),
                          style: AppStyle.sum.copyWith(
                            color: cancelled ? AppColors.ink3 : AppColors.ink,
                            decoration: cancelled
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                          maxLines: 1,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        _sumNote(context, delivery),
                        key: stage == null
                            ? null
                            : const ValueKey('delivery-stage-badge'),
                        style: AppStyle.caption.copyWith(color: AppColors.ink3),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                      ),
                    ],
                  ),
                ),
              ] else if (stage != null) ...[
                const SizedBox(width: AppSpace.g5),
                Flexible(
                  child: Text(
                    stage,
                    key: const ValueKey('delivery-stage-badge'),
                    style: AppStyle.caption.copyWith(color: AppColors.ink3),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              if (buttons.isNotEmpty) const SizedBox(width: AppSpace.g5),
              ...buttons,
            ],
          ),
        );
      },
    );

    final header = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: row,
    );

    if (onToggleExpanded == null) return header;

    // The whole header, not just the chevron: a row this wide with a target
    // that small is a row that gets missed.
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onToggleExpanded, child: header),
    );
  }

  /// Строка услуги в разбивке счёта, со способом её снять.
  ///
  /// Снимают не здесь: крестик у каждой строки был второй дверью к тому же
  /// самому — и дверью, в которой нельзя написать, почему сняли. Нажатие на
  /// строку открывает тот же список с птичками, что и кнопка «Услуги».
  /// Пока заказ закрыт, строка не нажимается: счёт пробит, и менять его
  /// надо не отсюда.
  Widget _serviceRow(BuildContext context, PosOrderServiceCharge service) {
    final actions = OrderActions.watch(
      context,
      order,
      backLabel: _backLabel(context),
    );
    final editable = actions.canAddService;
    final money = service.isDiscount
        ? '−${Money.amount(service.total)}'
        : Money.amount(service.total);
    final color = service.isDiscount ? AppColors.ok : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: editable ? actions.addService : null,
        child: Row(
          children: [
            Expanded(
              child: Text(
                _serviceLabel(context, service),
                style: AppStyle.label.copyWith(
                  color: AppColors.ink2,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            Text(
              '$money ${Money.currency}',
              maxLines: 1,
              softWrap: false,
              style: AppStyle.label.copyWith(color: color ?? AppColors.ink),
            ),
            if (editable) ...[
              const SizedBox(width: 4),
              const GlassGlyph.of(
                Icons.chevron_right,
                size: 16,
                color: AppColors.ink3,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Название услуги и ставка, если она процентная: «Персонал 20%» рядом с
  /// суммой отвечает на вопрос «почему столько» без открытия настроек.
  String _serviceLabel(BuildContext context, PosOrderServiceCharge service) {
    final name = service.nameForLang(LanguageProvider.instance.lang);
    if (!service.isPercent) return name;
    final rate = service.amount == service.amount.roundToDouble()
        ? service.amount.toStringAsFixed(0)
        : '${service.amount}';
    return '$name $rate%';
  }

  /// Когда заказ завели.
  ///
  /// Не `updatedAt`, который карточка показывала раньше: тот двигается от
  /// каждой правки, и час на карточке менялся оттого, что кассир дописал
  /// блюдо. От него же считался бы и возраст — и заказ, который висит с утра,
  /// выглядел бы свежим ровно потому, что к нему подходили.
  /// Что просил гость. Пусто — когда не просил ничего.
  String? get _orderNote {
    final note = order.note?.trim();
    return note == null || note.isEmpty ? null : note;
  }

  DateTime? get _takenAt => order.createdAt ?? order.sentAt ?? order.updatedAt;

  /// A courier run or a bag over the counter — an order whose guest is not
  /// in the room.
  bool get _isOffPremise {
    final type = order.orderType.toUpperCase();
    return type == 'DELIVERY' || type == 'TAKEAWAY';
  }

  /// The guest's number, written the way the rest of the console writes one.
  /// Null when the order carries none, which a takeaway rung up at the
  /// counter usually does not.
  String? get _customerPhone {
    final stored = order.customerPhone?.trim();
    if (stored == null || stored.isEmpty) return null;
    final local = turkmenPhoneDisplay(stored);
    // Anything that is not a Turkmen mobile is shown as it was stored rather
    // than squeezed into a mask it does not fit.
    return local.length < 9 ? stored : '+993 $local';
  }

  /// Имя гостя, если оно вписано. Пустая строка — это «имени нет»: касса
  /// стирает имя именно ею, и в шапке она нарисовала бы иконку человека
  /// рядом с пустотой.
  String? get _guestName {
    final typed = order.customerName?.trim();
    return typed == null || typed.isEmpty ? null : typed;
  }

  /// A delivery drawn the new way says
  /// its stage — "Оплачено курьером · в пути", "Не доставлен · …" — because
  /// the order status alone no longer tells a paid order from an unpaid one.
  /// An order nobody has taken yet still says so first, and the stages where
  /// nothing has happened to the money keep the order's own status.
  ///
  /// Само состояние заказа — в блоке слева; здесь остаётся стадия доставки —
  /// то, чего в слове «Готов» нет: строкой под суммой. Null, когда сказать
  /// сверх состояния нечего.
  String? _stageLabel(BuildContext context, _DeliveryView? delivery) {
    if (delivery == null || _waiting) return null;
    return deliveryStageBadge(
      l10nOf(context),
      delivery.stage,
      delivery.couriers.deliveryFor(order.id),
    )?.label;
  }

  /// Why a cancelled order came off, under the header where the pill says
  /// that it did.
  ///
  /// The pill alone made every cancellation look the same — a red word and
  /// no account of it. Someone reading the day back is asking why, and the
  /// answer was already on the order, just never shown.
  ///
  /// Null for everything else: a live order has nothing to explain, and an
  /// order cancelled before the reason was required has nothing written.
  Widget? _buildCancelReason(BuildContext context) {
    if (order.orderStatus.toUpperCase() != 'CANCELLED') return null;
    final reason = order.cancelledReason?.trim();
    if (reason == null || reason.isEmpty) return null;

    // Красным текстом на волоске, без заливки: опасное в «Стекле» — это
    // цвет слова, а не плашка.
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, AppSpace.g4, 14, AppSpace.g4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hair)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: GlassGlyph(
              GlassIcons.alert,
              size: 16,
              color: AppColors.tintInk,
            ),
          ),
          const SizedBox(width: AppSpace.g3),
          Expanded(
            child: Text(
              '${l10nOf(context).reasonLabel}: $reason',
              style: AppStyle.label.copyWith(
                color: AppColors.tintInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Кто и когда закрыл счёт — мелкой строкой в раскрытой карточке.
  String? _settledLine(BuildContext context) {
    final l10n = l10nOf(context);
    if (!order.isSettled || order.settledAt == null) return null;
    return order.closedAt != null && order.closedByName != null
        ? l10n.orderClosedBy(
            order.closedByName!,
            _formatOrderDateTime(order.closedAt!.toLocal()),
          )
        : l10n.orderSettledAt(_formatOrderDateTime(order.settledAt!.toLocal()));
  }

  /// Раскрытая карточка — чек заказа с макета: слева строки блюд «2 × …» на
  /// волоске, справа строки гостя, итоги и кнопки.
  Widget _buildContent(BuildContext context, _DeliveryView? delivery) {
    final l10n = l10nOf(context);
    final actions = _actions(context, delivery);
    final settledLine = _settledLine(context);
    final note = _orderNote;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
      child: Row(
        // Not IntrinsicHeight: a Wrap reports the height of one run, so with
        // two rows of dishes the panel was measured 49px short and overflowed.
        // The separator is a border on the panel instead of a stretched rule.
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Grouped by the trip to the table they came on. A guest who
                // ordered a burger, ate, then ordered cake has two rounds, and
                // the waiter and the guest both think of them separately.
                // Below two rounds a heading is noise, so there is none.
                // Кто добавил подзаказ — в заголовке, рядом с номером. Один
                // подзаказ получает заголовок только ради имени: иначе он шум.
                for (final group in order.rounds) ...[
                  if (order.hasSeveralRounds ||
                      PosOrder.roundAuthor(group.items) != null)
                    _RoundHeader(
                      round: group.round,
                      items: group.items,
                      author: PosOrder.roundAuthor(group.items),
                      isFirst: group.round == order.rounds.first.round,
                    ),
                  for (var i = 0; i < group.items.length; i++)
                    // Строка блюда на волосяной линии, как строка чека на
                    // макете заказа.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: i == group.items.length - 1
                            ? null
                            : const Border(
                                bottom: BorderSide(color: AppColors.hair),
                              ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: _buildItemRow(context, group.items[i]),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s5),
          Container(
            // Fixed rather than a share of the row: the money column holds
            // the same handful of figures whatever the order, and a flexible
            // one stole space the dishes needed.
            width: GlassLayout.of(context).narrow ? 280 : 340,
            padding: const EdgeInsets.only(left: AppSpace.s5, top: 2),
            decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: AppColors.hair)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Строки гостя, как в чеке макета: плотное стекло, значок
                // слева. Комментарий — целиком, сколько бы строк он ни занял.
                GlassSurface(
                  level: GlassLevel.strong,
                  radius: AppRadius.inner,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: GlassGlyph(
                          GlassIcons.comment,
                          size: 18,
                          color: AppColors.ink2,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.comment,
                              style: AppStyle.caption.copyWith(
                                color: AppColors.ink3,
                              ),
                            ),
                            Text(
                              note ?? l10n.nothingInComments,
                              style: AppStyle.label.copyWith(
                                color: note == null
                                    ? AppColors.ink2
                                    : AppColors.ink,
                                fontWeight: note == null
                                    ? FontWeight.w600
                                    : FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Имя на заказе. Гость за столиком представляется — «это для
                // Мяхри», — и зал ищет его по имени, а не по номеру стола:
                // на вынос и в зале с переставленной мебелью номер ничего не
                // говорит. Раньше имя показывалось, только если приехало с
                // сайта; теперь его можно вписать здесь.
                _GuestName(order: order),
                // A fixed gap, not a Spacer: without IntrinsicHeight the
                // column is min-sized and has no free space to hand out.
                const SizedBox(height: AppSpace.g5),
                // Outside the action block on purpose: a closed or cancelled
                // order has no buttons left, and what it came to is still the
                // first thing anyone asks about it.
                _buildMoneySummary(context, delivery),
                // Закрытый заказ: кнопок у него не осталось, а копию чека
                // гость просит и после оплаты.
                if (actions.canReprintClosed) ...[
                  const SizedBox(height: AppSpace.s4),
                  GlassPill(
                    key: const ValueKey('order-reprint-closed'),
                    label: l10n.printReceipt,
                    icon: Icons.print_outlined,
                    expand: true,
                    onPressed: actions.reprintClosed,
                    blur: false,
                  ),
                ],
                // Деньги на заказе есть — их можно снять: не та сумма, не тот
                // способ, не тот заказ. Закрытый заказ после этого снова в
                // работе.
                if (actions.canVoidPayment) ...[
                  const SizedBox(height: AppSpace.s2),
                  GlassPill(
                    key: const ValueKey('order-void-payment'),
                    label: l10n.voidPaymentTitle,
                    icon: Icons.arrow_back,
                    expand: true,
                    onPressed: actions.voidPayment,
                    blur: false,
                  ),
                ],
                if (actions.hasLiveActions) ...[
                  const SizedBox(height: AppSpace.s4),
                  _buildActionButtons(context, delivery, actions),
                ],
                // A delivered order has nothing left to press, only a line
                // saying who carried it and when.
                if (delivery?.stage == DeliveryStage.delivered)
                  OrderDeliveryPanel(
                    order: order,
                    stage: delivery!.stage,
                    couriers: delivery.couriers,
                    backLabel: _backLabel(context),
                  ),
                // Полный номер смены, мелко и один раз: на чеке и в шапке
                // карточки стоит короткий 1…100, а этот нужен, когда заказ
                // ищут в отчёте или сверяют с боксом. Рядом — кто и когда
                // закрыл счёт.
                const SizedBox(height: AppSpace.s3),
                Text(
                  [
                    l10n.orderFullId(order.orderNumber),
                    ?settledLine,
                  ].join(' · '),
                  style: AppStyle.caption.copyWith(color: AppColors.ink3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _moneyRow(
    BuildContext context,
    String label,
    String value, {
    Color? color,
    int labelLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          // The label gives way, never the figure: "Плата за сервис 10%" next
          // to its amount is wider than the column, and a rigid Row overflowed
          // rather than shortening the words.
          Expanded(
            child: Text(
              label,
              style: AppStyle.label.copyWith(
                color: AppColors.ink2,
                fontWeight: FontWeight.w600,
              ),
              maxLines: labelLines,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          Text(
            '$value ${Money.currency}',
            maxLines: 1,
            softWrap: false,
            style: AppStyle.label.copyWith(color: color ?? AppColors.ink),
          ),
        ],
      ),
    );
  }

  /// What the order comes to, at the head of the column that pays it.
  ///
  /// The breakdown explains a total bigger than the food — the discount that
  /// came off, the service that went on — and then gets out of the way: the
  /// figure the cashier reads out is set two sizes larger than anything else
  /// on the card.
  Widget _buildMoneySummary(BuildContext context, _DeliveryView? delivery) {
    final l10n = l10nOf(context);
    // A cash delivery says what the courier pays the cafe instead. After the
    // courier pays, "К оплате" would be the delivery fee — which the courier
    // collects from the guest — and read as a debt.
    final courierRows =
        delivery == null ||
            order.isCardPayment ||
            delivery.stage == DeliveryStage.cancelled
        ? null
        : _courierMoneyRows(context, delivery.stage);
    final partly = courierRows == null && order.isPartlyPaid;

    // Tappable: the card has room for the running figures, but where the
    // money actually came from lives in the payments table, and until now
    // nothing on the console showed it.
    return InkWell(
      onTap: OrderActions(
        context,
        order,
        backLabel: _backLabel(context),
      ).showMoney,
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: Container(
        // Итоги без плашки: строки и крупная сумма, как в чеке на макете.
        padding: const EdgeInsets.symmetric(vertical: AppSpace.g3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (order.hasMoneyBreakdown) ...[
              _moneyRow(
                context,
                l10n.subtotal,
                order.subtotal.toStringAsFixed(2),
              ),
              // A line per promotion, named. "Скидка" alone told a guest that
              // something had happened to the price and not what.
              for (final line in discountLines(
                discountTotal: order.discountTotal,
                promotions: [
                  for (final p in order.promotions)
                    AppliedPromotion(
                      name: p.nameForLang(LanguageProvider.instance.lang),
                      amount: p.amount,
                    ),
                ],
                plainLabel: l10n.discount,
              ))
                _moneyRow(
                  context,
                  line.label,
                  '-${line.amount.toStringAsFixed(2)}',
                  color: AppColors.ok,
                ),
              if (order.deliveryFee > 0)
                _moneyRow(
                  context,
                  l10n.orderTypeDelivery,
                  Money.amount(order.deliveryFee),
                ),
              // Charged for holding the table. Without this line the cashier
              // reads a total bigger than the food plus the service and has
              // nothing on screen to explain the difference with.
              if (order.bookingFee > 0)
                _moneyRow(
                  context,
                  l10n.bookingFee,
                  Money.amount(order.bookingFee),
                ),
              if (order.serviceCharge > 0)
                _moneyRow(
                  context,
                  order.serviceChargePercent != null
                      ? '${l10n.serviceCharge} ${order.serviceChargePercent!.toStringAsFixed(0)}%'
                      : l10n.serviceCharge,
                  order.serviceCharge.toStringAsFixed(2),
                ),
              // Каждая услуга своей строкой, а не одной суммой: «итого на 240
              // больше» кассир не объяснит гостю, а «VIP-комната 200» и
              // «Персонал −20%» объяснит.
              for (final service in order.serviceCharges)
                _serviceRow(context, service),
              const SizedBox(height: AppSpace.s2),
              const Divider(height: 1, color: AppColors.hair),
              const SizedBox(height: AppSpace.s2),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    l10n.paymentTotal,
                    style: AppStyle.body.copyWith(color: AppColors.ink),
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      Money.format(order.total),
                      style: AppStyle.total.copyWith(color: AppColors.ink),
                    ),
                  ),
                ),
              ],
            ),
            if (courierRows != null) ...[
              const SizedBox(height: AppSpace.s2),
              ...courierRows,
            ],
            // Only once a part payment has been taken — on everything else the
            // total is the amount owed and repeating it reads as a second bill.
            if (partly) ...[
              const SizedBox(height: AppSpace.s2),
              _moneyRow(
                context,
                l10n.paymentPaid,
                Money.amount(order.amountPaid),
                color: AppColors.ok,
              ),
              _moneyRow(
                context,
                l10n.paymentDue,
                Money.amount(order.amountDue),
                color: AppColors.waitInk,
              ),
            ],
            const SizedBox(height: AppSpace.s2),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  l10n.moneyDialogOpen,
                  style: AppStyle.caption.copyWith(color: AppColors.ink2),
                ),
                const SizedBox(width: 2),
                const GlassGlyph.of(
                  Icons.chevron_right,
                  size: 14,
                  color: AppColors.ink2,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The money rows under "Итого" for a cash delivery: what the courier is
  /// to pay the cafe, or what they paid and what they keep.
  List<Widget> _courierMoneyRows(BuildContext context, DeliveryStage stage) {
    final l10n = l10nOf(context);
    final money = DeliveryMoney.of(order);
    final paid =
        stage == DeliveryStage.paidWaiting ||
        stage == DeliveryStage.paidOnTheWay ||
        stage == DeliveryStage.delivered ||
        (stage == DeliveryStage.failed && money.toPay <= 0);
    if (!paid) {
      return [
        _moneyRow(
          context,
          l10n.courierPaysCafe,
          Money.amount(money.toPay),
          color: AppColors.ink,
        ),
      ];
    }
    return [
      _moneyRow(
        context,
        l10n.paidByCourierRow,
        Money.amount(money.due),
        color: AppColors.ok,
      ),
      if (money.fee > 0)
        _moneyRow(
          context,
          l10n.courierKeepsFeeRow,
          Money.amount(money.fee),
          color: AppColors.ink3,
          // A sentence, not a label: cut to one line it said nothing.
          labelLines: 2,
        ),
    ];
  }

  /// Одна кнопка на всё, что в заказе можно поменять.
  ///
  /// Кнопок было по одной на каждое изменение — «дописать блюда», «поменять
  /// тип», «пересадить», «услуга», — и всё равно половины не было: снять
  /// блюдо с заказа, ушедшего на кухню, нечем, а адрес и телефон доставки
  /// после создания не правились вовсе. Гость, передумавший, куда везти,
  /// стоил отмены заказа и набора его заново.
  ///
  /// Теперь за этой кнопкой тот же экран, на котором заказ набирали, только
  /// с его содержимым: блюда, адрес, телефон, комментарий, тип — и одно
  /// «Сохранить». Карточке остались деньги и судьба заказа: принять, счёт,
  /// оплата, отмена.
  Widget _editButton(BuildContext context, OrderActions actions) => GlassPill(
    key: const ValueKey('order-edit'),
    label: l10nOf(context).editOrder,
    icon: Icons.edit_outlined,
    expand: true,
    onPressed: actions.edit,
    blur: false,
  );

  /// «Принять» — красная, одна на карточку.
  Widget _acceptButton(BuildContext context, OrderActions actions) =>
      GlassPrimaryButton(
        label: l10nOf(context).accept,
        icon: Icons.check,
        onPressed: actions.accept,
        height: 56,
      );

  /// «Счёт»: первый раз, остаток или ещё раз — меняется только подпись.
  ///
  /// A printed bill is not the end of it: a table that split the bill asks
  /// for the rest next, and a guest who ordered again needs a second paper.
  Widget _billButton(BuildContext context, OrderActions actions) {
    final l10n = l10nOf(context);
    return GlassPill(
      label: !order.billRequested
          ? l10n.requestBill
          : order.hasUnbilledItems
          ? l10n.billRest
          : l10n.billAgain,
      icon: order.billRequested && !order.hasUnbilledItems
          ? Icons.check
          : Icons.receipt_long,
      expand: true,
      onPressed: actions.printBill,
      blur: false,
    );
  }

  Widget _cancelButton(BuildContext context, OrderActions actions) => GlassPill(
    label: l10nOf(context).cancelOrder,
    expand: true,
    onPressed: actions.cancel,
    tone: GlassPillTone.danger,
    blur: false,
  );

  /// Что решают до счёта и оплаты: блюда, от которых отказался официант, и
  /// блюда, которые гость дозаказал.
  List<Widget> _pendingDecisions(BuildContext context, OrderActions actions) =>
      [
        // A waiter has asked for a line to come off. The money decision is
        // the cashier's, and it sits above bill/pay for the same reason the
        // acceptance banner does — you would not close a bill mid-argument.
        if (order.hasItemsAwaitingCancelDecision) ...[
          for (final item in order.itemsAwaitingCancelDecision)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s2),
              child: _CancelDecisionRow(order: order, item: item),
            ),
        ],
        // A guest ordering again onto an order the kitchen already has does
        // not reach the pass on their own — someone accepts the new lines
        // first. Sits above bill/pay because you would not close a bill with
        // dishes still unsent.
        if (actions.canAcceptNewItems) ...[
          _buildNewItemsBanner(context, actions),
          const SizedBox(height: AppSpace.s2),
        ],
      ];

  Widget _buildActionButtons(
    BuildContext context,
    _DeliveryView? delivery,
    OrderActions actions,
  ) {
    if (delivery != null) {
      return _buildDeliveryActions(context, delivery, actions);
    }

    // Who carries it is a decision about this order, so it sits on the card
    // whether or not this person is the one who takes the money.
    final isDelivery = order.orderType.toUpperCase() == 'DELIVERY';
    final showsBillAndPay = actions.canPrintBill;
    final canHandOver = actions.offersHandOver;

    if (!actions.mayTakePayment &&
        !actions.mayCancel &&
        !isDelivery &&
        !canHandOver &&
        !actions.canAccept &&
        !actions.canEdit) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Not before the kitchen has it: the server refuses the run, and a
        // button that answers with an error is worse than one that waits.
        // Above everything: an order nobody has taken is not a bill yet, and
        // every other action here assumes it is.
        if (actions.canAccept) ...[
          _acceptButton(context, actions),
          const SizedBox(height: AppSpace.s2),
        ],
        if (isDelivery && !actions.isSettled && order.readyForCourier)
          OrderCourierBlock(orderId: order.id, order: order),
        ..._pendingDecisions(context, actions),
        if (showsBillAndPay)
          // Closing is two moves: the bill prints, the guest checks it, then
          // they pay. Paying stays out of reach until the bill has been out,
          // so the order of events at the counter is the order on screen.
          // Stacked, not side by side: the two labels share a 280px column,
          // and half of it truncated the bill button to "Запросить …" — the
          // button that has to be pressed first.
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _billButton(context, actions),
              const SizedBox(height: AppSpace.s2),
              // Чёрная, а не красная: красное в карточке — только «Принять»,
              // то, без чего заказ не начнётся. Условие прежнее.
              GlassPill(
                key: const ValueKey('order-pay'),
                label: l10nOf(context).payOrder,
                icon: Icons.credit_card,
                tone: GlassPillTone.selected,
                expand: true,
                blur: false,
                onPressed: actions.canPay ? actions.pay : null,
              ),
            ],
          ),
        // The bag across the counter. Takeaway only: a plate in the hall is
        // the waiter's to serve and a delivery is the courier's. Sits under
        // bill and pay because that is the order of events at a counter.
        if (canHandOver) ...[
          if (showsBillAndPay) const SizedBox(height: AppSpace.s2),
          GlassPill(
            label: order.handedOver
                ? l10nOf(context).orderHandedOver
                : l10nOf(context).handOverOrder,
            icon: order.handedOver ? Icons.check : Icons.shopping_bag_outlined,
            expand: true,
            onPressed: actions.canHandOver ? actions.handOver : null,
            blur: false,
          ),
        ],
        // Блюда, адрес, телефон, комментарий, тип, услуга, пересадка — всё
        // это за одной кнопкой, на экране самого заказа.
        if (actions.canEdit) ...[
          if (actions.mayTakePayment || canHandOver)
            const SizedBox(height: AppSpace.s2),
          _editButton(context, actions),
        ],
        // Поверх заказа ушедших гостей заказали новые: их часть выносится в
        // свой заказ. Не для доставки и не когда деньги уже взяты — бокс
        // такое не делит.
        if (actions.canSplit) ...[
          const SizedBox(height: AppSpace.s2),
          GlassPill(
            key: const ValueKey('order-split'),
            label: l10nOf(context).splitOrder,
            icon: Icons.call_split,
            expand: true,
            onPressed: actions.split,
            blur: false,
          ),
        ],
        if ((actions.mayTakePayment || canHandOver) && actions.canCancel)
          const SizedBox(height: AppSpace.s2),
        if (actions.canCancel) _cancelButton(context, actions),
      ],
    );
  }

  /// The buttons of a delivery drawn the courier-prepay way.
  ///
  /// The money is the courier's to hand over at pickup, so the general "Pay"
  /// is gone: the delivery panel carries "Курьер оплатил X" instead, and a
  /// small "Другая оплата" is left for the rare guest who pays at the counter.
  /// Cancelling is offered only while none of the courier's money is in —
  /// after a failed run "Еда вернулась" does it, giving the money back first.
  Widget _buildDeliveryActions(
    BuildContext context,
    _DeliveryView delivery,
    OrderActions actions,
  ) {
    final l10n = l10nOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (actions.canAccept) ...[
          _acceptButton(context, actions),
          const SizedBox(height: AppSpace.s2),
        ],
        // Not before the order is accepted: the box refuses a courier for
        // food nobody is cooking, and an accepted order is the kitchen's a
        // moment later (see [PosOrder.readyForCourier]). Once money or a
        // failed run is in the picture the panel is there regardless.
        if (actions.showsDeliveryPanel)
          OrderDeliveryPanel(
            order: order,
            stage: delivery.stage,
            couriers: delivery.couriers,
            backLabel: _backLabel(context),
          ),
        ..._pendingDecisions(context, actions),
        // The bill travels in the bag, so it stays.
        if (actions.canPrintBill) _billButton(context, actions),
        if (actions.canPay) ...[
          const SizedBox(height: AppSpace.s2),
          GlassPill(
            key: const ValueKey('delivery-other-payment'),
            label: l10n.otherPayment,
            icon: Icons.credit_card,
            expand: true,
            onPressed: actions.pay,
            blur: false,
          ),
        ],
        if (actions.canEdit) ...[
          const SizedBox(height: AppSpace.s2),
          _editButton(context, actions),
        ],
        // The box refuses to cancel a delivery with money on it: once
        // anything is paid, the only way out is "Еда вернулась", which gives
        // it back first. Nor once the courier is on the road.
        if (actions.canCancel) ...[
          const SizedBox(height: AppSpace.s2),
          _cancelButton(context, actions),
        ],
        // «Клиент не взял заказ» for a courier without the app.
        if (actions.canMarkNotTaken) ...[
          const SizedBox(height: AppSpace.s2),
          GlassPill(
            key: const ValueKey('delivery-not-taken'),
            label: l10n.cancelReasonClientNoShow,
            icon: Icons.block,
            expand: true,
            onPressed: actions.markNotTaken,
            tone: GlassPillTone.danger,
            blur: false,
          ),
        ],
      ],
    );
  }

  /// Guest-added lines waiting for someone to accept them and send them to
  /// the kitchen.
  Widget _buildNewItemsBanner(BuildContext context, OrderActions actions) {
    return GlassSurface(
      level: GlassLevel.strong,
      radius: AppRadius.inner,
      padding: const EdgeInsets.all(AppSpace.g5),
      // Stacked, not side by side. The button's label is a sentence of
      // its own ("Accept and send to the kitchen"), and in a 280px
      // column it left the message beside it about ten pixels to live
      // in — which printed it one character per line.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: GlassGlyph(
                  GlassIcons.bell,
                  size: 18,
                  color: AppColors.ink2,
                ),
              ),
              const SizedBox(width: AppSpace.g4),
              Expanded(
                child: Text(
                  l10nOf(context).newItemsFromGuest(
                    order.itemsAwaitingAcceptance.fold(
                      0,
                      (sum, item) => sum + item.quantity,
                    ),
                  ),
                  style: AppStyle.label.copyWith(color: AppColors.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          // Чёрная — следующий шаг; красная в карточке одна, «Принять».
          // На узком экране «Принять и отправить на кухню» в колонку не
          // входит: там подпись ужимается целиком, а не теряет конец.
          if (GlassLayout.of(context).narrow)
            _RowButton(
              label: l10nOf(context).acceptNewItems,
              tone: _RowTone.selected,
              width: double.infinity,
              onPressed: actions.acceptNewItems,
            )
          else
            GlassPill(
              label: l10nOf(context).acceptNewItems,
              tone: GlassPillTone.selected,
              expand: true,
              blur: false,
              horizontalPadding: 10,
              onPressed: actions.acceptNewItems,
            ),
        ],
      ),
    );
  }

  /// An extra's name as the console is currently set, not the English one the
  /// order snapshotted — otherwise the card and the picker disagree.
  String _addonName(PosOrderItemExtra extra) =>
      extra.nameForLang(LanguageProvider.instance.lang);

  List<_AddonRow> _addonsForItem(PosOrderItem item) {
    final lang = LanguageProvider.instance.lang;
    if (item.isCombo) {
      final rows = <_AddonRow>[];
      for (final slot in item.comboSlots) {
        for (final option in slot.options) {
          rows.add(
            _AddonRow(
              '${slot.nameForLang(lang, comboId: item.comboId)}: '
              '${option.nameForLang(lang)}',
              option.priceDelta,
            ),
          );
          for (final extra in option.extras) {
            rows.add(_AddonRow(_addonName(extra), extra.priceDelta));
          }
        }
      }
      return rows;
    }

    return item.extras
        .map((extra) => _AddonRow(_addonName(extra), extra.priceDelta))
        .toList();
  }

  /// Whether a cashier may still change lines on this order. The server has
  /// the last word; this only keeps a button off a row where it would fail.
  bool get _linesAreEditable => const [
    'PENDING',
    'OPEN',
    'SENT_TO_KITCHEN',
    'COOKING',
    'READY',
  ].contains(order.orderStatus.toUpperCase());

  /// Кассир решает про блюдо, которое официант уже убрал со счёта.
  Future<void> _settleWaiterRemoval(
    BuildContext context,
    PosOrderItem item,
    bool chargeGuest,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<OrderProvider>().settleItemCancel(
        orderId: order.id,
        itemId: item.id,
        chargeGuest: chargeGuest,
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  /// One dish of the order, as a single full-width line.
  ///
  /// Reads like a bill line: how many and which dish on the left, what it
  /// costs against the right edge of the name column, what was added to it
  /// underneath. Everything that is a decision rather than a fact — where the
  /// line stands, why it came off, whether it can still be changed — is
  /// gathered at the far end.
  Widget _buildItemRow(BuildContext context, PosOrderItem item) {
    final l10n = l10nOf(context);
    final addons = _addonsForItem(item);
    final struck = item.isCancelled;
    final faded = item.isCancelled && !item.billed;
    // A cancelled line is already crossed out for being cancelled; pairing two
    // prices on it as well would say two things with one mark.
    final showsOffer = item.hasDiscount && !item.isCancelled;
    final showsReason = item.isCancelled || item.awaitsCancelDecision;

    final trailing = <Widget>[
      if (item.isCancelled)
        GlassChip(
          label: item.billed ? l10n.stillCharged : l10n.cancelledLabel,
          kind: item.billed ? GlassChipKind.wait : GlassChipKind.soft,
        )
      else if (item.awaitsCancelDecision)
        GlassChip(label: l10n.refusedDish, kind: GlassChipKind.tint)
      else if (item.served)
        GlassChip(
          label: l10n.statusServed,
          kind: GlassChipKind.ok,
          icon: Icons.check,
        ),
      // Says which of these the kitchen does not have yet, so the banner
      // above has something to point at.
      if (item.awaitsAcceptance)
        GlassChip(label: l10n.awaitingAcceptance, kind: GlassChipKind.wait),
      // Официант убрал блюдо — оно уже не в счёте. «Взять с гостя» за уже
      // приготовленное — явное действие кассира, не по умолчанию; и обратно.
      if (!order.isSettled && item.removedByWaiter)
        GlassPill(
          label: l10n.chargeGuestAnyway,
          onPressed: () => _settleWaiterRemoval(context, item, true),
          blur: false,
          height: AppLayout.touchMin,
        )
      else if (!order.isSettled && item.chargedAfterWaiterRemoval)
        GlassPill(
          label: l10n.dontCharge,
          onPressed: () => _settleWaiterRemoval(context, item, false),
          blur: false,
          height: AppLayout.touchMin,
        ),
    ];

    // Changing a line opens by tapping the line itself. The row carried an
    // "Изменить" button on every editable dish, which put a control on most
    // rows of a card that is already dense, to say what the row's own tap
    // could.
    final canEdit = _linesAreEditable && item.isEditable;
    final variantLabel = item.variantForLang(LanguageProvider.instance.lang);

    final sub = AppStyle.caption.copyWith(
      color: faded ? AppColors.ink3 : AppColors.ink2,
    );
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // «2 ×» слева, как в чеке макета: фото блюда в строке счёта нет.
        SizedBox(
          width: 38,
          child: Text(
            '${item.quantity} ×',
            style: AppStyle.body.copyWith(
              color: faded ? AppColors.ink3 : AppColors.ink2,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            softWrap: false,
          ),
        ),
        const SizedBox(width: AppSpace.g3),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Name and figure on one line, the way a bill is read: the eye
              // runs along the dish and lands on what it costs.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      item.nameForLang(LanguageProvider.instance.lang),
                      style: AppStyle.body.copyWith(
                        color: faded ? AppColors.ink3 : AppColors.ink,
                        decoration: struck ? TextDecoration.lineThrough : null,
                        decorationColor: AppColors.ink3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpace.s3),
                  // An offer on this dish puts the old price beside the new
                  // one, quietly struck. Not the same strike as a cancelled
                  // line, which crosses the whole row — this one is smaller
                  // and grey, and it is only ever the price that wears it.
                  if (showsOffer) ...[
                    Text(
                      Money.format(item.totalPrice),
                      maxLines: 1,
                      softWrap: false,
                      style: AppStyle.label.copyWith(
                        color: AppColors.ink3,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: AppColors.ink3,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    Money.format(
                      showsOffer ? item.discountedTotal : item.totalPrice,
                    ),
                    maxLines: 1,
                    softWrap: false,
                    style: AppStyle.body.copyWith(
                      fontWeight: FontWeight.w800,
                      color: faded ? AppColors.ink3 : AppColors.ink,
                      decoration: struck ? TextDecoration.lineThrough : null,
                      decorationColor: AppColors.ink3,
                    ),
                  ),
                ],
              ),
              // Под названием серой строкой, как «95,00 за порцию · без
              // лука» на макете: сначала порция — это не добавка, а какое
              // именно блюдо заказали, — потом то, что к нему добавили.
              if (addons.isNotEmpty || variantLabel != null) ...[
                const SizedBox(height: 2),
                Wrap(
                  spacing: 10,
                  runSpacing: 2,
                  children: [
                    if (variantLabel != null)
                      Text(
                        variantLabel,
                        style: sub.copyWith(
                          color: faded ? AppColors.ink3 : AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    for (final addon in addons)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              addon.label,
                              style: sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (addon.price > 0) ...[
                            const SizedBox(width: 4),
                            Text(
                              Money.addition(addon.price),
                              style: sub.copyWith(color: AppColors.ink3),
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ],
                        ],
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (trailing.isNotEmpty || showsReason) ...[
          const SizedBox(width: AppSpace.s3),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                // A Wrap, not a Row: on a narrow console the pill and the
                // button do not both fit on the line, and they drop under
                // each other rather than running off the card.
                if (trailing.isNotEmpty)
                  Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: trailing,
                  ),
                // Under the badge that says it came off, because the two are
                // one thought. Anywhere else and the shift report is the only
                // place to find out why — too late to ask the guest.
                if (showsReason) _CancelReasonNote(item: item),
              ],
            ),
          ),
        ],
      ],
    );

    if (!canEdit) return row;

    return InkWell(
      onTap: () => showOrderLineEditor(context, orderId: order.id, item: item),
      borderRadius: BorderRadius.circular(AppRadius.chip),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: row,
      ),
    );
  }
}

/// Names one trip to the table and what it came to.
class _RoundHeader extends StatelessWidget {
  const _RoundHeader({
    required this.round,
    required this.items,
    required this.isFirst,
    this.author,
  });

  final int round;
  final List<PosOrderItem> items;
  final bool isFirst;

  /// Кто добавил этот подзаказ. Null — не показываем.
  final String? author;

  /// Время, когда раунд пробили: самое раннее у его строк.
  static DateTime? _punchedAt(List<PosOrderItem> items) {
    DateTime? first;
    for (final item in items) {
      final at = item.createdAt;
      if (at == null) continue;
      if (first == null || at.isBefore(first)) first = at;
    }
    return first?.toLocal();
  }

  static String _clock(DateTime at) =>
      '${at.hour.toString().padLeft(2, '0')}:'
      '${at.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final sum = items
        .where((i) => i.billed)
        .fold<double>(0, (total, i) => total + i.totalPrice);

    // Когда раунд пробили. Берём самое раннее время его строк: раунд —
    // это один заход к столу, и начался он с первой пробитой позиции
    // (Расул, 19 дек 2026). У строки, пришедшей со старого бокса, времени
    // нет — тогда в заголовке его просто не будет.
    final at = _punchedAt(items);
    final title = author == null
        ? l10n.roundLabel(round)
        : l10n.roundAuthorLabel(l10n.roundLabel(round), author!);

    return Padding(
      padding: EdgeInsets.only(top: isFirst ? 2 : 14, bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              at == null ? title : l10n.roundAtLabel(title, _clock(at)),
              style: AppStyle.caption.copyWith(
                color: AppColors.ink2,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          Text(
            Money.format(sum),
            maxLines: 1,
            softWrap: false,
            style: AppStyle.caption.copyWith(
              color: AppColors.ink2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Why a dish came off the order, under the dish it came off.
class _CancelReasonNote extends StatelessWidget {
  const _CancelReasonNote({required this.item});

  final PosOrderItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final why = cancelReasonLabel(l10n, item.cancelReason);
    final reason = item.cancelRequestedAt != null && item.isCancelled
        ? '${l10n.removedByWaiter} · $why'
        : why;
    final note = item.cancelNote?.trim();

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            reason,
            textAlign: TextAlign.right,
            style: AppStyle.caption.copyWith(color: AppColors.tintInk),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (note != null && note.isNotEmpty)
            Text(
              note,
              textAlign: TextAlign.right,
              style: AppStyle.caption.copyWith(color: AppColors.ink3),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}

/// Сколько заказ уже висит.
///
/// Живым заказам это нужнее времени, когда их завели: «17:15» кассир ещё
/// должен вычесть из текущего часа, а «висит 40 мин» читается сразу. Через
/// час ожидания подпись краснеет — не как ошибка, а как то, на что стоит
/// посмотреть раньше остальных.
///
/// Часы на весь список одни: двадцать пять карточек с собственным таймером
/// будили бы кадр по очереди. Пока ни одной такой подписи на экране нет,
/// таймера тоже нет.
class _OrderAge extends StatefulWidget {
  const _OrderAge({required this.since});

  final DateTime since;

  @override
  State<_OrderAge> createState() => _OrderAgeState();
}

/// Через столько ожидание перестаёт быть обычным.
const Duration _lateAfter = Duration(hours: 1);

class _OrderAgeState extends State<_OrderAge> {
  static final ValueNotifier<DateTime> _clock = ValueNotifier(DateTime.now());
  static Timer? _timer;
  static int _watchers = 0;

  @override
  void initState() {
    super.initState();
    _watchers++;
    _timer ??= Timer.periodic(const Duration(seconds: 30), (_) {
      _clock.value = DateTime.now();
    });
  }

  @override
  void dispose() {
    _watchers--;
    if (_watchers == 0) {
      _timer?.cancel();
      _timer = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return ValueListenableBuilder<DateTime>(
      valueListenable: _clock,
      builder: (context, now, _) {
        final waited = now.difference(widget.since);
        // Часы устройства и часы коробки расходятся на секунды, и заказ,
        // пришедший «из будущего», не должен висеть минус три минуты.
        final age = waited.isNegative ? Duration.zero : waited;
        final late = age >= _lateAfter;
        // «6 мин» под временем, как на макете; через час — красным.
        return Text(
          _formatAge(l10n, age),
          style: AppStyle.caption.copyWith(
            color: late ? AppColors.tintInk : AppColors.ink3,
          ),
          maxLines: 1,
        );
      },
    );
  }

  /// Крупная единица и одна за ней: «2 ч 05 мин», «3 д 4 ч». Точность до
  /// секунды здесь никому не нужна, а длинная строка занимает место соседних
  /// фактов.
  static String _formatAge(AppLocalizations l10n, Duration age) {
    if (age.inDays >= 1) {
      return l10n.ageDays(age.inDays, age.inHours % 24);
    }
    if (age.inHours >= 1) {
      return l10n.ageHours(age.inHours, age.inMinutes % 60);
    }
    return l10n.ageMinutes(age.inMinutes);
  }
}

/// One refused line waiting on a cashier: what it was, why, and the two ways
/// out — write it off, or leave it on the bill.
class _CancelDecisionRow extends StatelessWidget {
  const _CancelDecisionRow({required this.order, required this.item});

  final PosOrder order;
  final PosOrderItem item;

  String _reasonLabel(BuildContext context) =>
      cancelReasonLabel(l10nOf(context), item.cancelReason);

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final provider = context.read<OrderProvider>();
    final note = item.cancelNote;

    return GlassSurface(
      level: GlassLevel.strong,
      radius: AppRadius.inner,
      padding: const EdgeInsets.all(AppSpace.g5),
      // Stacked, not a row: this banner sits in the 280px money column, where
      // a row put the dish name, two buttons and an undo side by side and
      // squeezed the name down to one character per line.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: GlassGlyph(
                  GlassIcons.ban,
                  size: 18,
                  color: AppColors.tintInk,
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${item.quantity} × '
                      '${item.nameForLang(LanguageProvider.instance.lang)}',
                      style: AppStyle.label.copyWith(color: AppColors.tintInk),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      Money.format(item.totalPrice),
                      style: AppStyle.caption.copyWith(
                        color: AppColors.tintInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        l10n.refusedByWaiter,
                        '${l10n.reasonLabel}: ${_reasonLabel(context)}',
                        if (note != null && note.isNotEmpty) note,
                      ].join(' · '),
                      style: AppStyle.caption.copyWith(
                        color: AppColors.tintInk,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              GlassIconButton(
                icon: Icons.arrow_back,
                tooltip: l10n.rejectRequest,
                size: AppLayout.touchMin,
                iconSize: 18,
                level: GlassLevel.solid,
                blur: false,
                onPressed: () => _run(
                  context,
                  () => provider.rejectItemCancel(
                    orderId: order.id,
                    itemId: item.id,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          Row(
            children: [
              Expanded(
                child: GlassPill(
                  label: l10n.keepCharge,
                  expand: true,
                  onPressed: () => _run(
                    context,
                    () => provider.settleItemCancel(
                      orderId: order.id,
                      itemId: item.id,
                      chargeGuest: true,
                    ),
                  ),
                  blur: false,
                  height: AppLayout.touchMin,
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: GlassPill(
                  label: l10n.writeOff,
                  expand: true,
                  onPressed: () => _run(
                    context,
                    () => provider.settleItemCancel(
                      orderId: order.id,
                      itemId: item.id,
                      chargeGuest: false,
                    ),
                  ),
                  tone: GlassPillTone.danger,
                  blur: false,
                  height: AppLayout.touchMin,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Имя на заказе: строка, которая открывает поле для ввода. Самого имени
/// здесь нет — оно стоит в шапке карточки, видное и когда её свернули, а
/// внизу осталось только действие: вписать или поправить. Напечатанное
/// дважды в одной карточке, имя читается как два разных гостя.
class _GuestName extends StatelessWidget {
  const _GuestName({required this.order});

  final PosOrder order;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final name = order.customerName?.trim() ?? '';
    final actions = OrderActions(context, order);

    // Закрытый счёт не переписывают: имя на нём — часть того, что уже
    // напечатано гостю. Править нечего — и строки нет, имя гость видит в
    // шапке.
    if (!actions.canEditGuestName) return const SizedBox.shrink();

    // Строка гостя из чека макета: значок, подпись действия, карандаш.
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.g2),
      child: GlassInfoRow(
        icon: Icons.person_outline,
        title: name.isEmpty ? l10n.orderAddGuestName : l10n.orderEditGuestName,
        editIcon: name.isEmpty ? Icons.add : Icons.edit_outlined,
        onTap: actions.editGuestName,
      ),
    );
  }
}

enum _RowTone { primary, selected, glass }

/// Кнопка в строке списка заказов: 48 px, таблетка. Красная — «Открыть и
/// принять», чёрная — следующий шаг, белая — всё остальное.
class _RowButton extends StatelessWidget {
  const _RowButton({
    super.key,
    required this.label,
    required this.width,
    required this.onPressed,
    this.icon,
    this.tone = _RowTone.glass,
  });

  final String label;
  final double width;
  final VoidCallback? onPressed;
  final IconData? icon;
  final _RowTone tone;

  @override
  Widget build(BuildContext context) {
    final fg = switch (tone) {
      _RowTone.primary => AppColors.onBrand,
      _RowTone.selected => AppColors.onSelected,
      _RowTone.glass => AppColors.ink,
    };
    final radius = BorderRadius.circular(AppRadius.pill);
    if (onPressed != null) return _body(fg, radius);
    // Кнопка, которую сейчас нажать нельзя, остаётся на месте — блёклой. И
    // касание гасит сама: иначе оно проваливалось в строку и раскрывало
    // карточку, будто кнопка сработала.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: Opacity(opacity: 0.45, child: _body(fg, radius)),
    );
  }

  Widget _body(Color fg, BorderRadius radius) {
    return SizedBox(
      width: width,
      height: AppLayout.control,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: switch (tone) {
            _RowTone.primary => AppShadow.primary,
            _RowTone.selected => AppShadow.selected,
            _RowTone.glass => AppShadow.inset,
          },
        ),
        child: Material(
          color: switch (tone) {
            _RowTone.primary => null,
            _RowTone.selected => AppColors.selected,
            _RowTone.glass => AppColors.solid,
          },
          type: tone == _RowTone.primary
              ? MaterialType.transparency
              : MaterialType.canvas,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: tone == _RowTone.primary
                ? BoxDecoration(
                    borderRadius: radius,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.brandTop, AppColors.brandBottom],
                    ),
                  )
                : null,
            child: InkWell(
              onTap: onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Center(
                  // Подпись ужимается целиком, а не теряет буквы и не
                  // переносит слово на вторую строку.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          GlassGlyph.of(icon!, size: 18, color: fg),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          maxLines: 1,
                          style: AppStyle.label.copyWith(
                            color: fg,
                            fontWeight: tone == _RowTone.glass
                                ? FontWeight.w700
                                : FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Кнопка строки, за которой ход доставки с деньгами.
///
/// Сам ход — в [DeliveryMoves], общий с панелью доставки. Здесь только то,
/// чем строка отличается от панели: под кнопкой в строке для отказа нет
/// места, поэтому при отказе список раскрывает карточку этого заказа, и
/// отказ стоит там, в панели доставки, под кнопкой ([OrderMoves]).
class _RowMove extends StatefulWidget {
  const _RowMove({
    super.key,
    required this.orderId,
    required this.label,
    required this.width,
    required this.tone,
    required this.allowed,
    required this.hint,
    required this.go,
  });

  /// Чей это ход: «занято» держится по заказу, а не по строке.
  final String orderId;
  final String label;
  final double width;
  final _RowTone tone;

  /// Есть ли у кассира право на этот ход. Без права кнопка остаётся на
  /// виду блёклой, как и в панели: исчезнувшая кнопка никому не говорит,
  /// что такое действие вообще есть.
  final bool allowed;
  final String hint;
  final Future<void> Function(BuildContext context, DeliveryRunner run) go;

  @override
  State<_RowMove> createState() => _RowMoveState();
}

class _RowMoveState extends State<_RowMove> {
  /// «Занято», когда выше строки ходы никто не ведёт (карточка вне списка).
  bool _ownBusy = false;

  Future<bool> _run(Future<void> Function() action) async {
    // Окно с вопросом могло пережить строку: список перестроился, пока
    // кассир читал.
    if (!mounted) return false;
    final messenger = ScaffoldMessenger.of(context);
    final moves = OrderMovesScope.read(context);
    final id = widget.orderId;
    // По этому заказу ход уже в пути — второй не уходит.
    if (moves != null ? !moves.begin(id) : _ownBusy) return false;
    if (moves == null) setState(() => _ownBusy = true);
    final error = await DeliveryMoves.attempt(
      context,
      action,
      // Сразу, до перечитывания списка. Отказ по деньгам не должен исчезать
      // сам: список раскрывает карточку этого заказа, и слова стоят там под
      // кнопкой, пока по заказу не сделают следующий ход.
      onRefused: (message) {
        if (moves != null) {
          moves.refuse(id, message);
          return;
        }
        // Карточка вне списка: раскрыть её некому — говорим полосой.
        messenger.showSnackBar(
          SnackBar(
            key: const ValueKey('order-row-move-error'),
            content: Text(message),
            backgroundColor: AppColors.tintInk,
            duration: const Duration(seconds: 8),
          ),
        );
      },
    );
    // «Занято» — до конца перечитывания.
    moves?.end(id);
    if (moves == null && mounted) setState(() => _ownBusy = false);
    return error == null;
  }

  @override
  Widget build(BuildContext context) {
    final busy =
        _ownBusy ||
        (OrderMovesScope.maybeOf(context)?.isBusy(widget.orderId) ?? false);
    final button = _RowButton(
      label: widget.label,
      width: widget.width,
      tone: widget.tone,
      icon: busy ? Icons.hourglass_empty : null,
      onPressed: widget.allowed && !busy
          ? () => widget.go(context, _run)
          : null,
    );
    return widget.allowed
        ? button
        : Tooltip(message: widget.hint, child: button);
  }
}

/// Стрелка в конце строки: строка открывается (или сворачивается) целиком,
/// стрелка только говорит об этом.
class _RowChevron extends StatelessWidget {
  const _RowChevron({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppLayout.touchMin,
      height: AppLayout.touchMin,
      child: Center(
        child: GlassGlyph.of(icon, size: 20, color: AppColors.ink2),
      ),
    );
  }
}

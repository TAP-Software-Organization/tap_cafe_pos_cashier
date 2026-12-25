import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:tap_console/config/api_config.dart';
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
import 'bill_picker_drawer.dart';
import '../utils/api_error_message.dart';
import 'confirm_dialog.dart';
import '../screens/order_edit_screen.dart';
import '../screens/table_time/table_time_billing.dart';
import 'delivery_stage.dart';
import 'order_courier_block.dart';
import 'order_delivery_panel.dart';
import 'order_line_editor.dart';
import 'order_service_picker.dart';
import 'order_money_dialog.dart';
import 'payment_drawer.dart';
import 'split_order_drawer.dart';
import 'void_payment_drawer.dart';
import '../providers/language_provider.dart';
import '../l10n/app_localizations.dart';
import '../utils/bill_discounts.dart';
import '../utils/cancel_reasons.dart';
import '../blocs/couriers/couriers_state.dart';
import 'dish_photo_placeholder.dart';
import '../utils/phone_input_formatter.dart';
import '../utils/photo_decode.dart';

/// A delivery drawn the courier-prepay way: its stage, and the runs the
/// couriers bloc holds. Null for every other order — and for a delivery from
/// a box that does not send `courierDue`, which is drawn as it always was.
typedef _DeliveryView = ({DeliveryStage stage, CouriersState couriers});

class _AddonRow {
  const _AddonRow(this.label, this.price);

  final String label;
  final double price;
}

class PosOrderCard extends StatelessWidget {
  const PosOrderCard({
    super.key,
    required this.order,
    this.expanded = true,
    this.onToggleExpanded,
    this.game,
  });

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
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _buildHeader(context, delivery),
          if (expanded) ...[
            const Divider(height: 1, color: AppColors.hair),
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
      height: 58,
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

  Widget _buildHeader(BuildContext context, _DeliveryView? delivery) {
    final strong = AppStyle.body.copyWith(
      color: AppColors.ink,
      fontWeight: FontWeight.w800,
    );
    final quiet = AppStyle.label.copyWith(
      color: AppColors.ink2,
      fontWeight: FontWeight.w600,
    );

    // The leading facts, joined by dividers rather than each carrying one, so
    // a takeaway order — which has no table — does not leave a dangling
    // separator behind. Каждый может потерять буквы, но не сломать строку:
    // ширину делят блок состояния, сумма и кнопка.
    final facts = <Widget>[
      if (order.tableName != null)
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.table_restaurant_outlined,
                size: 18,
                color: AppColors.ink2,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  order.tableName!,
                  style: strong,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      // Имя — рядом со столом, потому что отвечает на тот же вопрос: чей это
      // счёт. В шапке, а не только в раскрытой карточке: зал ищет «заказ
      // Мяхри» среди свёрнутых, и ради имени пришлось бы открывать каждый
      // (Расул, 19 дек 2026).
      if (_guestName != null)
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_outline, size: 18, color: AppColors.ink2),
              const SizedBox(width: 4),
              // Длинное имя теряет буквы, а не ломает строку.
              Flexible(
                child: Text(
                  _guestName!,
                  style: strong,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      Flexible(
        child: Text(
          _orderTypeLabel(context),
          // Без стола и без имени вид заказа — единственное, что его
          // называет: тогда он стоит первым и крупно.
          style: order.tableName == null && _guestName == null ? strong : quiet,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      // Приготовить к: «к 18:30» — к какому часу заказ должен быть готов.
      if (order.scheduledFor != null)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.schedule, size: 16, color: AppColors.accentBrand),
            const SizedBox(width: 4),
            Text(
              scheduledLabel(l10nOf(context), order.scheduledFor!),
              style: AppStyle.label.copyWith(color: AppColors.accentBrand),
            ),
          ],
        ),
    ];

    // Вторая строка: куда везти, кому звонить, когда заказ завели и сколько
    // он висит. Это факты другого рода: верхняя строка говорит, что это за
    // заказ, вторая — как у него дела. Не помещаются — переносятся, а не
    // обрезаются: номер телефона без цифр бессмыслен.
    final whenFacts = <Widget>[
      if (order.fullAddress != null)
        // The one fact that can lose letters without losing its meaning.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 15,
                color: AppColors.ink2,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  order.fullAddress!,
                  style: AppStyle.caption.copyWith(color: AppColors.ink2),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      // A dine-in order is a table you walk up to; a delivery or a bag over
      // the counter is a person on the phone, and the number lived only
      // inside the opened card — so chasing one order meant opening every
      // order.
      if (_isOffPremise && _customerPhone != null)
        _Fact(icon: Icons.call_outlined, label: _customerPhone!),
      if (_takenAt != null)
        _Fact(
          icon: Icons.schedule,
          label: _formatOrderDateTime(_takenAt!.toLocal()),
        ),
      // Только пока заказ живой: «висит четыре месяца» про закрытый счёт —
      // это не про работу зала, а про то, когда его завели.
      if (_takenAt != null && !order.isSettled) _OrderAge(since: _takenAt!),
      // А у закрытого — когда он закрылся. Время приёма без него говорит
      // половину: по карточке не понять, счёт вели десять минут или весь
      // вечер. Отменённый считается закрытым так же: чем именно он кончился,
      // уже сказано блоком слева.
      // Кто закрыл — рядом со временем, одной подписью: «Закрыл: Miyassar,
      // 19:12». У заказов, закрытых до этой записи, имени нет — тогда, как
      // и раньше, одно время.
      if (order.isSettled && order.settledAt != null)
        _Fact(
          icon: Icons.task_alt,
          label: order.closedAt != null && order.closedByName != null
              ? l10nOf(context).orderClosedBy(
                  order.closedByName!,
                  _formatOrderDateTime(order.closedAt!.toLocal()),
                )
              : l10nOf(context).orderSettledAt(
                  _formatOrderDateTime(order.settledAt!.toLocal()),
                ),
        ),
    ];

    final stage = _buildStageBadge(context, delivery);
    final narrow = GlassLayout.of(context).narrow;
    // «Открыть и принять» обещает кнопку «Принять» внутри, а она есть только
    // у того, кто создаёт заказы. Остальным — обычное «Открыть».
    final offersAccept =
        _waiting &&
        !expanded &&
        onToggleExpanded != null &&
        (context.watch<AuthProvider>().user?.canCreateOrders ?? false);

    final topRow = Row(
      children: [
        _buildStateBlock(context),
        const SizedBox(width: AppSpace.g5),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  // The facts take what is left after the badge and the
                  // chevron, instead of sharing the row with a Spacer.
                  Expanded(child: Row(children: _withDividers(facts))),
                  if (stage != null) ...[
                    const SizedBox(width: AppSpace.g3),
                    Flexible(child: stage),
                  ],
                ],
              ),
              if (whenFacts.isNotEmpty) ...[
                const SizedBox(height: 4),
                Wrap(
                  spacing: AppSpace.g5,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: whenFacts,
                ),
              ],
            ],
          ),
        ),
        // Сумма — пока карточка закрыта: в раскрытой она стоит крупно над
        // кнопками, и повторять её в шапке — второй счёт на той же карточке.
        if (!expanded) ...[
          const SizedBox(width: AppSpace.g5),
          Text(
            Money.format(order.total),
            style: AppStyle.sum.copyWith(
              color: order.orderStatus.toUpperCase() == 'CANCELLED'
                  ? AppColors.ink3
                  : AppColors.ink,
              decoration: order.orderStatus.toUpperCase() == 'CANCELLED'
                  ? TextDecoration.lineThrough
                  : null,
            ),
            maxLines: 1,
          ),
        ],
        if (onToggleExpanded != null) ...[
          const SizedBox(width: AppSpace.g5),
          _OpenHint(
            expanded: expanded,
            // На узком экране подписи нет: её место нужно фактам.
            label: expanded || narrow
                ? null
                : offersAccept
                ? l10nOf(context).ordersGlassOpenAndAccept
                : l10nOf(context).ordersGlassOpen,
            tooltip: expanded
                ? l10nOf(context).ordersGlassCollapse
                : l10nOf(context).ordersGlassOpen,
            strong: offersAccept,
          ),
        ],
      ],
    );

    // What is actually on the order, under the facts about it. Only while the
    // card is shut: opened, the lines themselves are right below with their
    // prices and their own pictures, and a strip repeating them is noise.
    //
    // A cashier scanning a list of shut cards is looking for an order by what
    // is in it — "the one with the two breakfasts" — and until now the only
    // way to find out was to open each one in turn.
    final dishes = _collapsedDishes(context);

    final header = Padding(
      padding: const EdgeInsets.all(AppSpace.g4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          topRow,
          // Комментарий — на свёрнутой карточке, а не только в развёрнутой.
          //
          // «Без лука», «позвонить за десять минут», «аллергия на орехи» —
          // это то, ради чего заказ открывали бы поодиночке. Строкой под
          // фактами и в кавычках: так её не спутать с названием блюда.
          if (!expanded && _orderNote != null) ...[
            const SizedBox(height: 6),
            Text(
              '«${_orderNote!}»',
              style: AppStyle.caption.copyWith(
                color: AppColors.textBrand,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (!expanded && dishes.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s2),
            // Wrap, а не Row: в ряду все фишки были Flexible и делили ширину
            // поровну, так что «Гренки» оставляли пустое место, а «Батырма из
            // баклажанов» рядом обрывалась. Здесь каждая занимает свою ширину,
            // а лишние переходят на вторую строку.
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: dishes,
            ),
          ],
        ],
      ),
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
    final editable =
        (context.watch<AuthProvider>().user?.canCreateOrders ?? false) &&
        !order.isSettled;
    final money = service.isDiscount
        ? '−${Money.amount(service.total)}'
        : Money.amount(service.total);
    final color = service.isDiscount ? AppColors.textSuccess : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: editable ? () => _addService(context) : null,
        child: Row(
          children: [
            Expanded(
              child: Text(
                _serviceLabel(context, service),
                style: AppStyle.b2Regular.copyWith(
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            Text(
              '$money ${Money.currency}',
              style: AppStyle.b2Semibold.copyWith(color: color),
            ),
            if (editable) ...[
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right,
                size: 16,
                color: AppColors.textTertiary,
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

  /// Факты, разделённые чёрточками, а не каждый со своей: у заказа «с
  /// собой» нет стола, и чёрточка при нём повисала в пустоте.
  List<Widget> _withDividers(List<Widget> facts) => [
    for (var i = 0; i < facts.length; i++) ...[
      if (i > 0) ...[
        const SizedBox(width: AppSpace.g3),
        _headerDivider(),
        const SizedBox(width: AppSpace.g3),
      ],
      facts[i],
    ],
  ];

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

  /// Past this many the strip stops naming dishes and starts counting them:
  /// a row of twelve chips is as unreadable as no row at all.
  static const int _collapsedDishLimit = 6;

  /// The dishes named under the header while the card is shut.
  ///
  /// Cancelled lines are left out — the strip is for recognising the order,
  /// and a dish that came off is not in it any more.
  List<Widget> _collapsedDishes(BuildContext context) {
    final lang = LanguageProvider.instance.lang;
    final lines = [
      for (final item in order.items)
        if (item.status.toUpperCase() != 'CANCELLED') item,
    ];
    if (lines.isEmpty) return const [];

    final shown = lines.take(_collapsedDishLimit).toList();
    final hidden = lines.length - shown.length;

    return [
      for (final item in shown) _DishChip(item: item, lang: lang),
      if (hidden > 0)
        Text(
          '+$hidden',
          style: AppStyle.b4Medium.copyWith(color: AppColors.textTertiary),
        ),
    ];
  }

  /// The badge at the end of the header. A delivery drawn the new way says
  /// its stage — "Оплачено курьером · в пути", "Не доставлен · …" — because
  /// the order status alone no longer tells a paid order from an unpaid one.
  /// An order nobody has taken yet still says so first, and the stages where
  /// nothing has happened to the money keep the order's own status.
  ///
  /// Само состояние заказа теперь в блоке слева; здесь остаётся только
  /// стадия доставки — то, чего в слове «Готов» нет. Null, когда сказать
  /// сверх состояния нечего.
  Widget? _buildStageBadge(BuildContext context, _DeliveryView? delivery) {
    final stageBadge = delivery == null || _waiting
        ? null
        : deliveryStageBadge(
            l10nOf(context),
            delivery.stage,
            delivery.couriers.deliveryFor(order.id),
          );
    if (stageBadge == null) return null;
    return DsBadge(
      key: const ValueKey('delivery-stage-badge'),
      label: stageBadge.label,
      tone: stageBadge.tone,
      icon: stageBadge.icon,
      // The fail reason is what gets cut first; the panel has it in full.
      maxWidth: 300,
    );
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

    return Container(
      width: double.infinity,
      color: AppColors.backgroundErrorSoft,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 16, color: AppColors.textError),
          const SizedBox(width: AppSpace.s2),
          Expanded(
            child: Text(
              '${l10nOf(context).reasonLabel}: $reason',
              style: AppStyle.paraSm.copyWith(color: AppColors.textError),
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerDivider() => const Text(
    '·',
    style: TextStyle(
      color: AppColors.ink3,
      fontWeight: FontWeight.w800,
      fontSize: 15,
    ),
  );

  Widget _buildContent(BuildContext context, _DeliveryView? delivery) {
    return Container(
      padding: const EdgeInsets.all(20),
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
                    Padding(
                      // One dish per line, read top to bottom. No rules
                      // between them: the thumbnails already break the rows
                      // up, and a grid of lines on a card this dense reads as
                      // a spreadsheet.
                      padding: EdgeInsets.only(
                        bottom: i == group.items.length - 1 ? 0 : 14,
                      ),
                      child: _buildItemRow(context, group.items[i]),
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
            width: 280,
            padding: const EdgeInsets.only(left: AppSpace.s5),
            decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: AppColors.borderDefault)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10nOf(context).comment,
                  style: AppStyle.b2Medium.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
                Text(
                  order.note?.trim().isNotEmpty == true
                      ? order.note!
                      : l10nOf(context).nothingInComments,
                  style: AppStyle.b1Medium,
                ),
                // Имя на заказе. Гость за столиком представляется — «это для
                // Мяхри», — и зал ищет его по имени, а не по номеру стола:
                // на вынос и в зале с переставленной мебелью номер ничего не
                // говорит. Раньше имя показывалось, только если приехало с
                // сайта; теперь его можно вписать здесь.
                const SizedBox(height: 12),
                _GuestName(order: order),
                // A fixed gap, not a Spacer: without IntrinsicHeight the
                // column is min-sized and has no free space to hand out.
                const SizedBox(height: AppSpace.s5),
                // Outside the action block on purpose: a closed or cancelled
                // order has no buttons left, and what it came to is still the
                // first thing anyone asks about it.
                _buildMoneySummary(context, delivery),
                // Закрытый заказ: кнопок у него не осталось, а копию чека
                // гость просит и после оплаты.
                if (order.orderStatus.toUpperCase() == 'CLOSED' &&
                    (context.watch<AuthProvider>().user?.canCapturePayments ??
                        false)) ...[
                  const SizedBox(height: AppSpace.s4),
                  _reprintClosedButton(context),
                ],
                // Деньги на заказе есть — их можно снять: не та сумма, не тот
                // способ, не тот заказ. Закрытый заказ после этого снова в
                // работе.
                if (_canVoidPayment(context)) ...[
                  const SizedBox(height: AppSpace.s2),
                  DsButton(
                    key: const ValueKey('order-void-payment'),
                    label: l10nOf(context).voidPaymentTitle,
                    icon: Icons.undo,
                    expand: true,
                    onPressed: () => showVoidPayment(context, order: order),
                  ),
                ],
                if (_canShowActions(delivery)) ...[
                  const SizedBox(height: AppSpace.s4),
                  _buildActionButtons(context, delivery),
                ],
                // A delivered order has nothing left to press, only a line
                // saying who carried it and when.
                if (delivery?.stage == DeliveryStage.delivered)
                  OrderDeliveryPanel(
                    order: order,
                    stage: delivery!.stage,
                    couriers: delivery.couriers,
                  ),
                // Полный номер смены, мелко и один раз: на чеке и в шапке
                // карточки стоит короткий 1…100, а этот нужен, когда заказ
                // ищут в отчёте или сверяют с боксом.
                const SizedBox(height: AppSpace.s3),
                Text(
                  l10nOf(context).orderFullId(order.orderNumber),
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _canShowActions(_DeliveryView? delivery) {
    // Delivered and cancelled are history; every other stage is live, even
    // once the courier's money is in.
    if (delivery != null) return delivery.stage.isActive;
    final status = order.orderStatus.toUpperCase();
    if (status == 'CANCELLED') return false;
    // A paid order has nothing left to press — except a takeaway nobody has
    // handed over yet. At a counter the money comes while the food is still
    // being packed, so the bag crosses it after the bill is closed.
    if (status == 'CLOSED') return _awaitsHandover;
    return true;
  }

  bool get _awaitsHandover =>
      order.orderType.toUpperCase() == 'TAKEAWAY' && !order.handedOver;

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
              style: AppStyle.b2Regular.copyWith(
                color: AppColors.textSecondary,
              ),
              maxLines: labelLines,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          Text(
            '$value ${Money.currency}',
            style: AppStyle.b2Semibold.copyWith(color: color),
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
      onTap: () => showOrderMoneyDialog(context, order: order),
      borderRadius: BorderRadius.circular(AppRadius.r12),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s4),
        decoration: BoxDecoration(
          color: AppColors.soft,
          borderRadius: BorderRadius.circular(AppRadius.r12),
        ),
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
                  color: AppColors.textSuccess,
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
                    style: AppStyle.labelSm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      Money.format(order.total),
                      style: AppStyle.h3Semibold.copyWith(
                        color: AppColors.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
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
                color: AppColors.textSuccess,
              ),
              _moneyRow(
                context,
                l10n.paymentDue,
                Money.amount(order.amountDue),
                color: AppColors.textWarning,
              ),
            ],
            const SizedBox(height: AppSpace.s2),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  l10n.moneyDialogOpen,
                  style: AppStyle.b4Medium.copyWith(color: AppColors.ink2),
                ),
                const SizedBox(width: 2),
                const Icon(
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
          color: AppColors.textPrimary,
        ),
      ];
    }
    return [
      _moneyRow(
        context,
        l10n.paidByCourierRow,
        Money.amount(money.due),
        color: AppColors.textSuccess,
      ),
      if (money.fee > 0)
        _moneyRow(
          context,
          l10n.courierKeepsFeeRow,
          Money.amount(money.fee),
          color: AppColors.textTertiary,
          // A sentence, not a label: cut to one line it said nothing.
          labelLines: 2,
        ),
    ];
  }

  /// Дописать блюда в этот заказ.
  ///
  /// Гость передумал на полпути, курьер ещё не уехал, за столом попросили
  /// ещё чаю. Бокс берёт добавку в любой живой заказ — вплоть до уже
  /// отданного — и сам снимает с него «готов», если новое блюдо ещё не
  /// приготовлено.
  /// Открыть услуги заказа. Список, птички и само применение живут в панели;
  /// сюда возвращается только то, изменили ли набор, — чтобы обновить заказ
  /// на экране.
  Future<void> _addService(BuildContext context) async {
    final changed = await showOrderServicePicker(
      context,
      orderId: order.id,
      // Птички изначально стоят там, где услуга уже на заказе.
      applied: {
        for (final row in order.serviceCharges)
          if (row.serviceChargeId.isNotEmpty) row.serviceChargeId,
      },
      note: order.serviceNote,
      tableId: order.tableId,
    );
    if (!changed || !context.mounted) return;
    await context.read<OrderProvider>().fetchOrders();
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
  Widget _editButton(BuildContext context) => DsButton(
    key: const ValueKey('order-edit'),
    label: l10nOf(context).editOrder,
    icon: Icons.edit_outlined,
    expand: true,
    onPressed: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => OrderEditScreen(order: order),
      ),
    ),
  );

  Widget _buildActionButtons(BuildContext context, _DeliveryView? delivery) {
    if (delivery != null) return _buildDeliveryActions(context, delivery);

    final user = context.watch<AuthProvider>().user;
    final canPay = user?.canCapturePayments ?? false;
    final canCancel = user?.canCancelOrders ?? false;
    // Who carries it is a decision about this order, so it sits on the card
    // whether or not this person is the one who takes the money.
    final isDelivery = order.orderType.toUpperCase() == 'DELIVERY';
    final isSettled =
        order.orderStatus == 'CLOSED' || order.orderStatus == 'CANCELLED';
    // Nobody has answered this order yet — a delivery, a takeaway or a
    // booking's food arriving from the remote. Until someone does, its lines
    // belong to no one: the kitchen leaves unaccepted lines off the pass, so
    // the food sits in the database and nothing is cooked.
    final needsAnswer =
        (user?.canCreateOrders ?? false) && order.orderStatus == 'PENDING';

    // Handing the bag over is the counter's own move, and it outlives payment:
    // takeaway is paid for while the food is still being packed, so a closed
    // order is usually still waiting on the pass. Nothing here about a
    // cancelled order — it never reaches this block at all.
    final canHandOver =
        (user?.canCreateOrders ?? false) &&
        order.orderType.toUpperCase() == 'TAKEAWAY';

    // Пока заказ живой, в него можно дописать блюда: бокс принимает добавку
    // во всё, кроме закрытого и отменённого.
    final canAppend = (user?.canCreateOrders ?? false) && !isSettled;
    // Услугу ставит тот же, кто ведёт заказ. Отдельного права на скидку нет
    // намеренно: «Персонал — минус 20%» это решение зала, а не кассы.
    final canAddService = canAppend;

    if (!canPay &&
        !canCancel &&
        !isDelivery &&
        !canHandOver &&
        !needsAnswer &&
        !canAddService &&
        !canAppend) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Not before the kitchen has it: the server refuses the run, and a
        // button that answers with an error is worse than one that waits.
        // Above everything: an order nobody has taken is not a bill yet, and
        // every other action here assumes it is.
        if (needsAnswer) ...[
          DsButton.primary(
            label: l10nOf(context).accept,
            icon: Icons.check,
            expand: true,
            onPressed: () => _acceptOrder(context),
          ),
          const SizedBox(height: AppSpace.s2),
        ],
        if (isDelivery && !isSettled && order.readyForCourier)
          OrderCourierBlock(orderId: order.id),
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
        if (order.hasItemsAwaitingAcceptance) ...[
          _buildNewItemsBanner(context),
          const SizedBox(height: AppSpace.s2),
        ],
        if (canPay && !isSettled)
          // Closing is two moves: the bill prints, the guest checks it, then
          // they pay. Paying stays out of reach until the bill has been out,
          // so the order of events at the counter is the order on screen.
          // Stacked, not side by side: the two labels share a 280px column,
          // and half of it truncated the bill button to "Запросить …" — the
          // button that has to be pressed first.
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DsButton(
                // A printed bill is not the end of it: a table that split the
                // bill asks for the rest next, and a guest who ordered again
                // needs a second paper. Only the wording changes.
                label: !order.billRequested
                    ? l10nOf(context).requestBill
                    : order.hasUnbilledItems
                    ? l10nOf(context).billRest
                    : l10nOf(context).billAgain,
                icon: order.billRequested && !order.hasUnbilledItems
                    ? Icons.check
                    : Icons.receipt_long,
                expand: true,
                onPressed: () => _requestBill(context),
              ),
              const SizedBox(height: AppSpace.s2),
              // Чёрная, а не красная: красное в карточке — только «Принять»,
              // то, без чего заказ не начнётся. Условие прежнее.
              GlassPill(
                key: const ValueKey('order-pay'),
                label: l10nOf(context).payOrder,
                icon: Icons.payments_outlined,
                tone: GlassPillTone.selected,
                expand: true,
                blur: false,
                onPressed: order.billRequested
                    ? () => _payOrder(context)
                    : null,
              ),
            ],
          ),
        // The bag across the counter. Takeaway only: a plate in the hall is
        // the waiter's to serve and a delivery is the courier's. Sits under
        // bill and pay because that is the order of events at a counter.
        if (canHandOver) ...[
          if (canPay && !isSettled) const SizedBox(height: AppSpace.s2),
          DsButton(
            label: order.handedOver
                ? l10nOf(context).orderHandedOver
                : l10nOf(context).handOverOrder,
            icon: order.handedOver ? Icons.check : Icons.shopping_bag_outlined,
            expand: true,
            onPressed: order.handedOver ? null : () => _handOver(context),
          ),
        ],
        // Блюда, адрес, телефон, комментарий, тип, услуга, пересадка — всё
        // это за одной кнопкой, на экране самого заказа.
        if (canAppend) ...[
          if (canPay || canHandOver) const SizedBox(height: AppSpace.s2),
          _editButton(context),
        ],
        // Поверх заказа ушедших гостей заказали новые: их часть выносится в
        // свой заказ. Не для доставки и не когда деньги уже взяты — бокс
        // такое не делит.
        if (canAppend && _canSplit) ...[
          const SizedBox(height: AppSpace.s2),
          DsButton(
            key: const ValueKey('order-split'),
            label: l10nOf(context).splitOrder,
            icon: Icons.call_split,
            expand: true,
            onPressed: () => showSplitOrder(context, order: order),
          ),
        ],
        if ((canPay || canHandOver) && canCancel)
          const SizedBox(height: AppSpace.s2),
        if (canCancel)
          DsButton(
            label: l10nOf(context).cancelOrder,
            variant: DsButtonVariant.danger,
            expand: true,
            onPressed: () => _cancelOrder(context),
          ),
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
  Widget _buildDeliveryActions(BuildContext context, _DeliveryView delivery) {
    final l10n = l10nOf(context);
    final user = context.watch<AuthProvider>().user;
    final canPay = user?.canCapturePayments ?? false;
    final canCancel = user?.canCancelOrders ?? false;
    final needsAnswer =
        (user?.canCreateOrders ?? false) && order.orderStatus == 'PENDING';
    final stage = delivery.stage;
    final run = delivery.couriers.deliveryFor(order.id)?.status;
    final beforeTheRoad =
        (run == null || run.isBeforeTheRoad) &&
        order.orderStatus.toUpperCase() != 'OUT_FOR_DELIVERY';

    // Not before the order is accepted: the box refuses a courier for food
    // nobody is cooking, and an accepted order is the kitchen's a moment
    // later (see [PosOrder.readyForCourier]). Once money or a failed run is
    // in the picture the panel is there regardless.
    final showsPanel =
        order.readyForCourier || stage != DeliveryStage.noCourier;

    final otherPayment =
        canPay &&
        ((!order.isCardPayment &&
                const {
                  DeliveryStage.noCourier,
                  DeliveryStage.cooking,
                  DeliveryStage.courierToPay,
                  DeliveryStage.takenUnpaid,
                }.contains(stage)) ||
            // The card at the door did not work and the guest paid another
            // way.
            stage == DeliveryStage.deliveredAwaitingCard);

    // The box refuses to cancel a delivery with money on it: once anything
    // is paid, the only way out is "Еда вернулась", which gives it back
    // first. Nor once the courier is on the road.
    final cancellable =
        canCancel &&
        order.amountPaid <= 0.005 &&
        beforeTheRoad &&
        (const {
              DeliveryStage.noCourier,
              DeliveryStage.cooking,
              DeliveryStage.courierToPay,
            }.contains(stage) ||
            (stage == DeliveryStage.paidOnline && beforeTheRoad));

    // «Клиент не взял заказ» for a courier without the app. Only the app could
    // mark a run failed, so once the courier had paid — or left — the till
    // had no way out: no cancel, and "Еда вернулась" waits for a failure that
    // never comes. Who may give a courier their money back may say this.
    // Not for a card paid online: that money is the guest's, not the drawer's.
    final notTaken =
        canPay &&
        const {
          DeliveryStage.paidWaiting,
          DeliveryStage.paidOnTheWay,
          DeliveryStage.takenUnpaid,
        }.contains(stage);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (needsAnswer) ...[
          DsButton.primary(
            label: l10n.accept,
            icon: Icons.check,
            expand: true,
            onPressed: () => _acceptOrder(context),
          ),
          const SizedBox(height: AppSpace.s2),
        ],
        if (showsPanel)
          OrderDeliveryPanel(
            order: order,
            stage: stage,
            couriers: delivery.couriers,
          ),
        if (order.hasItemsAwaitingCancelDecision) ...[
          for (final item in order.itemsAwaitingCancelDecision)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s2),
              child: _CancelDecisionRow(order: order, item: item),
            ),
        ],
        if (order.hasItemsAwaitingAcceptance) ...[
          _buildNewItemsBanner(context),
          const SizedBox(height: AppSpace.s2),
        ],
        // The bill travels in the bag, so it stays.
        if (canPay)
          DsButton(
            label: !order.billRequested
                ? l10n.requestBill
                : order.hasUnbilledItems
                ? l10n.billRest
                : l10n.billAgain,
            icon: order.billRequested && !order.hasUnbilledItems
                ? Icons.check
                : Icons.receipt_long,
            expand: true,
            onPressed: () => _requestBill(context),
          ),
        if (otherPayment) ...[
          const SizedBox(height: AppSpace.s2),
          DsButton(
            key: const ValueKey('delivery-other-payment'),
            label: l10n.otherPayment,
            variant: DsButtonVariant.ghost,
            size: DsButtonSize.sm,
            expand: true,
            onPressed: () => _payOrder(context),
          ),
        ],
        if ((user?.canCreateOrders ?? false) &&
            order.orderStatus != 'CLOSED' &&
            order.orderStatus != 'CANCELLED') ...[
          const SizedBox(height: AppSpace.s2),
          _editButton(context),
        ],
        if (cancellable) ...[
          const SizedBox(height: AppSpace.s2),
          DsButton(
            label: l10n.cancelOrder,
            variant: DsButtonVariant.danger,
            expand: true,
            onPressed: () => _cancelOrder(context),
          ),
        ],
        if (notTaken) ...[
          const SizedBox(height: AppSpace.s2),
          DsButton(
            key: const ValueKey('delivery-not-taken'),
            label: l10n.cancelReasonClientNoShow,
            icon: Icons.person_off_outlined,
            variant: DsButtonVariant.danger,
            expand: true,
            onPressed: () => _deliveryNotTaken(context),
          ),
        ],
      ],
    );
  }

  /// The guest did not take the delivery, said at the till. The box pays the
  /// courier back what they handed over, marks the run failed and cancels the
  /// order with «Клиент не взял заказ».
  Future<void> _deliveryNotTaken(BuildContext context) async {
    final l10n = l10nOfRead(context);
    final orders = context.read<OrderProvider>();
    final paid = DeliveryMoney.of(order).paidByCourier;
    final ok = await showConfirmDialog(
      context: context,
      title: l10n.notTakenConfirmTitle,
      message: paid > 0.005
          ? l10n.notTakenConfirmBodyPaid(Money.format(paid))
          : l10n.notTakenConfirmBody,
      cancelLabel: l10n.cancel,
      confirmLabel: l10n.cancelOrderAction,
      confirmIsDestructive: true,
    );
    if (ok != true || !context.mounted) return;
    try {
      await orders.courierReturned(order.id, notTaken: true);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.orderCancelled('#${order.publicNumber}')),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.textError,
        ),
      );
    }
  }

  /// Guest-added lines waiting for someone to accept them and send them to
  /// the kitchen.
  Widget _buildNewItemsBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: AppColors.backgroundWarningSoft,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        border: Border.all(color: AppColors.warning200),
      ),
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
              const Icon(
                Icons.room_service_outlined,
                size: 18,
                color: AppColors.textWarning,
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: Text(
                  l10nOf(context).newItemsFromGuest(
                    order.itemsAwaitingAcceptance.fold(
                      0,
                      (sum, item) => sum + item.quantity,
                    ),
                  ),
                  style: AppStyle.labelSm.copyWith(
                    color: AppColors.textWarning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          DsButton.primary(
            label: l10nOf(context).acceptNewItems,
            size: DsButtonSize.sm,
            expand: true,
            onPressed: () => _acceptPendingItems(context),
          ),
        ],
      ),
    );
  }

  Future<void> _acceptOrder(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<OrderProvider>();
    try {
      await provider.acceptOrder(order.id);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _handOver(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<OrderProvider>();
    try {
      await provider.markOrderServed(order.id);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _acceptPendingItems(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<OrderProvider>();
    try {
      await provider.acceptPendingItems(order.id);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  /// Asks what goes on the paper before printing it.
  ///
  /// It used to print the whole order on the spot. A table splitting the bill
  /// had no way to ask for half of it, and the cashier's only recourse was to
  /// print everything and do the arithmetic by hand at the table.
  /// The bill, after a word about anything still in the kitchen.
  ///
  /// A guest handed a bill for food that has not arrived asks about it, and
  /// the cashier finds out from them rather than from the screen. The count
  /// is of dishes nobody has carried out yet — refused ones do not count,
  /// they are not being charged for.
  Future<void> _requestBill(BuildContext context) async {
    final waiting = order.items
        .where((item) => !item.served && !item.isCancelled && item.billed)
        .length;

    if (waiting > 0) {
      // Read, not watch: this runs from a button's onPressed, and listening
      // from outside the tree is an error the framework refuses outright.
      final l10n = l10nOfRead(context);
      final goOn = await showConfirmDialog(
        context: context,
        title: l10n.billNotAllServedTitle,
        message: l10n.billNotAllServedBody(waiting),
        // Both labels, because the shared dialog falls back to English
        // literals when they are not given.
        cancelLabel: l10n.cancel,
        confirmLabel: l10n.billPrintAnyway,
      );
      if (goOn != true) return;
    }
    if (!context.mounted) return;
    await showBillPicker(context, order: order);
  }

  /// Делить есть что: заказ принят, денег на нём нет, и живых блюд больше
  /// одного — иначе в старом заказе не останется ничего.
  bool get _canSplit {
    if (order.orderType.toUpperCase() == 'DELIVERY') return false;
    final status = order.orderStatus.toUpperCase();
    if (status == 'PENDING' || status == 'CLOSED' || status == 'CANCELLED') {
      return false;
    }
    if (order.amountPaid > 0.005) return false;
    final units = order.items
        .where((i) => !i.isCancelled)
        .fold<int>(0, (sum, i) => sum + i.quantity);
    return units > 1;
  }

  /// Отменить оплату может тот, кому бокс это разрешает (payments.void).
  /// Не у доставки: там деньги курьера, у них свой путь назад.
  bool _canVoidPayment(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null || !user.hasPermission(AppPermissions.paymentsVoid)) {
      return false;
    }
    if (order.orderType.toUpperCase() == 'DELIVERY') return false;
    if (order.orderStatus.toUpperCase() == 'CANCELLED') return false;
    return order.amountPaid > 0.005;
  }

  Widget _reprintClosedButton(BuildContext context) => DsButton(
    key: const ValueKey('order-reprint-closed'),
    label: l10nOf(context).printReceipt,
    icon: Icons.print_outlined,
    expand: true,
    onPressed: () => _reprintClosed(context),
  );

  /// Копия чека закрытого заказа. Бокс печатает её и ничего в заказе не
  /// меняет. Бокс старой версии отвечает «already closed» — тогда кассиру
  /// говорят, что дело в боксе.
  Future<void> _reprintClosed(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<OrderProvider>();
    final l10n = l10nOfRead(context);
    try {
      await provider.requestBill(order.id);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.receiptSentToPrinter)),
      );
    } catch (e) {
      final message = apiErrorMessage(e);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            message.toLowerCase().contains('closed')
                ? l10n.updateBoxToReprintClosed
                : message,
          ),
        ),
      );
    }
  }

  Future<void> _payOrder(BuildContext context) async {
    await showPaymentDrawer(context, order: order);
  }

  Future<void> _cancelOrder(BuildContext context) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _CancelOrderDialog(
        orderNumber: order.publicNumber,
        isDelivery: order.orderType.toUpperCase() == 'DELIVERY',
      ),
    );

    if (reason == null || !context.mounted) return;

    try {
      await context.read<OrderProvider>().cancelOrder(order.id, reason: reason);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10nOfRead(context).orderCancelled('#${order.publicNumber}'),
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      if (isStillPlaying('$error')) {
        await showStillPlaying(
          context,
          orderId: order.id,
          message: apiErrorMessage(error),
        );
        return;
      }
      // Бокс объясняет отказ сам — «заказ на кухне дольше 5 мин, отменить
      // может только администратор». Показываем его слова без обёртки.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(apiErrorMessage(error)),
          backgroundColor: AppColors.textError,
        ),
      );
    }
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
        DsPill(
          label: item.billed ? l10n.stillCharged : l10n.cancelledLabel,
          tone: item.billed ? DsTone.warning : DsTone.neutral,
        )
      else if (item.awaitsCancelDecision)
        DsPill(label: l10n.refusedDish, tone: DsTone.error)
      else if (item.served)
        DsPill(
          label: l10n.statusServed,
          tone: DsTone.success,
          icon: Icons.check,
        ),
      // Says which of these the kitchen does not have yet, so the banner
      // above has something to point at.
      if (item.awaitsAcceptance)
        DsPill(label: l10n.awaitingAcceptance, tone: DsTone.warning),
      // Официант убрал блюдо — оно уже не в счёте. «Взять с гостя» за уже
      // приготовленное — явное действие кассира, не по умолчанию; и обратно.
      if (!order.isSettled && item.removedByWaiter)
        DsButton(
          label: l10n.chargeGuestAnyway,
          size: DsButtonSize.sm,
          onPressed: () => _settleWaiterRemoval(context, item, true),
        )
      else if (!order.isSettled && item.chargedAfterWaiterRemoval)
        DsButton(
          label: l10n.dontCharge,
          size: DsButtonSize.sm,
          onPressed: () => _settleWaiterRemoval(context, item, false),
        ),
    ];

    // Changing a line opens by tapping the line itself. The row carried an
    // "Изменить" button on every editable dish, which put a control on most
    // rows of a card that is already dense, to say what the row's own tap
    // could.
    final canEdit = _linesAreEditable && item.isEditable;
    final variantLabel = item.variantForLang(LanguageProvider.instance.lang);

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ItemThumb(
          quantity: item.quantity,
          imageUrl: item.imageUrl,
          dimmed: faded,
        ),
        const SizedBox(width: AppSpace.s3),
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
                      style: AppStyle.labelSm.copyWith(
                        color: faded
                            ? AppColors.textTertiary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        decoration: struck ? TextDecoration.lineThrough : null,
                        decorationColor: AppColors.textTertiary,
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
                      style: AppStyle.b2Medium.copyWith(
                        color: AppColors.textTertiary,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: AppColors.textTertiary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    Money.format(
                      showsOffer ? item.discountedTotal : item.totalPrice,
                    ),
                    style: AppStyle.b2Semibold.copyWith(
                      color: faded ? AppColors.textTertiary : AppColors.ink,
                      decoration: struck ? TextDecoration.lineThrough : null,
                      decorationColor: AppColors.textTertiary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              // Straight under the dish, in the space the price used to take.
              // As sibling bubbles in the old wrap they floated between two
              // dishes and read as belonging to whichever you looked at first.
              // The portion first, then what was added to it. A portion is
              // not an extra — it is which of the dish was ordered — so it
              // carries the brand tint and leads the row. A line that only
              // said "Кофе" left the kitchen and the cashier to work out
              // from the price which size it was, and two sizes of two
              // dishes can come to the same money.
              if (addons.isNotEmpty || variantLabel != null) ...[
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (variantLabel != null) _VariantChip(label: variantLabel),
                    for (final addon in addons) _AddonChip(addon: addon),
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
      borderRadius: BorderRadius.circular(AppRadius.r10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: row,
      ),
    );
  }
}

/// The dish thumbnail with how many were ordered sitting on its corner.
///
/// The picture is the one the line was ordered with, which the backend
/// carries on the line itself. A dish with no photo — and a photo that will
/// not load — falls back to the plate, so the corner count never moves.
class _ItemThumb extends StatelessWidget {
  const _ItemThumb({
    required this.quantity,
    this.imageUrl,
    this.dimmed = false,
  });

  final int quantity;
  final String? imageUrl;
  final bool dimmed;

  static const _fallback = Center(child: ZakazetMark(size: 22));

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;

    return Opacity(
      opacity: dimmed ? 0.5 : 1,
      child: SizedBox(
        height: 52,
        width: 52,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              height: 52,
              width: 52,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.r12),
                color: AppColors.backgroundDefault,
              ),
              child: url == null || url.isEmpty
                  ? _fallback
                  : CachedNetworkImage(
                      imageUrl: '${ApiConfig.baseUrl}$url',
                      memCacheWidth: photoDecodeWidth(context, 52),
                      fit: BoxFit.cover,
                      placeholder: (_, _) => _fallback,
                      errorWidget: (_, _, _) => _fallback,
                    ),
            ),
            Positioned(
              top: -6,
              left: -6,
              child: Container(
                height: 24,
                width: 24,
                decoration: BoxDecoration(
                  color: AppColors.selected,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Center(
                  child: Text(
                    '$quantity',
                    style: AppStyle.b4Semibold.copyWith(
                      color: AppColors.textOnBrand,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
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
      padding: EdgeInsets.only(top: isFirst ? 0 : 18, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            at == null ? title : l10n.roundAtLabel(title, _clock(at)),
            style: AppStyle.b3Semibold.copyWith(
              color: AppColors.textTertiary,
              letterSpacing: 12 * 0.06,
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          const Expanded(
            child: Divider(height: 1, color: AppColors.borderDefault),
          ),
          const SizedBox(width: AppSpace.s3),
          Text(
            Money.format(sum),
            style: AppStyle.b3Medium.copyWith(color: AppColors.textTertiary),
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
            style: AppStyle.b4Medium.copyWith(color: AppColors.textError),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (note != null && note.isNotEmpty)
            Text(
              note,
              textAlign: TextAlign.right,
              style: AppStyle.b4Regular.copyWith(color: AppColors.textTertiary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}

/// One extra or combo pick, shown under the dish it belongs to.
/// Один факт второй строки: значок и подпись.
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, this.tone});

  final IconData icon;
  final String label;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final color = tone ?? AppColors.textTertiary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        // Теряет буквы, а не ломает строку: в узком списке факт длиннее
        // самой строки («Закрыл: …, 19:12 20 / 12 / 2026»).
        Flexible(
          child: Text(
            label,
            style: AppStyle.caption.copyWith(color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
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
        return _Fact(
          icon: Icons.hourglass_bottom,
          label: l10n.orderWaiting(_formatAge(l10n, age)),
          tone: late ? AppColors.textError : null,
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

/// A dish named under the header of a shut card: its picture, what it is,
/// which portion, and how many.
class _DishChip extends StatelessWidget {
  const _DishChip({required this.item, required this.lang});

  final PosOrderItem item;
  final String lang;

  static const _fallback = Center(child: ZakazetMark(size: 12));

  @override
  Widget build(BuildContext context) {
    final url = item.imageUrl;
    final variant = item.variantForLang(lang);
    final name = item.nameForLang(lang);

    return Container(
      padding: const EdgeInsets.fromLTRB(3, 3, 8, 3),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 24,
            width: 24,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.r6),
              color: AppColors.backgroundDefault,
            ),
            child: url == null || url.isEmpty
                ? _fallback
                : CachedNetworkImage(
                    imageUrl: '${ApiConfig.baseUrl}$url',
                    memCacheWidth: photoDecodeWidth(context, 24),
                    fit: BoxFit.cover,
                    placeholder: (_, _) => _fallback,
                    errorWidget: (_, _, _) => _fallback,
                  ),
          ),
          const SizedBox(width: 6),
          // Потолок на одну фишку, а не на её долю ряда: название блюда
          // длиной в полкарточки — редкость, и обрывать стоит только его.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Text(
              variant == null ? name : '$name · $variant',
              style: AppStyle.b4Medium.copyWith(color: AppColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (item.quantity > 1) ...[
            const SizedBox(width: 4),
            Text(
              '×${item.quantity}',
              style: AppStyle.b4Regular.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}

/// Which portion of the dish was ordered. Shaped like an extra's chip and
/// coloured unlike one, because it is not an addition to the dish — it is
/// which of the dish this line is.
class _VariantChip extends StatelessWidget {
  const _VariantChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.soft2,
        borderRadius: BorderRadius.circular(AppRadius.r6),
      ),
      child: Text(
        label,
        style: AppStyle.b4Medium.copyWith(color: AppColors.ink),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _AddonChip extends StatelessWidget {
  const _AddonChip({required this.addon});

  final _AddonRow addon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(AppRadius.r6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              addon.label,
              style: AppStyle.b4Medium.copyWith(color: AppColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (addon.price > 0) ...[
            const SizedBox(width: 4),
            Text(
              Money.addition(addon.price),
              style: AppStyle.b4Regular.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}

class _CancelOrderDialog extends StatefulWidget {
  const _CancelOrderDialog({
    required this.orderNumber,
    this.isDelivery = false,
  });

  final int orderNumber;

  /// Доставка получает свой готовый ответ первым: «клиент не взял заказ» —
  /// не ответил на звонок или отказался у двери. Это самая частая причина
  /// отмены доставки, и в зале она бессмысленна.
  final bool isDelivery;

  @override
  State<_CancelOrderDialog> createState() => _CancelOrderDialogState();
}

class _CancelOrderDialogState extends State<_CancelOrderDialog> {
  late final TextEditingController _reasonController;

  /// Why an order came off is the only record of what happened: it is kept
  /// on the order and printed on the kitchen's cancel ticket. Cancelling
  /// with nothing written was accepted here and refused by the server, so
  /// what a cashier got for it was a validation error in a red bar.
  bool get _hasReason => _reasonController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _reasonController = TextEditingController();
  }

  /// The six the rest of the till already uses for a refused line, so the
  /// same words mean the same thing wherever they are read. Tapping one
  /// writes it into the box, which stays editable — "Другое" is a prompt to
  /// type, not an answer. A delivery gets one more, first in the row:
  /// «Клиент не взял заказ».
  List<String> _presets(AppLocalizations l10n) => [
    if (widget.isDelivery) l10n.cancelReasonClientNoShow,
    l10n.cancelReasonGuestChangedMind,
    l10n.cancelReasonTooSlow,
    l10n.cancelReasonWrongItem,
    l10n.cancelReasonQuality,
    l10n.cancelReasonOutOfStock,
  ];

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      backgroundColor: AppColors.backgroundTertiary,
      content: SizedBox(
        // Wider than the two buttons it used to hold: the standard reasons
        // are chips now, and "Закончились продукты" does not fit a dialog
        // built for a yes and a no.
        width: 420,
        // The five standard reasons stand a chip to a line, which is what a
        // finger wants and what a short window cannot always hold: the
        // Windows till opens at 710 pixels tall. Scrolls rather than
        // overflows, so the Yes is always reachable.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: 72,
                width: 72,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.backgroundErrorSoft,
                  borderRadius: BorderRadius.circular(100),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.close_rounded,
                  size: 48,
                  color: AppColors.textError,
                ),
              ),
              Text(
                l10nOf(context).cancelOrderTitle,
                style: AppStyle.h4Semibold,
              ),
              const SizedBox(height: 2),
              Text(
                l10nOf(context).cancelOrderConfirm('#${widget.orderNumber}'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              // Tapping beats typing at a till: a touch keyboard over a dialog
              // mid-service is how "потом впишу" becomes an empty reason.
              Wrap(
                spacing: AppSpace.s2,
                runSpacing: AppSpace.s2,
                alignment: WrapAlignment.center,
                children: [
                  for (final preset in _presets(l10nOf(context)))
                    DsChoiceChip(
                      label: preset,
                      selected: _reasonController.text.trim() == preset,
                      onTap: () => setState(() {
                        _reasonController.text = preset;
                        _reasonController.selection = TextSelection.collapsed(
                          offset: preset.length,
                        );
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _reasonController,
                maxLines: 2,
                maxLength: 250,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: l10nOf(context).reasonLabel,
                  hintStyle: AppStyle.b2Medium.copyWith(
                    color: AppColors.textDisabled,
                  ),
                  filled: true,
                  fillColor: AppColors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DsButton(
                      label: l10nOf(context).no,
                      expand: true,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s2),
                  Expanded(
                    child: DsButton(
                      label: l10nOf(context).yes,
                      variant: DsButtonVariant.danger,
                      expand: true,
                      // Nothing written, nothing to press. The server refuses
                      // it anyway; saying so here costs a disabled button
                      // instead of a failed request and a red bar.
                      onPressed: _hasReason
                          ? () => Navigator.of(
                              context,
                            ).pop(_reasonController.text.trim())
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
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

    return Container(
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: AppColors.backgroundErrorSoft,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        border: Border.all(color: AppColors.error200),
      ),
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
              const Icon(
                Icons.remove_circle_outline,
                size: 18,
                color: AppColors.textError,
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
                      style: AppStyle.labelSm.copyWith(
                        color: AppColors.textError,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      Money.format(item.totalPrice),
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textError,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        l10n.refusedByWaiter,
                        '${l10n.reasonLabel}: ${_reasonLabel(context)}',
                        if (note != null && note.isNotEmpty) note,
                      ].join(' · '),
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textError,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              DsIconButton(
                icon: Icons.undo,
                tooltip: l10n.rejectRequest,
                size: 32,
                iconSize: 16,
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
                child: DsButton(
                  label: l10n.keepCharge,
                  size: DsButtonSize.sm,
                  expand: true,
                  onPressed: () => _run(
                    context,
                    () => provider.settleItemCancel(
                      orderId: order.id,
                      itemId: item.id,
                      chargeGuest: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: DsButton(
                  label: l10n.writeOff,
                  variant: DsButtonVariant.danger,
                  size: DsButtonSize.sm,
                  expand: true,
                  onPressed: () => _run(
                    context,
                    () => provider.settleItemCancel(
                      orderId: order.id,
                      itemId: item.id,
                      chargeGuest: false,
                    ),
                  ),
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
    final closed = const {
      'CLOSED',
      'CANCELLED',
    }.contains(order.orderStatus.toUpperCase());

    // Закрытый счёт не переписывают: имя на нём — часть того, что уже
    // напечатано гостю. Править нечего — и строки нет, имя гость видит в
    // шапке.
    if (closed) return const SizedBox.shrink();

    return InkWell(
      onTap: () => _edit(context, l10n),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name.isEmpty ? l10n.orderAddGuestName : l10n.orderEditGuestName,
              style: AppStyle.b2Medium.copyWith(color: AppColors.textTertiary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Icon(
            name.isEmpty ? Icons.add : Icons.edit_outlined,
            size: 16,
            color: AppColors.textTertiary,
          ),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, AppLocalizations l10n) async {
    final orders = context.read<OrderProvider>();
    final typed = await showDialog<String>(
      context: context,
      builder: (_) => _GuestNameDialog(initial: order.customerName ?? ''),
    );
    if (typed == null) return;
    await orders.updateOrderDetails(
      orderId: order.id,
      // Пустая строка стирает имя: бокс отличает её от «не присылали».
      customerName: typed,
    );
  }
}

class _GuestNameDialog extends StatefulWidget {
  const _GuestNameDialog({required this.initial});

  final String initial;

  @override
  State<_GuestNameDialog> createState() => _GuestNameDialogState();
}

class _GuestNameDialogState extends State<_GuestNameDialog> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return AlertDialog(
      backgroundColor: AppColors.white,
      title: Text(l10n.orderGuestName, style: AppStyle.h4Semibold),
      content: SizedBox(
        width: 360,
        child: DsField(
          label: l10n.orderGuestName,
          controller: _name,
          // Пятьдесят знаков хранит бокс, и обрезать имя молча на сохранении
          // хуже, чем не дать дописать.
          maxLength: 50,
          onChanged: (_) => setState(() {}),
        ),
      ),
      actions: [
        DsButton(label: l10n.cancel, onPressed: () => Navigator.pop(context)),
        DsButton.primary(
          label: l10n.save,
          onPressed: () => Navigator.pop(context, _name.text.trim()),
        ),
      ],
    );
  }
}

/// Правый край шапки карточки в списке: что будет, если нажать строку.
///
/// Не кнопка — нажимается вся шапка, — а подсказка в форме кнопки: «Открыть»
/// у свёрнутой, стрелка вверх у раскрытой. У заказа, который ждёт приёма,
/// она чёрная и говорит «Открыть и принять»: принимают его внутри.
class _OpenHint extends StatelessWidget {
  const _OpenHint({
    required this.expanded,
    required this.tooltip,
    this.label,
    this.strong = false,
  });

  final bool expanded;
  final String tooltip;
  final String? label;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final fg = strong ? AppColors.onSelected : AppColors.ink;
    return Semantics(
      label: label == null ? tooltip : null,
      child: Container(
        height: AppLayout.touchMin,
        constraints: const BoxConstraints(minWidth: AppLayout.touchMin),
        padding: EdgeInsets.symmetric(horizontal: label == null ? 0 : 14),
        decoration: BoxDecoration(
          color: strong ? AppColors.selected : AppColors.solid,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: strong ? null : Border.all(color: AppColors.hair),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (label != null) ...[
              Text(
                label!,
                style: AppStyle.label.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
              ),
              const SizedBox(width: 4),
            ],
            Icon(
              expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              size: 22,
              color: fg,
            ),
          ],
        ),
      ),
    );
  }
}

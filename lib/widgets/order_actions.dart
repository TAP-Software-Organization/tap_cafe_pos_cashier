import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../blocs/couriers/couriers_state.dart';
import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../screens/order_edit_screen.dart';
import '../screens/table_time/table_time_billing.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'bill_picker_drawer.dart';
import 'confirm_dialog.dart';
import 'delivery_stage.dart';
import 'ds/ds.dart';
import 'move_order_drawer.dart';
import 'order_delivery_panel.dart';
import 'order_money_dialog.dart';
import 'order_service_picker.dart';
import 'orders_glass_dialog.dart';
import 'payment_drawer.dart';
import 'split_order_drawer.dart';
import 'void_payment_drawer.dart';

/// Следующий ход доставки — то, что стоит главной кнопкой в строке списка и
/// в панели доставки.
enum DeliveryNextMove {
  /// Назначить курьера.
  assign,

  /// Курьер отдаёт кафе деньги за заказ («Отдать курьеру», «Курьер сдал
  /// деньги», «Курьер оплатил X»).
  courierPaid,

  /// Заказ с картой доставлен: записать оплату картой.
  cardReceived,

  /// Курьер оплатил — отметить доставленным и закрыть.
  delivered,

  /// Одного хода нет: доставка сорвалась (там выбор из двух), бокс ещё не
  /// ответил про курьера или заказ не принят. Открывают карточку.
  open,
}

/// Действия над заказом и условия, при которых они доступны.
///
/// Один источник на раскрытую карточку заказа, кнопки в строках списков и
/// плитки экрана заказа: кто может нажать, что спросить перед этим и что
/// уходит в бокс. Вид кнопки — дело того, кто её рисует; здесь только «можно
/// ли» (геттеры `can…` / `offers…`) и «что сделать» (методы).
///
/// Создаётся на одно построение или одно нажатие: [context] должен быть
/// живым, пока идёт действие. [user] — кто работает за кассой; в `build`
/// его берут через `context.watch`, чтобы кнопки перестраивались вместе с
/// правами ([OrderActions.watch]). [stage] и [couriers] есть только у
/// доставки, которую бокс ведёт с оплатой курьером (см.
/// [isCourierPrepayDelivery]); у остальных заказов они null.
class OrderActions {
  OrderActions(
    this.context,
    this.order, {
    AuthUser? user,
    this.stage,
    this.couriers,
    this.backLabel,
  }) : user = user ?? context.read<AuthProvider>().user;

  /// То же, но подписывает [context] на смену пользователя и его прав.
  /// Только из `build`.
  factory OrderActions.watch(
    BuildContext context,
    PosOrder order, {
    DeliveryStage? stage,
    CouriersState? couriers,
    String? backLabel,
  }) => OrderActions(
    context,
    order,
    user: context.watch<AuthProvider>().user,
    stage: stage,
    couriers: couriers,
    backLabel: backLabel,
  );

  final BuildContext context;
  final PosOrder order;
  final AuthUser? user;

  /// Стадия доставки с оплатой курьером, или null.
  final DeliveryStage? stage;

  /// Что блок курьеров знает о доставках, или null.
  final CouriersState? couriers;

  /// Подпись кнопки возврата в окнах, которые открывают действия («Счёт»,
  /// «Разделить», «Пересадить», «Услуга», «Курьер», оплаты): название того,
  /// откуда их открыли, — «Заказы», «К заказу», стол. Null — «Назад».
  final String? backLabel;

  // ------------------------------------------------------------ состояние

  String get _status => order.orderStatus.toUpperCase();
  String get _type => order.orderType.toUpperCase();

  bool get mayCreate => user?.canCreateOrders ?? false;
  bool get mayTakePayment => user?.canCapturePayments ?? false;
  bool get mayCancel => user?.canCancelOrders ?? false;
  bool get mayAssignCourier => user?.canAssignDeliveries ?? false;

  /// Закрыт или отменён.
  bool get isSettled => _status == 'CLOSED' || _status == 'CANCELLED';

  /// Ждёт человека: заказ никто не принял — или принял, но этот зал ещё нет.
  bool get isWaiting => _status == 'PENDING' || order.awaitingAcceptance;

  /// Доставка, которую рисуют по стадиям (курьер платит при выдаче).
  bool get isStagedDelivery => stage != null;

  bool get _awaitsHandover => _type == 'TAKEAWAY' && !order.handedOver;

  /// Есть ли у заказа вообще что нажимать.
  ///
  /// Доставленный и отменённый — история; у остальных стадий доставки
  /// действия есть, даже когда деньги курьера уже в кассе. Оплаченному
  /// заказу нажимать нечего — кроме «с собой», который ещё не выдали: у
  /// стойки платят, пока еду пакуют.
  bool get hasLiveActions {
    final stage = this.stage;
    if (stage != null) return stage.isActive;
    if (_status == 'CANCELLED') return false;
    if (_status == 'CLOSED') return _awaitsHandover;
    return true;
  }

  // ------------------------------------------------------------- принять

  /// «Принять»: заказ пришёл снаружи, и на него ещё никто не ответил.
  bool get canAccept =>
      hasLiveActions && mayCreate && order.orderStatus == 'PENDING';

  Future<void> accept() async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<OrderProvider>();
    try {
      await provider.acceptOrder(order.id);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  /// Гость дозаказал, и новые блюда ждут, пока их примут и отдадут кухне.
  bool get canAcceptNewItems =>
      hasLiveActions && order.hasItemsAwaitingAcceptance;

  Future<void> acceptNewItems() async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<OrderProvider>();
    try {
      await provider.acceptPendingItems(order.id);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  // ---------------------------------------------------------------- счёт

  /// «Счёт»: напечатать счёт (первый раз, остаток или повторно). У обычного
  /// заказа — пока он не закрыт; у доставки по стадиям — на любой живой
  /// стадии: счёт едет в пакете.
  bool get canPrintBill =>
      hasLiveActions && mayTakePayment && (isStagedDelivery || !isSettled);

  /// Спрашивает, что печатать. Если что-то ещё не вынесли гостю — сначала
  /// говорит об этом.
  Future<void> printBill() async {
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
    await showBillPicker(context, order: order, backLabel: backLabel);
  }

  /// Копия чека закрытого заказа.
  bool get canReprintClosed => _status == 'CLOSED' && mayTakePayment;

  /// Бокс печатает копию и ничего в заказе не меняет. Бокс старой версии
  /// отвечает «already closed» — тогда кассиру говорят, что дело в боксе.
  Future<void> reprintClosed() async {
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

  // -------------------------------------------------------------- оплата

  /// «Другая оплата» у доставки по стадиям: гость расплатился у стойки, а
  /// не курьеру.
  bool get _offersOtherPayment {
    final stage = this.stage;
    if (stage == null) return false;
    return mayTakePayment &&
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
  }

  /// Кнопка «Оплатить» на заказе есть: у обычного — пока он не закрыт, у
  /// доставки по стадиям — там, где возможна «другая оплата».
  bool get offersPay =>
      hasLiveActions &&
      (isStagedDelivery ? _offersOtherPayment : mayTakePayment && !isSettled);

  /// «Оплатить» нажимается. Сначала счёт, потом оплата: у обычного заказа
  /// оплата закрыта, пока счёт не печатали. «Другая оплата» доставки счёта
  /// не ждёт.
  bool get canPay => offersPay && (isStagedDelivery || order.billRequested);

  Future<void> pay() => showPaymentDrawer(context, order: order);

  /// Отменить оплату может тот, кому бокс это разрешает (payments.void).
  /// Не у доставки: там деньги курьера, у них свой путь назад.
  bool get canVoidPayment {
    final user = this.user;
    if (user == null || !user.hasPermission(AppPermissions.paymentsVoid)) {
      return false;
    }
    if (_type == 'DELIVERY') return false;
    if (_status == 'CANCELLED') return false;
    return order.amountPaid > 0.005;
  }

  Future<void> voidPayment() =>
      showVoidPayment(context, order: order, backLabel: backLabel);

  /// Откуда на заказе деньги — окно с платежами. Доступно всегда.
  Future<void> showMoney() =>
      showOrderMoneyDialog(context, order: order, backLabel: backLabel);

  // ---------------------------------------------------------- «с собой»

  /// Кнопка «Выдать» есть: заказ «с собой», и кассир ведёт заказы.
  bool get offersHandOver => hasLiveActions && mayCreate && _type == 'TAKEAWAY';

  /// …и пакет ещё не отдали.
  bool get canHandOver => offersHandOver && !order.handedOver;

  Future<void> handOver() async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<OrderProvider>();
    try {
      await provider.markOrderServed(order.id);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  /// «Выдать» из строки списка: сначала спросить, назвав заказ.
  ///
  /// В строке кнопка срабатывала с одного касания, список при этом живой, а
  /// снять «выдан» в кассе нечем. В раскрытой карточке вопроса нет: там
  /// заказ перед глазами целиком.
  Future<void> handOverAsked() async {
    final l10n = l10nOfRead(context);
    final who = [
      for (final text in [order.customerName, order.customerPhone])
        if (text != null && text.trim().isNotEmpty) text.trim(),
    ].join(' · ');
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => OrdersGlassDialog(
        title: l10n.ordersGlassHandOverTitle('${order.publicNumber}'),
        subtitle: who.isEmpty ? null : who,
        width: 420,
        actions: [
          GlassPill(
            key: const ValueKey('hand-over-no'),
            label: l10n.cancel,
            expand: true,
            blur: false,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          GlassPill(
            key: const ValueKey('hand-over-yes'),
            label: l10n.handOverOrder,
            tone: GlassPillTone.selected,
            expand: true,
            blur: false,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
        child: Text(
          l10n.ordersGlassHandOverBody,
          style: AppStyle.label.copyWith(
            color: AppColors.ink2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await handOver();
  }

  // ----------------------------------------------------------- изменить

  /// «Изменить»: блюда, адрес, телефон, комментарий, тип, пересадка — экран
  /// правки заказа. Пока заказ живой.
  bool get canEdit => hasLiveActions && mayCreate && !isSettled;

  Future<void> edit() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => OrderEditScreen(order: order),
    ),
  );

  /// «Пересадить» / сменить вид заказа. В карточке отдельной кнопки нет —
  /// это делает экран правки; условие то же, что у него.
  bool get canMove => canEdit;

  /// Открывает ту же шторку пересадки, что и экран правки. Возвращает вид
  /// заказа, которым он стал, или null, если передумали.
  Future<OrderType?> move() =>
      showMoveOrderDrawer(context, order: order, backLabel: backLabel);

  /// «Услуга»: поставить или снять услуги заказа. Пока заказ не закрыт.
  bool get canAddService => mayCreate && !order.isSettled;

  /// Список, птички и само применение живут в панели; сюда возвращается
  /// только то, изменили ли набор, — чтобы обновить заказ на экране.
  Future<void> addService() async {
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
      backLabel: backLabel,
    );
    if (!changed || !context.mounted) return;
    await context.read<OrderProvider>().fetchOrders();
  }

  /// Делить есть что: заказ принят, денег на нём нет, и живых блюд больше
  /// одного — иначе в старом заказе не останется ничего. Не доставка.
  bool get canSplit {
    if (!canEdit || isStagedDelivery) return false;
    if (_type == 'DELIVERY') return false;
    if (_status == 'PENDING' || _status == 'CLOSED' || _status == 'CANCELLED') {
      return false;
    }
    if (order.amountPaid > 0.005) return false;
    final units = order.items
        .where((i) => !i.isCancelled)
        .fold<int>(0, (sum, i) => sum + i.quantity);
    return units > 1;
  }

  Future<void> split() =>
      showSplitOrder(context, order: order, backLabel: backLabel);

  /// Имя гостя на заказе правят, пока счёт не закрыт: на закрытом имя —
  /// часть того, что уже напечатано.
  bool get canEditGuestName => !isSettled;

  Future<void> editGuestName() async {
    final orders = context.read<OrderProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final typed = await showDialog<String>(
      context: context,
      builder: (_) => _GuestNameDialog(initial: order.customerName ?? ''),
    );
    if (typed == null) return;
    try {
      await orders.updateOrderDetails(
        orderId: order.id,
        // Пустая строка стирает имя: бокс отличает её от «не присылали».
        customerName: typed,
      );
    } catch (error) {
      // Отказ бокса — его словами, как у отмены заказа: имя не записано, и
      // кассир должен это прочитать, а не увидеть прежнее имя без объяснений.
      messenger.showSnackBar(
        SnackBar(
          content: Text(apiErrorMessage(error)),
          backgroundColor: AppColors.textError,
        ),
      );
    }
  }

  // ------------------------------------------------------------- отмена

  /// «Отменить заказ». У обычного заказа — по праву отмены. У доставки по
  /// стадиям бокс не отменит заказ, на котором есть деньги, и заказ в
  /// дороге: тогда выход — «Еда вернулась» или «Клиент не взял заказ».
  bool get canCancel {
    if (!hasLiveActions) return false;
    final stage = this.stage;
    if (stage == null) return mayCancel;
    final run = couriers?.deliveryFor(order.id)?.status;
    final beforeTheRoad =
        (run == null || run.isBeforeTheRoad) && _status != 'OUT_FOR_DELIVERY';
    return mayCancel &&
        order.amountPaid <= 0.005 &&
        beforeTheRoad &&
        (const {
              DeliveryStage.noCourier,
              DeliveryStage.cooking,
              DeliveryStage.courierToPay,
            }.contains(stage) ||
            (stage == DeliveryStage.paidOnline && beforeTheRoad));
  }

  /// Спрашивает причину и отменяет. Отказ бокса показывается его словами;
  /// если за столом ещё идёт игра — окно про неё.
  Future<void> cancel() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _CancelOrderDialog(
        orderNumber: order.publicNumber,
        isDelivery: _type == 'DELIVERY',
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

  /// «Клиент не взял заказ» — для курьера без приложения: деньги курьера
  /// уже в кассе или он уехал, и обычной отмены нет. Кто может вернуть
  /// курьеру деньги, тот может это сказать. Не для карты, оплаченной
  /// онлайн: те деньги гостя, а не кассы.
  bool get canMarkNotTaken =>
      hasLiveActions &&
      mayTakePayment &&
      const {
        DeliveryStage.paidWaiting,
        DeliveryStage.paidOnTheWay,
        DeliveryStage.takenUnpaid,
      }.contains(stage);

  /// Бокс возвращает курьеру то, что он отдал, помечает доставку сорванной
  /// и отменяет заказ с причиной «Клиент не взял заказ».
  Future<void> markNotTaken() async {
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

  // ------------------------------------------------------------ доставка

  /// Панель доставки на заказе есть: заказ принят (курьера на еду, которую
  /// никто не готовит, бокс не назначит) или с деньгами и курьером уже
  /// что-то произошло.
  bool get showsDeliveryPanel {
    final stage = this.stage;
    return stage != null &&
        (order.readyForCourier || stage != DeliveryStage.noCourier);
  }

  CourierDelivery? get _run => couriers?.deliveryFor(order.id);

  /// Бокс ответил, кто везёт заказ (пусть даже «никто»).
  bool get _knowsRun => (couriers?.knows(order.id) ?? false) && _run != null;

  /// Стадии, на которых панель доставки предлагает назвать курьера.
  ///
  /// Не «сорвалась»: там заказ передают другому только через возврат денег
  /// первому курьеру («Передать другому» в панели). И не после того, как
  /// курьер уехал или довёз: дальше доставка его, а что случится — придёт
  /// синхронизацией.
  static const assignStages = <DeliveryStage>{
    DeliveryStage.noCourier,
    DeliveryStage.cooking,
    DeliveryStage.courierToPay,
    DeliveryStage.paidOnline,
    DeliveryStage.paidWaiting,
  };

  /// «Назначить курьера»: кассир раздаёт доставки, курьера ещё нет, и стадия
  /// это допускает ([assignStages]) — на тех же стадиях кнопку показывает
  /// панель доставки.
  bool get canAssignCourier =>
      hasLiveActions &&
      showsDeliveryPanel &&
      _knowsRun &&
      assignStages.contains(stage) &&
      DeliveryMoves.offersAssign(_run!, mayAssignCourier);

  /// Выбрать курьера из шторки и назначить (или сменить).
  Future<void> assignCourier() => DeliveryMoves.pickCourier(
    context,
    order.id,
    order: order,
    backLabel: backLabel,
  );

  /// Ход «курьер отдаёт деньги» у заказа есть: курьер назван или уже уехал,
  /// и ему есть что отдать.
  bool get offersCourierPaid =>
      hasLiveActions &&
      showsDeliveryPanel &&
      _knowsRun &&
      const {
        DeliveryStage.cooking,
        DeliveryStage.courierToPay,
        DeliveryStage.takenUnpaid,
      }.contains(stage) &&
      DeliveryMoves.offersCourierPaid(order);

  /// …и кассир вправе принять оплату.
  bool get canCourierPaid => offersCourierPaid && mayTakePayment;

  /// Спрашивает и принимает деньги курьера наличными в открытую смену.
  /// [run] выполняет сам вызов бокса: тот, кто рисует кнопку, показывает
  /// «занято» и отказ там, где ему удобно (см. [DeliveryMoves.attempt]).
  Future<void> courierPaid(DeliveryRunner run) =>
      DeliveryMoves.courierPaid(context, order, couriers!, run);

  /// «Оплата картой получена»: заказ с картой доставлен, оплаты в кассе нет.
  bool get offersCardReceived =>
      hasLiveActions &&
      _knowsRun &&
      stage == DeliveryStage.deliveredAwaitingCard &&
      DeliveryMoves.offersCardReceived(order);

  bool get canCardReceived => offersCardReceived && mayTakePayment;

  Future<void> cardReceived(DeliveryRunner run) =>
      DeliveryMoves.cardReceived(context, order, run);

  /// «Доставлен»: деньги курьера (или онлайн-оплата) уже есть, осталось
  /// отметить доставку.
  bool get offersMarkDelivered =>
      hasLiveActions &&
      _knowsRun &&
      const {
        DeliveryStage.paidOnline,
        DeliveryStage.paidWaiting,
        DeliveryStage.paidOnTheWay,
      }.contains(stage);

  /// Отметить может тот, кто принимает оплату или раздаёт доставки.
  bool get canMarkDelivered =>
      offersMarkDelivered && (mayTakePayment || mayAssignCourier);

  Future<void> markDelivered(DeliveryRunner run) =>
      DeliveryMoves.markDelivered(context, order, run);

  /// Какой ход доставки стоит главной кнопкой: сначала курьер, потом его
  /// деньги, потом «доставлен».
  DeliveryNextMove get deliveryNextMove {
    if (!hasLiveActions || !showsDeliveryPanel || !_knowsRun) {
      return DeliveryNextMove.open;
    }
    switch (stage!) {
      case DeliveryStage.noCourier:
        return canAssignCourier
            ? DeliveryNextMove.assign
            : DeliveryNextMove.open;
      case DeliveryStage.cooking:
      case DeliveryStage.courierToPay:
        if (canAssignCourier) return DeliveryNextMove.assign;
        return offersCourierPaid
            ? DeliveryNextMove.courierPaid
            : DeliveryNextMove.open;
      case DeliveryStage.takenUnpaid:
        return offersCourierPaid
            ? DeliveryNextMove.courierPaid
            : DeliveryNextMove.open;
      case DeliveryStage.deliveredAwaitingCard:
        return offersCardReceived
            ? DeliveryNextMove.cardReceived
            : DeliveryNextMove.open;
      case DeliveryStage.paidOnline:
      case DeliveryStage.paidWaiting:
        return canAssignCourier
            ? DeliveryNextMove.assign
            : DeliveryNextMove.delivered;
      case DeliveryStage.paidOnTheWay:
        return DeliveryNextMove.delivered;
      case DeliveryStage.failed:
      case DeliveryStage.cancelled:
      case DeliveryStage.delivered:
        return DeliveryNextMove.open;
    }
  }
}

/// Окно причины отмены заказа.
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
    final l10n = l10nOf(context);
    // Шире, чем окно «да/нет»: готовые причины стоят таблетками под палец,
    // а «Закончились продукты» в узкое окно не входит. Содержимое
    // листается: касса на Windows открывается и в 710 px высоты, и «Да»
    // должно оставаться на виду.
    return OrdersGlassDialog(
      title: l10n.cancelOrderTitle,
      subtitle: l10n.cancelOrderConfirm('#${widget.orderNumber}'),
      width: 480,
      actions: [
        GlassPill(
          key: const ValueKey('cancel-order-no'),
          label: l10n.no,
          expand: true,
          blur: false,
          onPressed: () => Navigator.of(context).pop(),
        ),
        // Опасное — красной подписью на светлом, не заливкой. Без причины
        // нажать нечего: сервер такую отмену всё равно не примет.
        GlassPill(
          key: const ValueKey('cancel-order-yes'),
          label: l10n.yes,
          tone: GlassPillTone.danger,
          expand: true,
          blur: false,
          onPressed: _hasReason
              ? () => Navigator.of(context).pop(_reasonController.text.trim())
              : null,
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tapping beats typing at a till: a touch keyboard over a dialog
          // mid-service is how "потом впишу" becomes an empty reason.
          Wrap(
            spacing: AppSpace.g3,
            runSpacing: AppSpace.g3,
            children: [
              for (final preset in _presets(l10n))
                GlassPill(
                  label: preset,
                  selected: _reasonController.text.trim() == preset,
                  tone: GlassPillTone.strong,
                  height: AppLayout.touchMin,
                  horizontalPadding: 14,
                  blur: false,
                  onPressed: () => setState(() {
                    _reasonController.text = preset;
                    _reasonController.selection = TextSelection.collapsed(
                      offset: preset.length,
                    );
                  }),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.g5),
          TextField(
            controller: _reasonController,
            maxLines: 2,
            maxLength: 250,
            style: ordersGlassInputText,
            onChanged: (_) => setState(() {}),
            decoration: ordersGlassInput(hint: l10n.reasonLabel),
          ),
        ],
      ),
    );
  }
}

/// Окно имени гостя на заказе.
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
    return OrdersGlassDialog(
      title: l10n.orderGuestName,
      width: 420,
      actions: [
        GlassPill(
          label: l10n.cancel,
          expand: true,
          blur: false,
          onPressed: () => Navigator.pop(context),
        ),
        GlassPrimaryButton(
          label: l10n.save,
          icon: Icons.check,
          height: AppLayout.control,
          onPressed: () => Navigator.pop(context, _name.text.trim()),
        ),
      ],
      child: TextField(
        controller: _name,
        // Пятьдесят знаков хранит бокс, и обрезать имя молча на сохранении
        // хуже, чем не дать дописать.
        maxLength: 50,
        textCapitalization: TextCapitalization.words,
        style: ordersGlassInputText,
        decoration: ordersGlassInput(hint: l10n.orderGuestName),
        onChanged: (_) => setState(() {}),
      ),
    );
  }
}

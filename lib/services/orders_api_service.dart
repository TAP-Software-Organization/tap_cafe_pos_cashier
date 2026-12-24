import 'package:dio/dio.dart';

import '../models/paginated_orders.dart';
import '../models/pos_order.dart';
import '../utils/api_error_message.dart';
import 'auth_service.dart';
import 'licence_api_service.dart';

/// The status chip that is not a status.
///
/// "Still going" is the question a cashier scanning the day asks, and no
/// single status answers it: an order can be OPEN, sent to the kitchen,
/// cooking, ready or out for delivery and be equally live. The screen and
/// the provider carry this like any other chip value; it becomes the API's
/// own `live` flag here, and nowhere else.
const String kOrdersLive = 'LIVE';

/// Бокс старше 1.1.20 не умеет вливать заказ в другой.
class MergeNotSupported implements Exception {
  const MergeNotSupported();

  @override
  String toString() => 'The box does not merge orders yet — update the box';
}

class OrdersApiService {
  OrdersApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// One page of orders. Status, date range and free text are all applied by
  /// the API — searching only the page in hand would quietly miss matches on
  /// every other page.
  Future<PaginatedOrders> fetchOrders({
    int page = 1,
    int limit = 25,
    String? status,
    String? tableId,
    String? search,
    String? orderType,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool settledToday = false,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      final response = await _authService.authenticatedDio.get(
        '/orders',
        queryParameters: {
          'page': page,
          'limit': limit,
          // "Открытые" is not one status — an order can be OPEN, cooking,
          // ready or out for delivery and be equally live — so the chip for
          // it travels as its own flag rather than as a status the API would
          // refuse. One sentinel, translated once, here.
          if (status == kOrdersLive)
            'live': true
          else if (status != null && status.isNotEmpty)
            'status': status,
          if (tableId != null && tableId.isNotEmpty) 'tableId': tableId,
          // A delivery or a takeaway sits on no table, so a tableId is not a
          // way to reach one — the type is.
          if (orderType != null && orderType.isNotEmpty) 'orderType': orderType,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          if (dateFrom != null)
            'dateFrom': _startOfDay(dateFrom).toIso8601String(),
          if (dateTo != null) 'dateTo': _endOfDay(dateTo).toIso8601String(),
          // Доделанные — только сегодняшние. Флагом, а не временем: начало
          // дня считает коробка, по часовому поясу филиала, потому что часы
          // планшета врут. Живые приходят любого возраста: счёт, открытый
          // вчера, сегодня ещё закрывают.
          if (settledToday) 'settledToday': true,
        },
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw Exception('Unexpected orders response format');
      }
      return PaginatedOrders.fromJson(data);
    } on DioException catch (error) {
      // A backend without the orderType filter rejects the whole request —
      // its validation refuses parameters it does not know. Ask again without
      // it and sort the answer here, so the delivery and takeaway lists work
      // against an older server instead of failing outright.
      // A backend from before `live` existed refuses the whole request — its
      // validation rejects parameters it does not know, and there is one on
      // this network right now. Ask again for every status and keep the live
      // ones here, so the chip works against an older server instead of
      // emptying the screen.
      if (status == kOrdersLive && _rejectedParam(error, 'live')) {
        final all = await fetchOrders(
          page: page,
          limit: limit,
          tableId: tableId,
          orderType: orderType,
          search: search,
          dateFrom: dateFrom,
          dateTo: dateTo,
        );
        final items = all.items
            .where(
              (order) => !const {
                'CLOSED',
                'CANCELLED',
              }.contains(order.orderStatus.toUpperCase()),
            )
            .toList();
        return PaginatedOrders(
          items: items,
          total: items.length,
          page: all.page,
          limit: all.limit,
          // One page of what came back: the server counted every status, and
          // promising pages that do not exist is worse than one short list.
          totalPages: 1,
        );
      }

      if (orderType != null && _rejectedOrderType(error)) {
        final all = await fetchOrders(
          page: page,
          limit: limit,
          status: status,
          tableId: tableId,
          search: search,
          dateFrom: dateFrom,
          dateTo: dateTo,
        );
        final items = all.items
            .where((order) => order.orderType == orderType)
            .toList();
        return PaginatedOrders(
          items: items,
          total: items.length,
          page: all.page,
          limit: all.limit,
          // One page of what came back; the server counted every type, and
          // saying otherwise would promise pages that do not exist.
          totalPages: 1,
        );
      }
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to fetch orders: $message');
    }
  }

  /// What the basket would cost if it were sent now, priced by the server.
  ///
  /// The same body as [createOrder] minus the things that only matter once an
  /// order exists. Nothing is created. The till cannot work a promotion out
  /// for itself — the rules live in the engine, and a basket priced twice by
  /// two different pieces of code is a figure the cashier reads out and the
  /// guest is not charged.
  Future<Map<String, dynamic>> quote(Map<String, dynamic> body) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      final response = await _authService.authenticatedDio.post(
        '/orders/quote',
        data: body,
      );
      return (response.data as Map).cast<String, dynamic>();
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map
          ? (data['message'] ?? error.message)
          : error.message;
      throw Exception(message is List ? message.join(', ') : '$message');
    }
  }

  /// Opens an order from the counter. The server rejects an empty one, so the
  /// caller must have at least one line.
  Future<Map<String, dynamic>> createOrder(Map<String, dynamic> body) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      final response = await _authService.authenticatedDio.post(
        '/orders',
        data: body,
      );
      return (response.data as Map).cast<String, dynamic>();
    } on DioException catch (error) {
      final data = error.response?.data;
      if (data is Map && data['code'] == licenceExpiredCode) {
        throw Exception(licenceExpiredCode);
      }
      final message = data is Map
          ? (data['message'] ?? error.message)
          : error.message;
      throw Exception(message is List ? message.join(', ') : '$message');
    }
  }

  /// The picker hands back bare dates; the API compares instants, so the range
  /// is widened to cover the whole of both days.
  /// How much delivery and takeaway is on the go, and how much is unclaimed.
  ///
  /// One small call. The floor used to work these two numbers out by
  /// fetching a hundred orders of each kind and counting them here, on every
  /// change.
  Future<Map<String, ({int active, int pending})>> fetchOrderCounts() async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      final response = await _authService.authenticatedDio.get(
        '/orders/counts',
      );
      return parseOrderCounts(response.data);
    } on DioException catch (error) {
      throw Exception('Failed to fetch order counts: ${_message(error)}');
    }
  }

  /// Whether the server turned the request down over the orderType parameter
  /// specifically, rather than for any other reason.
  static bool _rejectedOrderType(DioException error) =>
      _rejectedParam(error, 'orderType');

  /// A 400 whose complaint names this parameter — an older backend refusing
  /// one it has never heard of.
  static bool _rejectedParam(DioException error, String name) {
    if (error.response?.statusCode != 400) return false;
    final data = error.response?.data;
    final message = data is Map ? data['message'] : null;
    final text = message is List ? message.join(' ') : '$message';
    return text.contains(name);
  }

  static DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

  Future<void> cancelOrder({
    required String orderId,
    required String reason,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      await _authService.authenticatedDio.post(
        '/orders/$orderId/cancel',
        data: {'reason': reason},
      );
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      // The box's own words: past the kitchen window it says who may cancel,
      // and that is what the cashier needs to read, not a wrapper around it.
      throw Exception('$message');
    }
  }

  /// Prints the guest's bill and records that it was asked for — the step
  /// before payment.
  /// Changes one line of a live order.
  ///
  /// Per-item, not a batch save: the server prices and re-tickets each line on
  /// its own, and a batch would hide which one failed.
  Future<void> updateItem({
    required String orderId,
    required String itemId,
    int? quantity,
    String? note,
    List<String>? extraIds,
    List<Map<String, dynamic>>? comboSlotSelections,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.patch(
        '/orders/$orderId/items/$itemId',
        data: {
          if (quantity != null) 'quantity': quantity,
          // Sent even when empty: an empty string is how a note is cleared,
          // and omitting the field is how it is left alone.
          if (note != null) 'note': note,
          if (extraIds != null) 'extraIds': extraIds,
          if (comboSlotSelections != null)
            'comboSlotSelections': comboSlotSelections,
        },
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to change the item'));
    }
  }

  /// Takes a refused line off the order. [chargeGuest] is the cashier's call:
  /// a dish that was made and then refused is not automatically free.
  Future<void> settleItemCancel({
    required String orderId,
    required String itemId,
    required bool chargeGuest,
    String? reason,
    String? note,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post(
        '/orders/$orderId/items/$itemId/cancel',
        data: {
          'chargeGuest': chargeGuest,
          if (reason != null) 'reason': reason,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to cancel the item'));
    }
  }

  /// Turns down a waiter's request — the dish stands and stays billed.
  Future<void> rejectItemCancel({
    required String orderId,
    required String itemId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.delete(
        '/orders/$orderId/items/$itemId/cancel-request',
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to reject the request'));
    }
  }

  String _errorMessage(DioException error, String fallback) {
    final data = error.response?.data;
    final message = data is Map
        ? (data['message'] ?? error.message)
        : error.message;
    return '$fallback: ${message is List ? message.join(', ') : message}';
  }

  /// Releases the lines a guest added to an already-accepted order so the
  /// kitchen can have them.
  /// Дописывает блюда в уже открытый заказ — одной отправкой.
  ///
  /// Один круг на всё: кассир, добавивший три блюда за раз, сходил к столу
  /// один раз, а не три, и кухня получает один тикет на добавку. Бокс берёт
  /// добавку в любой живой заказ, вплоть до уже отданного, и сам снимает с
  /// него «готов», если новое блюдо ещё не приготовлено.
  Future<void> addItems({
    required String orderId,
    required List<Map<String, dynamic>> items,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post(
        '/orders/$orderId/items/batch',
        data: {'items': items},
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to add the dishes'));
    }
  }

  Future<void> acceptPendingItems({required String orderId}) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post('/orders/$orderId/accept-items');
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to accept the new items: $message');
    }
  }

  /// Takes an order the cafe has not answered yet — a delivery, a takeaway or
  /// a guest's own order — and makes it the kitchen's business.
  Future<void> acceptOrder({required String orderId}) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post('/orders/$orderId/accept');
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to accept the order'));
    }
  }

  /// Records that the order reached the guest: a bag over the counter for
  /// takeaway, a plate on the table for the hall.
  Future<void> markOrderServed({required String orderId}) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post('/orders/$orderId/served');
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to hand the order over'));
    }
  }

  /// Change what this order is charged for its table, or waive it.
  ///
  /// The fee lands by itself on an order opened at a booked table, which is
  /// right nearly always and wrong sometimes: the booking was the cafe's
  /// own, the guest was moved, the manager waived it. Someone has to be able
  /// to say so at the point the bill is printed.
  Future<void> setBookingFee({
    required String orderId,
    required double bookingFee,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.patch(
        '/orders/$orderId/booking-fee',
        data: {'bookingFee': bookingFee},
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to change the booking fee'));
    }
  }

  /// The guests moved to another table, so the bill moves with them — same
  /// order, same number, different table.
  Future<void> moveOrderToTable({
    required String orderId,
    required String tableId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.patch(
        '/orders/$orderId/table',
        data: {'tableId': tableId},
      );
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to move the order: $message');
    }
  }

  /// Вливает заказ без стола в другой открытый того же вида (бокс 1.1.20).
  ///
  /// Строки переезжают со своими кухонными отметками — ничего не печатается
  /// заново. У целевого остаются номер, адрес, курьер и цена доставки;
  /// исходный бокс отменяет пустым. Бокс старше 1.1.20 этого пути не знает
  /// и отвечает 404 — тогда [MergeNotSupported].
  Future<void> mergeOrder({
    required String orderId,
    required String targetOrderId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post(
        '/orders/$orderId/merge',
        data: {'targetOrderId': targetOrderId},
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 404 && _isUnknownRoute(error)) {
        throw const MergeNotSupported();
      }
      throw Exception(_errorMessage(error, 'Failed to merge the orders'));
    }
  }

  /// 404 от самого Nest («Cannot POST …»), а не «Order not found».
  static bool _isUnknownRoute(DioException error) {
    final data = error.response?.data;
    final message = data is Map ? '${data['message']}' : '$data';
    return message.contains('Cannot POST');
  }

  /// Переводит заказ между «с собой» и доставкой.
  ///
  /// Гость передумал забирать сам, или наоборот. Бокс сам пересчитает
  /// стоимость доставки по цене филиала и погасит напечатанный счёт, если
  /// сумма поехала, и сам откажет, если заказ уже у курьера или по нему
  /// прошли деньги.
  Future<void> changeOrderType({
    required String orderId,
    required String orderType,
    String? deliveryAddress,
    int? deliveryRegionId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.patch(
        '/orders/$orderId/type',
        data: {
          'orderType': orderType,
          if (deliveryAddress != null && deliveryAddress.trim().isNotEmpty)
            'deliveryAddress': deliveryAddress.trim(),
          if (deliveryRegionId != null) 'deliveryRegionId': deliveryRegionId,
        },
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to change the order kind'));
    }
  }

  /// Поправить то, что гость продиктовал: телефон, адрес, цену поездки,
  /// комментарий.
  ///
  /// Шлётся только исправленное: поле, которого нет в запросе, бокс не
  /// трогает. Пустая строка — «сотри», так снимают комментарий и телефон.
  ///
  /// Цена поездки живёт тремя состояниями, поэтому у неё отдельный флаг:
  /// её не трогали, кассир назвал свою цифру, или вернул заказ на цену
  /// филиала ([deliveryFee] = null при [setDeliveryFee]). Так же и район:
  /// null при [setDeliveryRegion] — «снять, везёт курьер ресторана».
  Future<void> updateOrderDetails({
    required String orderId,
    String? customerName,
    String? customerPhone,
    String? deliveryAddress,
    String? note,
    bool setDeliveryFee = false,
    double? deliveryFee,
    bool? deliveryFeeToCafe,
    bool setDeliveryRegion = false,
    int? deliveryRegionId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.patch(
        '/orders/$orderId/details',
        data: {
          if (customerName != null) 'customerName': customerName,
          if (customerPhone != null) 'customerPhone': customerPhone,
          if (deliveryAddress != null) 'deliveryAddress': deliveryAddress,
          if (note != null) 'note': note,
          if (setDeliveryFee) 'deliveryFee': deliveryFee,
          if (deliveryFeeToCafe != null) 'deliveryFeeToCafe': deliveryFeeToCafe,
          if (setDeliveryRegion) 'deliveryRegionId': deliveryRegionId,
        },
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to change the order'));
    }
  }

  /// Снять строку, которой кухня ещё не видела.
  ///
  /// Для строки, ушедшей на кухню, это не удаление, а отмена — там кухне
  /// уходит бумага, а кассир решает, платит ли гость: [settleItemCancel].
  Future<void> removeItem({
    required String orderId,
    required String itemId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.delete(
        '/orders/$orderId/items/$itemId',
      );
    } on DioException catch (error) {
      throw Exception(_errorMessage(error, 'Failed to remove the item'));
    }
  }

  /// Prints a bill.
  ///
  /// [lines] picks which dishes go on this one — a table splitting the bill
  /// pays for its own half now and the rest stays on the order. Null bills the
  /// whole order, which is what most bills are.
  ///
  /// [printerId] — принтер этой кассы. Без него бокс печатает на принтере
  /// филиала, как всегда; старому боксу он не отправляется вовсе.
  Future<void> requestBill({
    required String orderId,
    List<({String itemId, int quantity})>? lines,
    String? printerId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post(
        '/orders/$orderId/bill',
        data: {
          if (lines != null)
            'lines': [
              for (final line in lines)
                {'itemId': line.itemId, 'quantity': line.quantity},
            ],
          'printerId': ?printerId,
        },
      );
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to print the bill: $message');
    }
  }

  /// Takes the picked lines out into a new order of their own.
  ///
  /// The cashier forgot to close the order of guests who left and the next
  /// guests ordered on top of it. The new order gets its own number and bill;
  /// it goes to [tableId] when a free table is named, otherwise to no table —
  /// a table holds one live order at a time.
  Future<Map<String, dynamic>> splitOrder({
    required String orderId,
    required List<({String itemId, int quantity})> lines,
    String? tableId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      final response = await _authService.authenticatedDio.post(
        '/orders/$orderId/split',
        data: {
          'lines': [
            for (final line in lines)
              {'itemId': line.itemId, 'quantity': line.quantity},
          ],
          'tableId': ?tableId,
        },
      );
      final data = response.data;
      return data is Map<String, dynamic> ? data : <String, dynamic>{};
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to split the order: $message');
    }
  }

  /// Takes the money and finishes the order in one step: capturing a payment
  /// that covers the total closes the order and frees the table. There is no
  /// separate "paid" state to close afterwards.
  /// One order by id — whatever its state, closed and debt ones included.
  /// Used where a row points at an order (a debt) and the cashier wants to
  /// see what was eaten.
  Future<PosOrder> fetchOrder(String orderId) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      final res = await _authService.authenticatedDio.get('/orders/$orderId');
      return PosOrder.fromJson(Map<String, dynamic>.from(res.data as Map));
    } on DioException catch (error) {
      throw Exception('Failed to load order: ${_message(error)}');
    }
  }

  /// What has already been taken against a bill, newest first.
  ///
  /// The order itself only carries a running `amountPaid`; the cashier needs
  /// the parts — 20 in cash and 20 on a card is a different conversation with
  /// the guest than 40 on a card.
  Future<List<Map<String, dynamic>>> listPayments(String orderId) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      final res = await _authService.authenticatedDio.get(
        '/orders/$orderId/payments',
      );
      final data = res.data;
      if (data is List) {
        return [
          for (final row in data)
            if (row is Map) Map<String, dynamic>.from(row),
        ];
      }
      return const [];
    } on DioException catch (error) {
      throw Exception('Failed to load payments: ${_message(error)}');
    }
  }

  /// Отменяет одну принятую оплату.
  ///
  /// Бокс пересчитывает, сколько оплачено; закрытый этой оплатой заказ
  /// возвращается в работу и снова занимает стол. Отказ бокса (оплата из
  /// закрытой смены, за столом уже новый заказ) — [ApiRefusal] с его словами.
  Future<void> voidPayment(String paymentId) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post('/payments/$paymentId/void');
    } on DioException catch (error) {
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        throw ApiRefusal('Failed to void payment', _message(error));
      }
      throw Exception('Failed to void payment: ${error.message}');
    }
  }

  /// Closes a bill.
  ///
  /// [writeOffReason] is required by the server when the bill is short, and
  /// refused when it is not — the difference is recorded against the order as
  /// a write-off rather than quietly disappearing.
  Future<void> closeOrder({
    required String orderId,
    String? writeOffReason,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post(
        '/orders/$orderId/close',
        data: {
          if (writeOffReason != null && writeOffReason.trim().isNotEmpty)
            'writeOffReason': writeOffReason.trim(),
        },
      );
    } on DioException catch (error) {
      throw Exception('Failed to close order: ${_message(error)}');
    }
  }

  static String _message(DioException error) {
    final data = error.response?.data;
    if (data is Map && data['message'] != null) {
      final m = data['message'];
      return m is List ? m.join(', ') : m.toString();
    }
    return error.message ?? 'unknown error';
  }

  /// Takes one payment against a bill. A bill can need more than one — half
  /// cash, half card — so this applies [amount], not the whole total, and the
  /// server closes the order once the parts add up.
  Future<void> payOrder({
    required String orderId,
    required double amount,
    String type = 'CASH',
    double? givenAmount,
    String? cardLastFour,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post(
        '/orders/$orderId/payments',
        data: {
          'type': type,
          'amount': amount,
          if (givenAmount != null) 'givenAmount': givenAmount,
          if (cardLastFour != null && cardLastFour.isNotEmpty)
            'cardLastFour': cardLastFour,
        },
      );
    } on DioException catch (error) {
      final data = error.response?.data;
      // The box answered — "no open shift" and the like. Kept apart from a
      // request that never arrived: the courier's payment screen says the
      // box's words for one and "try again" for the other.
      if (data is Map && data['message'] != null) {
        final m = data['message'];
        throw ApiRefusal(
          'Failed to pay order',
          m is List ? m.join(', ') : '$m',
        );
      }
      throw Exception('Failed to pay order: ${error.message}');
    }
  }

  /// The courier has handed the delivery over — said here, at the till.
  ///
  /// For a courier who did not tap "Delivered" in their app. The box marks
  /// the run delivered and closes an order the courier has paid for; an
  /// unpaid one stays open until the courier's money is in. A box older than
  /// the route answers 404: [BoxTooOld].
  Future<void> markDelivered({required String orderId}) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post('/orders/$orderId/delivered');
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        final data = error.response?.data;
        final m = data is Map ? '${data['message'] ?? ''}' : '';
        // "Order not found" is a real 404 of a new box; a route it does not
        // have is "Cannot POST …".
        if (!m.toLowerCase().contains('order not found')) {
          throw const BoxTooOld('Failed to mark the delivery delivered');
        }
      }
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        final m = data['message'];
        throw ApiRefusal(
          'Failed to mark the delivery delivered',
          m is List ? m.join(', ') : '$m',
        );
      }
      throw Exception(
        'Failed to mark the delivery delivered: ${error.message}',
      );
    }
  }

  /// The food of a failed delivery is back at the counter.
  ///
  /// One move on the box: every payment the courier made is refunded into
  /// the open shift, then the order is cancelled — or, with [cancel] false,
  /// kept for another courier, who pays at pickup. Only for a delivery whose
  /// run is FAILED; the box refuses anything else.
  /// [notTaken] — «Клиент не взял заказ», said at the till for a courier
  /// without the app: the box marks the run failed first. Sent only when
  /// true, so a box from before it is asked exactly what it always was.
  Future<void> courierReturned({
    required String orderId,
    bool cancel = true,
    bool notTaken = false,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }
    try {
      await _authService.authenticatedDio.post(
        '/orders/$orderId/courier-returned',
        data: {'cancel': cancel, if (notTaken) 'notTaken': true},
      );
    } on DioException catch (error) {
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        final m = data['message'];
        throw ApiRefusal(
          'Failed to return the courier\'s money',
          m is List ? m.join(', ') : '$m',
        );
      }
      throw Exception(
        'Failed to return the courier\'s money: ${error.message}',
      );
    }
  }

  /// Поставить на заказ услугу филиала: VIP-комната, «Персонал — минус 20%».
  Future<void> addServiceCharge({
    required String orderId,
    required String serviceChargeId,
  }) async {
    try {
      await _authService.authenticatedDio.post(
        '/orders/$orderId/service-charges',
        data: {'serviceChargeId': serviceChargeId},
      );
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// Переставить птички: сделать набор услуг заказа ровно таким.
  ///
  /// Одной операцией, а не «сними ту, поставь эту»: половина переставленных
  /// птичек — счёт, которого кассир не собирал. Коробка проверяет право
  /// снимать автоуслуги до того, как что-то запишет, и либо делает всё,
  /// либо не делает ничего.
  Future<void> setServiceCharges({
    required String orderId,
    required List<String> serviceChargeIds,
    String? note,
  }) async {
    try {
      await _authService.authenticatedDio.put(
        '/orders/$orderId/service-charges',
        data: {
          'serviceChargeIds': serviceChargeIds,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// Снять услугу с заказа.
  Future<void> removeServiceCharge({
    required String orderId,
    required String rowId,
  }) async {
    try {
      await _authService.authenticatedDio.delete(
        '/orders/$orderId/service-charges/$rowId',
      );
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }
}

/// Reads the counts the server sends, on the endpoint and inside a staff
/// event alike. A shape it does not recognise yields nothing rather than
/// zeroes: "no answer" and "none on the go" look the same to a reader
/// otherwise.
Map<String, ({int active, int pending})> parseOrderCounts(dynamic raw) {
  if (raw is! Map) return const {};
  final out = <String, ({int active, int pending})>{};
  for (final entry in raw.entries) {
    final value = entry.value;
    if (value is! Map) continue;
    out['${entry.key}'] = (
      active: (value['active'] as num?)?.toInt() ?? 0,
      pending: (value['pending'] as num?)?.toInt() ?? 0,
    );
  }
  return out;
}

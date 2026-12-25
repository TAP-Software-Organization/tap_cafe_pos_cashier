// ignore_for_file: lines_longer_than_80_chars

/// «Журнал действий»: names of the `order_events` actions in the till's three
/// languages — a port of the cabinet's `lib/order-journal.ts`, so the till and
/// the cabinet name an action the same way. The box and the cloud write the
/// action as a dotted key (`payment.captured`); a key this list does not know
/// yet is shown as is — a newer box may write one before the till learns its
/// name.
///
/// Kept as a table here rather than in the arb files, like the cabinet keeps
/// it: these are the journal's own words, changed together with that file.
library;

class _L {
  const _L(this.en, this.ru, this.tm);

  final String en;
  final String ru;
  final String tm;

  String of(String lang) => switch (lang) {
    'ru' => ru,
    'tm' => tm,
    _ => en,
  };
}

const Map<String, _L> _actions = {
  'order.created': _L('Order opened', 'Заказ открыт', 'Sargyt açyldy'),
  'order.items_added': _L(
    'Dishes added',
    'Добавлены блюда',
    'Tagamlar goşuldy',
  ),
  'order.item_removed': _L('Dish removed', 'Блюдо убрано', 'Tagam aýryldy'),
  'order.item_changed': _L(
    'Dish changed',
    'Блюдо изменено',
    'Tagam üýtgedildi',
  ),
  'order.sent_to_kitchen': _L(
    'Sent to the kitchen',
    'Отправлен на кухню',
    'Aşhana iberildi',
  ),
  'order.accepted': _L('Order accepted', 'Заказ принят', 'Sargyt kabul edildi'),
  'order.pending_accepted': _L(
    'Guest\'s dishes accepted',
    'Блюда гостя приняты',
    'Myhmanyň tagamlary kabul edildi',
  ),
  'order.pending_rejected': _L(
    'Guest\'s dishes declined',
    'Блюда гостя отклонены',
    'Myhmanyň tagamlary ret edildi',
  ),
  'order.pending_moved': _L(
    'Guest\'s dishes moved to another bill',
    'Блюда гостя перенесены в другой счёт',
    'Myhmanyň tagamlary başga hasaba geçirildi',
  ),
  'order.bill_printed': _L(
    'Bill printed',
    'Счёт распечатан',
    'Hasap çap edildi',
  ),
  'order.bill_reprinted': _L(
    'Bill printed again',
    'Счёт распечатан повторно',
    'Hasap gaýtadan çap edildi',
  ),
  'order.closed': _L('Order closed', 'Заказ закрыт', 'Sargyt ýapyldy'),
  'order.written_off': _L(
    'On the house',
    'Списан за счёт заведения',
    'Kafeniň hasabyna',
  ),
  'order.cancelled': _L('Order cancelled', 'Заказ отменён', 'Sargyt ýatyryldy'),
  'order.served': _L('Served', 'Подано', 'Berildi'),
  'order.moved': _L(
    'Moved to another table',
    'Пересажен за другой стол',
    'Başga stola geçirildi',
  ),
  'order.merged': _L(
    'Merged with another order',
    'Объединён с другим заказом',
    'Başga sargyt bilen birleşdirildi',
  ),
  'order.type_changed': _L(
    'Order type changed',
    'Изменён тип заказа',
    'Sargydyň görnüşi üýtgedildi',
  ),
  'order.details_changed': _L(
    'Order details changed',
    'Изменены данные заказа',
    'Sargydyň maglumatlary üýtgedildi',
  ),
  'order.status_changed': _L(
    'Status changed',
    'Изменён статус',
    'Ýagdaýy üýtgedildi',
  ),
  'order.service_added': _L(
    'Service added',
    'Добавлена услуга',
    'Hyzmat goşuldy',
  ),
  'order.service_removed': _L(
    'Service removed',
    'Услуга убрана',
    'Hyzmat aýryldy',
  ),
  'order.services_set': _L(
    'Services changed',
    'Изменены услуги',
    'Hyzmatlar üýtgedildi',
  ),
  'order.booking_fee': _L('Booking fee', 'Плата за бронь', 'Bron tölegi'),
  'item.cancel_requested': _L(
    'Dish cancel asked',
    'Запрошена отмена блюда',
    'Tagamy ýatyrmak soraldy',
  ),
  'item.cancelled': _L('Dish cancelled', 'Блюдо отменено', 'Tagam ýatyryldy'),
  'item.cancel_rejected': _L(
    'Dish cancel refused',
    'Отмена блюда отклонена',
    'Tagamy ýatyrmak ret edildi',
  ),
  'payment.captured': _L(
    'Payment taken',
    'Принята оплата',
    'Töleg kabul edildi',
  ),
  'payment.voided': _L(
    'Payment voided',
    'Оплата аннулирована',
    'Töleg ýatyryldy',
  ),
  'payment.refunded': _L('Money returned', 'Возврат денег', 'Pul gaýtaryldy'),
  'courier.assigned': _L(
    'Courier assigned',
    'Назначен курьер',
    'Kurýer bellendi',
  ),
  'courier.unassigned': _L('Courier removed', 'Курьер снят', 'Kurýer aýryldy'),
  'courier.delivered': _L('Delivered', 'Доставлено', 'Eltildi'),
  'courier.returned_money': _L(
    'Courier returned the money',
    'Курьер вернул деньги',
    'Kurýer puly gaýtardy',
  ),
  'reservation.created': _L('Table booked', 'Бронь создана', 'Bron edildi'),
  'reservation.confirmed': _L(
    'Booking confirmed',
    'Бронь подтверждена',
    'Bron tassyklandy',
  ),
  'reservation.seated': _L(
    'Guests seated',
    'Гости посажены',
    'Myhmanlar oturdyldy',
  ),
  'reservation.cancelled': _L(
    'Booking cancelled',
    'Бронь отменена',
    'Bron ýatyryldy',
  ),
  'reservation.no_show': _L(
    'Guests did not come',
    'Гости не пришли',
    'Myhmanlar gelmedi',
  ),
  'reservation.completed': _L(
    'Booking finished',
    'Бронь завершена',
    'Bron tamamlandy',
  ),
  'tables.joined': _L(
    'Tables joined',
    'Столы объединены',
    'Stollar birleşdirildi',
  ),
  'tables.split': _L('Tables split', 'Столы разъединены', 'Stollar aýryldy'),
  'shift.opened': _L('Shift opened', 'Смена открыта', 'Smena açyldy'),
  'shift.closed': _L('Shift closed', 'Смена закрыта', 'Smena ýapyldy'),
  // «На проверке» и команды кабинета (8 дек 2026).
  'review.checked': _L(
    'Checked by the admin',
    'Проверено админом',
    'Admin barlady',
  ),
  'review.question': _L(
    'Admin has a question',
    'Вопрос админа',
    'Adminiň soragy',
  ),
  'cabinet.command': _L(
    'Action from the cabinet',
    'Действие из кабинета',
    'Kabinetden hereket',
  ),
  // Box 1.1.27: details.from → details.to are names («—» for nobody).
  'debt.transferred': _L(
    'Debt moved to another person',
    'Долг перенесён',
    'Bergi başga adama geçirildi',
  ),
  'debt.unlinked': _L(
    'Debt unlinked from the person',
    'Долг отвязан от человека',
    'Bergi adamdan aýryldy',
  ),
  'debt.linked': _L(
    'Debt linked to a person',
    'Долг привязан к человеку',
    'Bergi adama baglandy',
  ),
};

const Map<String, _L> _devices = {
  'cabinet': _L('Cabinet', 'Кабинет', 'Kabinet'),
  'guest': _L('Guest, website', 'Гость, сайт', 'Myhman, saýt'),
  'cloud': _L('Server', 'Сервер', 'Serwer'),
};

const Map<String, _L> _words = {
  'CASH': _L('cash', 'наличные', 'nagt'),
  'CARD': _L('card', 'карта', 'kart'),
  'GIFT_CARD': _L('gift card', 'подарочная карта', 'sowgat karty'),
  'DINE_IN': _L('in the hall', 'в зале', 'zalda'),
  'DELIVERY': _L('delivery', 'доставка', 'eltip bermek'),
  'TAKEAWAY': _L('takeaway', 'с собой', 'alyp gitmek'),
  'STAFF': _L('staff', 'персонал', 'işgärler'),
  'reason': _L('reason', 'причина', 'sebäbi'),
  'change': _L('change', 'сдача', 'gaýtarym'),
  'given': _L('given', 'дали', 'berildi'),
  'guest': _L('by the guest', 'гостем', 'myhman tarapyndan'),
  'system': _L('automatically', 'автоматически', 'awtomatik'),
  'charge': _L('guest pays', 'за счёт гостя', 'myhmanyň hasabyna'),
};

/// The «Действие» filter: a group is a key prefix, the box filters by it.
const List<(String, _L)> _groups = [
  (
    'payment.',
    _L('Payments and returns', 'Оплаты и возвраты', 'Tölegler we gaýtarmalar'),
  ),
  ('order.closed', _L('Closed orders', 'Закрытие заказа', 'Ýapylan sargytlar')),
  (
    'order.cancelled',
    _L('Cancelled orders', 'Отмена заказа', 'Ýatyrylan sargytlar'),
  ),
  ('item.', _L('Dish cancels', 'Отмены блюд', 'Tagam ýatyrmalar')),
  (
    'order.written_off',
    _L('On the house', 'За счёт заведения', 'Kafeniň hasabyna'),
  ),
  ('order.bill_', _L('Bill prints', 'Печать счёта', 'Hasap çap etmek')),
  (
    'order.',
    _L(
      'All order actions',
      'Все действия с заказом',
      'Sargyt bilen ähli hereketler',
    ),
  ),
  ('courier.', _L('Couriers', 'Курьеры', 'Kurýerler')),
  ('reservation.', _L('Bookings', 'Брони', 'Bronlar')),
  ('tables.', _L('Tables', 'Столы', 'Stollar')),
  ('shift.', _L('Shifts', 'Смены', 'Smenalar')),
  (
    'debt.',
    _L(
      'Debts: moved and unlinked',
      'Долги: перенос и отвязка',
      'Bergiler: geçirmek we aýyrmak',
    ),
  ),
];
String journalActionLabel(String action, String lang) =>
    _actions[action]?.of(lang) ?? action;

/// The action groups of the filter as (prefix, label) in [lang].
List<(String, String)> journalActionGroups(String lang) => [
  for (final (key, label) in _groups) (key, label.of(lang)),
];

String journalDeviceLabel(String? device, String lang) =>
    device == null ? '' : (_devices[device]?.of(lang) ?? device);

String _w(String key, String lang) => _words[key]?.of(lang) ?? key;

String _items(Object? list) {
  if (list is! List) return '';
  return list
      .whereType<Map>()
      .map((i) {
        final portion = i['portion'];
        return '${i['qty'] ?? 1}× ${i['name'] ?? ''}${portion != null && '$portion'.isNotEmpty ? ' ($portion)' : ''}';
      })
      .join(', ');
}

/// One readable line from an event's details, whatever the action put there.
///
/// [money] — как показать сумму («дали», «сдача») на экране; без него суммы
/// идут как их прислал бокс — так печатается лист.
String journalDetailsText(
  Object? details,
  String lang, {
  String Function(num value)? money,
}) {
  String sum(Object? v) {
    final n = money == null ? null : num.tryParse('$v');
    return n == null ? '$v' : money!(n);
  }

  if (details is! Map) return '';
  final d = details;
  final out = <String>[];
  final type = d['type'];
  if (type != null && _words.containsKey(type)) out.add(_w('$type', lang));
  if (d['table'] != null && d['from'] == null) out.add('${d['table']}');
  if (d['from'] != null && d['to'] != null) {
    final from = '${d['from']}', to = '${d['to']}';
    out.add(
      '${_words.containsKey(from) ? _w(from, lang) : from} → ${_words.containsKey(to) ? _w(to, lang) : to}',
    );
  }
  if (d['items'] != null) out.add(_items(d['items']));
  if (d['item'] != null) out.add(_items([d['item']]));
  if (d['name'] != null) out.add('${d['name']}');
  if (d['courier'] != null) out.add('${d['courier']}');
  if (d['customer'] != null) out.add('${d['customer']}');
  if (d['tables'] is List) out.add((d['tables'] as List).join(' + '));
  if (d['given'] != null) out.add('${_w('given', lang)} ${sum(d['given'])}');
  final change = num.tryParse('${d['change']}');
  if (change != null && change > 0) {
    out.add('${_w('change', lang)} ${sum(d['change'])}');
  }
  if (d['cardLastFour'] != null) out.add('•••• ${d['cardLastFour']}');
  if (d['reason'] != null) out.add('${_w('reason', lang)}: ${d['reason']}');
  if (d['note'] != null) out.add('${d['note']}');
  if (d['chargeGuest'] == true) out.add(_w('charge', lang));
  if (d['by'] == 'guest' || d['by'] == 'system') {
    out.add(_w('${d['by']}', lang));
  }
  if (d['notes'] != null) out.add('${d['notes']}');
  return out.where((s) => s.isNotEmpty).join(' · ');
}

/// The payment method a `payment.*` event names, for the amount column.
String journalMethodOf(Object? details, String lang) {
  if (details is! Map) return '';
  final type = details['type'];
  return const ['CASH', 'CARD', 'GIFT_CARD'].contains(type)
      ? _w('$type', lang)
      : '';
}

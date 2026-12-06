/// Короткий номер заказа, который видят люди: 1…100 по кругу.
///
/// Полный `orderNumber` растёт внутри смены без конца, и к вечеру на чеке
/// стояло «№ 2318» — гость его не запомнит, кухня не прокричит. Бокс печатает
/// на всех чеках `((orderNumber - 1) % 100) + 1`, и касса показывает то же
/// самое, чтобы номер на экране совпадал с номером на бумаге. Настоящий
/// уникальный идентификатор заказа — его UUID `id`, не этот номер.
///
/// Ноль и отрицательные (старые записи без номера) возвращаются как есть.
int publicOrderNumber(int orderNumber) {
  if (orderNumber <= 0) return orderNumber;
  return ((orderNumber - 1) % 100) + 1;
}

/// То же для номера, который мог прийти строкой или числом из оповещения.
/// Не число — возвращается как было.
String publicOrderNumberText(Object? raw) {
  if (raw == null) return '—';
  final n = raw is num ? raw.toInt() : int.tryParse(raw.toString().trim());
  return n == null ? raw.toString() : '${publicOrderNumber(n)}';
}

/// Цена поездки, набранная в поле.
///
/// Поле держит текст, а не число. Числом было нельзя: пустое поле пришлось
/// бы читать нулём и возвращать ноль в поле — он бы не стирался, а набранное
/// к нему прилипало, «015» вместо «15».
///
/// Пусто — это не ноль, а «цену назначает филиал»: касса тогда не шлёт
/// ничего, и бокс считает поездку сам, вместе с порогом бесплатной доставки.
/// Ноль — ответ другой: «эту поездку везём бесплатно», и он уезжает на бокс
/// как поставленная руками цена.
double? priceOrNull(String raw) {
  final text = raw.trim().replaceAll(',', '.');
  if (text.isEmpty) return null;
  final value = double.tryParse(text);
  // Недонабранное («15.») парсится; мусор («.») — нет, и до боксa не едет.
  if (value == null || value.isNaN || value < 0) return null;
  return value;
}

/// Та же цена в поле: без хвоста «.00», когда она целая.
String deliveryPriceText(double? price) {
  if (price == null) return '';
  return price == price.roundToDouble()
      ? price.toStringAsFixed(0)
      : price.toStringAsFixed(2);
}

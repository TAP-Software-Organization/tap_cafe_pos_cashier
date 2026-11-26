import '../models/cart_combo_slot_selection.dart';
import '../models/cart_item.dart';
import 'menu_id_registry.dart';

/// Строка заказа в том виде, в каком её принимает бокс.
///
/// Нужна двоим: корзине, когда она создаёт заказ, и экрану «дописать к
/// заказу», когда блюда добавляют в уже открытый. Пока она жила внутри блока
/// корзины, второй вызов означал вторую копию — а это те самые uuid блюда,
/// порции и добавок, перепутать которые значит отправить на кухню не то.
///
/// Возвращает null, если каталог больше не знает этого блюда: такую строку
/// и сервер не оценит, и отправлять её незачем.
Map<String, dynamic>? orderLineToJson(CartItem item) {
  final registry = MenuIdRegistry.instance;
  final uuid = registry.productUuidFor(item.product.id);
  if (uuid == null) return null;

  final isCombo = registry.isComboProduct(item.product.id);
  if (isCombo) {
    final bySlot = <String, List<CartComboSlotSelection>>{};
    for (final pick in item.comboSlotSelections) {
      bySlot.putIfAbsent(pick.comboSlotId, () => []).add(pick);
    }
    return {
      'itemType': 'COMBO',
      'comboId': uuid,
      'quantity': item.quantity,
      if (bySlot.isNotEmpty)
        'comboSlotSelections': [
          for (final entry in bySlot.entries)
            {
              'comboSlotId': entry.key,
              'picks': [
                for (final pick in entry.value)
                  {
                    'dishId': pick.dishId,
                    if (pick.extraIds.isNotEmpty) 'extraIds': pick.extraIds,
                  },
              ],
            },
        ],
    };
  }

  final extraIds = item.modificatorIds
      .map(registry.extraIds.uuidFor)
      .whereType<String>()
      .toList();

  return {
    'itemType': 'DISH',
    'dishId': uuid,
    'quantity': item.quantity,
    // Id порции идёт насквозь: в отличие от блюд и добавок её никогда не
    // переводят в местный int — на экране к размеру не обращаются иначе как
    // через блюдо, на котором он висит.
    if (item.variantId != null) 'variantId': item.variantId,
    if (extraIds.isNotEmpty) 'extraIds': extraIds,
  };
}

/// Один продукт из техкарты блюда — только название, без граммовки.
///
/// Касса показывает кассиру, из чего блюдо, чтобы ответить гостю «а там есть
/// орехи?». Количество — дело склада и кухни, кассиру оно ни к чему, и бокс
/// его сюда не отдаёт.
class DishCompositionItem {
  const DishCompositionItem({this.nameEn, this.nameRu, this.nameTm});

  final String? nameEn;
  final String? nameRu;
  final String? nameTm;

  static DishCompositionItem? fromJson(Object? raw) {
    if (raw is! Map) return null;
    String? read(String key) {
      final value = raw[key];
      if (value is! String) return null;
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    final item = DishCompositionItem(
      nameEn: read('nameEn'),
      nameRu: read('nameRu'),
      nameTm: read('nameTm'),
    );
    return item.isEmpty ? null : item;
  }

  bool get isEmpty => nameEn == null && nameRu == null && nameTm == null;

  /// Название на языке кассы, а если его не перевели — на любом другом:
  /// пустое место в составе хуже, чем слово не на том языке.
  String nameForLang(String lang) {
    final preferred = switch (lang) {
      'tm' => nameTm,
      'ru' => nameRu,
      'en' => nameEn,
      _ => null,
    };
    return preferred ?? nameRu ?? nameEn ?? nameTm ?? '';
  }

  /// `{ "items": [...] }` с бокса. Всё непонятное — пустой список: блок
  /// «Состав» тогда просто не рисуется.
  static List<DishCompositionItem> listFromResponse(Object? data) {
    final items = data is Map ? data['items'] : null;
    if (items is! List) return const [];
    return [for (final raw in items) ?DishCompositionItem.fromJson(raw)];
  }
}

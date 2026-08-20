import '../../models/promotion.dart';
import '../../providers/language_provider.dart';

/// A menu entity a promotion can be aimed at. Categories, dishes and combos
/// live in one list because the backend target accepts exactly one of
/// `categoryId` / `dishId` / `comboId`.
enum PickKind { category, dish, combo }

class PickEntity {
  const PickEntity({
    required this.id,
    required this.name,
    required this.kind,
    this.isMissing = false,
  });

  /// A target whose entity is no longer in the catalog (dish deleted or
  /// deactivated). Kept as a placeholder so editing an old promotion cannot
  /// silently drop targets on save — the admin has to resolve it explicitly.
  factory PickEntity.missing(PromotionTarget target) {
    final (id, kind) = switch (target) {
      PromotionTarget(dishId: final String id) => (id, PickKind.dish),
      PromotionTarget(categoryId: final String id) => (id, PickKind.category),
      PromotionTarget(comboId: final String id) => (id, PickKind.combo),
      _ => ('', PickKind.dish),
    };
    return PickEntity(id: id, name: '', kind: kind, isMissing: true);
  }

  final String id;
  final String name;
  final PickKind kind;
  final bool isMissing;

  String get kindLabel {
    final lang = LanguageProvider.instance.lang;
    return switch (kind) {
      PickKind.category => switch (lang) {
        'ru' => 'Категория',
        'tm' => 'Kategoriýa',
        _ => 'Category',
      },
      PickKind.dish => switch (lang) {
        'ru' => 'Блюдо',
        'tm' => 'Tagam',
        _ => 'Dish',
      },
      PickKind.combo => switch (lang) {
        'ru' => 'Комбо',
        'tm' => 'Kombo',
        _ => 'Combo',
      },
    };
  }

  String get label => '$kindLabel: $name';

  /// The target field this entity maps to in the API payload.
  Map<String, dynamic> get idPayload => switch (kind) {
    PickKind.dish => {'dishId': id},
    PickKind.category => {'categoryId': id},
    PickKind.combo => {'comboId': id},
  };
}

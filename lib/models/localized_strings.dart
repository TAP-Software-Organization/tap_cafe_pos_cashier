/// Helpers for parsing the bilingual/trilingual name & description fields
/// that the public menu catalog returns (`nameEn` / `nameRu` / `nameTm`).
class LocalizedStrings {
  const LocalizedStrings({
    this.name = '',
    this.nameTm,
    this.nameRu,
    this.nameEn,
    this.description,
    this.descriptionTm,
    this.descriptionRu,
    this.descriptionEn,
    this.ingredientsTm,
    this.ingredientsRu,
    this.ingredientsEn,
  });

  final String name;
  final String? nameTm;
  final String? nameRu;
  final String? nameEn;
  final String? description;
  final String? descriptionTm;
  final String? descriptionRu;
  final String? descriptionEn;

  /// Free-text ingredient list, per language like the rest of the copy.
  final String? ingredientsTm;
  final String? ingredientsRu;
  final String? ingredientsEn;

  /// Prefers a single `name` when present; otherwise Ru → En → Tm.
  factory LocalizedStrings.fromJson(Map<String, dynamic> json) {
    final nameTm = _stringOrNull(json['nameTm']);
    final nameRu = _stringOrNull(json['nameRu']);
    final nameEn = _stringOrNull(json['nameEn']);
    final legacyName = _stringOrNull(json['name']);

    final name = legacyName ?? nameRu ?? nameEn ?? nameTm ?? '';

    final descriptionTm = _stringOrNull(json['descriptionTm']);
    final descriptionRu = _stringOrNull(json['descriptionRu']);
    final descriptionEn = _stringOrNull(json['descriptionEn']);
    final legacyDescription = _stringOrNull(json['description']);

    final description =
        legacyDescription ?? descriptionRu ?? descriptionEn ?? descriptionTm;

    final ingredientsTm = _stringOrNull(json['ingredientsTm']);
    final ingredientsRu = _stringOrNull(json['ingredientsRu']);
    final ingredientsEn = _stringOrNull(json['ingredientsEn']);

    return LocalizedStrings(
      name: name,
      nameTm: nameTm,
      nameRu: nameRu,
      nameEn: nameEn,
      description: description,
      descriptionTm: descriptionTm,
      descriptionRu: descriptionRu,
      descriptionEn: descriptionEn,
      ingredientsTm: ingredientsTm,
      ingredientsRu: ingredientsRu,
      ingredientsEn: ingredientsEn,
    );
  }

  static String? _stringOrNull(dynamic value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

extension LocalizedIngredients on LocalizedStrings {
  /// Ingredients in [lang], falling back through the languages that are
  /// filled in. Empty when the dish has none — the caller hides the line.
  String? ingredientsFor(String lang) {
    final first = switch (lang) {
      'tm' => ingredientsTm,
      'en' => ingredientsEn,
      _ => ingredientsRu,
    };
    return first ?? ingredientsRu ?? ingredientsEn ?? ingredientsTm;
  }
}

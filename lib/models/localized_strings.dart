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
  });

  final String name;
  final String? nameTm;
  final String? nameRu;
  final String? nameEn;
  final String? description;
  final String? descriptionTm;
  final String? descriptionRu;
  final String? descriptionEn;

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

    return LocalizedStrings(
      name: name,
      nameTm: nameTm,
      nameRu: nameRu,
      nameEn: nameEn,
      description: description,
      descriptionTm: descriptionTm,
      descriptionRu: descriptionRu,
      descriptionEn: descriptionEn,
    );
  }

  static String? _stringOrNull(dynamic value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

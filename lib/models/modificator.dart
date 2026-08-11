import 'package:freezed_annotation/freezed_annotation.dart';

part 'modificator.freezed.dart';
part 'modificator.g.dart';

@freezed
class Modificator with _$Modificator {
  const factory Modificator({
    required int id,
    required String nameTm,
    required String nameRu,
    required String nameEn,
    required double price,
    @Default(true) bool isActive,
    String? name,
    String? createdAt,
    String? updatedAt,
  }) = _Modificator;

  factory Modificator.fromJson(Map<String, dynamic> json) =>
      _$ModificatorFromJson(json);
}

/// Snapshot of a modificator on an order item (no id, has name for lang).
@freezed
class ModificatorSnapshot with _$ModificatorSnapshot {
  const factory ModificatorSnapshot({
    required String nameTm,
    required String nameRu,
    required String nameEn,
    required double price,
    String? name,
  }) = _ModificatorSnapshot;

  factory ModificatorSnapshot.fromJson(Map<String, dynamic> json) =>
      _$ModificatorSnapshotFromJson(json);
}

extension ModificatorSnapshotNames on ModificatorSnapshot {
  String getNameForLang(String lang) {
    switch (lang) {
      case 'tm':
        return nameTm.trim().isNotEmpty ? nameTm : (name ?? nameEn);
      case 'ru':
        return nameRu.trim().isNotEmpty ? nameRu : (name ?? nameEn);
      case 'en':
        return nameEn.trim().isNotEmpty ? nameEn : (name ?? nameTm);
      default:
        return name ?? nameEn;
    }
  }
}

extension ModificatorNames on Modificator {
  String getNameForLang(String lang) {
    switch (lang) {
      case 'tm':
        return nameTm.trim().isNotEmpty ? nameTm : (name ?? nameEn);
      case 'ru':
        return nameRu.trim().isNotEmpty ? nameRu : (name ?? nameEn);
      case 'en':
        return nameEn.trim().isNotEmpty ? nameEn : (name ?? nameTm);
      default:
        return name ?? nameEn;
    }
  }
}

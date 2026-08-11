// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'modificator.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ModificatorImpl _$$ModificatorImplFromJson(Map<String, dynamic> json) =>
    _$ModificatorImpl(
      id: (json['id'] as num).toInt(),
      nameTm: json['nameTm'] as String,
      nameRu: json['nameRu'] as String,
      nameEn: json['nameEn'] as String,
      price: (json['price'] as num).toDouble(),
      isActive: json['isActive'] as bool? ?? true,
      name: json['name'] as String?,
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
    );

Map<String, dynamic> _$$ModificatorImplToJson(_$ModificatorImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'nameTm': instance.nameTm,
      'nameRu': instance.nameRu,
      'nameEn': instance.nameEn,
      'price': instance.price,
      'isActive': instance.isActive,
      'name': instance.name,
      'createdAt': instance.createdAt,
      'updatedAt': instance.updatedAt,
    };

_$ModificatorSnapshotImpl _$$ModificatorSnapshotImplFromJson(
  Map<String, dynamic> json,
) => _$ModificatorSnapshotImpl(
  nameTm: json['nameTm'] as String,
  nameRu: json['nameRu'] as String,
  nameEn: json['nameEn'] as String,
  price: (json['price'] as num).toDouble(),
  name: json['name'] as String?,
);

Map<String, dynamic> _$$ModificatorSnapshotImplToJson(
  _$ModificatorSnapshotImpl instance,
) => <String, dynamic>{
  'nameTm': instance.nameTm,
  'nameRu': instance.nameRu,
  'nameEn': instance.nameEn,
  'price': instance.price,
  'name': instance.name,
};

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dish_variant.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$DishVariantImpl _$$DishVariantImplFromJson(Map<String, dynamic> json) =>
    _$DishVariantImpl(
      id: json['id'] as String,
      nameEn: json['nameEn'] as String,
      nameRu: json['nameRu'] as String?,
      nameTm: json['nameTm'] as String?,
      priceDelta: (json['priceDelta'] as num?)?.toDouble() ?? 0,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$$DishVariantImplToJson(_$DishVariantImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'nameEn': instance.nameEn,
      'nameRu': instance.nameRu,
      'nameTm': instance.nameTm,
      'priceDelta': instance.priceDelta,
      'sortOrder': instance.sortOrder,
    };

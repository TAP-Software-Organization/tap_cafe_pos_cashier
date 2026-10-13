// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dish_variant.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$DishVariantImpl _$$DishVariantImplFromJson(Map<String, dynamic> json) =>
    _$DishVariantImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      priceDelta: (json['priceDelta'] as num?)?.toDouble() ?? 0,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$$DishVariantImplToJson(_$DishVariantImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'priceDelta': instance.priceDelta,
      'sortOrder': instance.sortOrder,
    };

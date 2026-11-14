// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CategoryImpl _$$CategoryImplFromJson(Map<String, dynamic> json) =>
    _$CategoryImpl(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      products: (json['products'] as List<dynamic>)
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList(),
      isAvailable: json['isAvailable'] as bool? ?? true,
      parentCategoryId: (json['parentCategoryId'] as num?)?.toInt(),
      imageUrl: json['imageUrl'] as String?,
      nameTm: json['nameTm'] as String?,
      nameRu: json['nameRu'] as String?,
      nameEn: json['nameEn'] as String?,
    );

Map<String, dynamic> _$$CategoryImplToJson(_$CategoryImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'products': instance.products,
      'isAvailable': instance.isAvailable,
      'parentCategoryId': instance.parentCategoryId,
      'imageUrl': instance.imageUrl,
      'nameTm': instance.nameTm,
      'nameRu': instance.nameRu,
      'nameEn': instance.nameEn,
    };

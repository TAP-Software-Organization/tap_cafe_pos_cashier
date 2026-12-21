// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ProductImpl _$$ProductImplFromJson(Map<String, dynamic> json) =>
    _$ProductImpl(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      imageUrl: json['imageUrl'] as String?,
      isAvailable: json['isAvailable'] as bool? ?? true,
      nameTm: json['nameTm'] as String?,
      nameRu: json['nameRu'] as String?,
      nameEn: json['nameEn'] as String?,
      nameTr: json['nameTr'] as String?,
      modificators:
          (json['modificators'] as List<dynamic>?)
              ?.map((e) => Modificator.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      hasTechCard: json['hasTechCard'] as bool? ?? true,
      variants:
          (json['variants'] as List<dynamic>?)
              ?.map((e) => DishVariant.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      promoPrice: (json['promoPrice'] as num?)?.toDouble(),
      promoDiscountPercent: (json['promoDiscountPercent'] as num?)?.toInt(),
      badge: json['badge'] == null
          ? null
          : PromoBadge.fromJson(json['badge'] as Map<String, dynamic>),
      offer: json['offer'] == null
          ? null
          : PromoBadge.fromJson(json['offer'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$$ProductImplToJson(_$ProductImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'price': instance.price,
      'imageUrl': instance.imageUrl,
      'isAvailable': instance.isAvailable,
      'nameTm': instance.nameTm,
      'nameRu': instance.nameRu,
      'nameEn': instance.nameEn,
      'nameTr': instance.nameTr,
      'modificators': instance.modificators,
      'hasTechCard': instance.hasTechCard,
      'variants': instance.variants,
      'promoPrice': instance.promoPrice,
      'promoDiscountPercent': instance.promoDiscountPercent,
      'badge': instance.badge,
      'offer': instance.offer,
    };

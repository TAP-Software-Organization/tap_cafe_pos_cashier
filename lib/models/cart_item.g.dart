// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CartItemImpl _$$CartItemImplFromJson(Map<String, dynamic> json) =>
    _$CartItemImpl(
      product: Product.fromJson(json['product'] as Map<String, dynamic>),
      quantity: (json['quantity'] as num).toInt(),
      modificatorIds:
          (json['modificatorIds'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
      variantId: json['variantId'] as String?,
      comboSlotSelections:
          (json['comboSlotSelections'] as List<dynamic>?)
              ?.map(
                (e) =>
                    CartComboSlotSelection.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );

Map<String, dynamic> _$$CartItemImplToJson(_$CartItemImpl instance) =>
    <String, dynamic>{
      'product': instance.product,
      'quantity': instance.quantity,
      'modificatorIds': instance.modificatorIds,
      'variantId': instance.variantId,
      'comboSlotSelections': instance.comboSlotSelections,
    };

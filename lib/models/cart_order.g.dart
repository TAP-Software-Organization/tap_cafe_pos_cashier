// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart_order.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CartOrderImpl _$$CartOrderImplFromJson(Map<String, dynamic> json) =>
    _$CartOrderImpl(
      items: (json['items'] as List<dynamic>)
          .map((e) => CartOrderItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      paymentMethod: json['paymentMethod'] as String,
      source: json['source'] as String,
      device: json['device'] as String,
      type: json['type'] as String,
      notes: json['notes'] as String?,
      deliveryPrice: (json['deliveryPrice'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$$CartOrderImplToJson(_$CartOrderImpl instance) =>
    <String, dynamic>{
      'items': instance.items,
      'paymentMethod': instance.paymentMethod,
      'source': instance.source,
      'device': instance.device,
      'type': instance.type,
      'notes': instance.notes,
      'deliveryPrice': instance.deliveryPrice,
    };

_$CartOrderItemImpl _$$CartOrderItemImplFromJson(Map<String, dynamic> json) =>
    _$CartOrderItemImpl(
      productId: (json['productId'] as num).toInt(),
      quantity: (json['quantity'] as num).toInt(),
      modificatorIds:
          (json['modificatorIds'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
    );

Map<String, dynamic> _$$CartOrderItemImplToJson(_$CartOrderItemImpl instance) =>
    <String, dynamic>{
      'productId': instance.productId,
      'quantity': instance.quantity,
      'modificatorIds': instance.modificatorIds,
    };

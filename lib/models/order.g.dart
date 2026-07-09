// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$OrderImpl _$$OrderImplFromJson(Map<String, dynamic> json) => _$OrderImpl(
  id: (json['id'] as num?)?.toInt(),
  orderNumber: (json['orderNumber'] as num?)?.toInt(),
  type: _orderTypeFromJson(json['type']),
  status: _orderStatusFromJson(json['status']),
  items: (json['items'] as List<dynamic>)
      .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
      .toList(),
  totalAmount: (json['totalAmount'] as num?)?.toDouble(),
  deliveryPrice: (json['deliveryPrice'] as num?)?.toDouble(),
  device: json['device'] as String?,
  notes: json['notes'] as String?,
  createdAt: json['createdAt'] == null
      ? null
      : DateTime.parse(json['createdAt'] as String),
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$$OrderImplToJson(_$OrderImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'orderNumber': instance.orderNumber,
      'type': _orderTypeToJson(instance.type),
      'status': _$OrderStatusEnumMap[instance.status]!,
      'items': instance.items,
      'totalAmount': instance.totalAmount,
      'deliveryPrice': instance.deliveryPrice,
      'device': instance.device,
      'notes': instance.notes,
      'createdAt': instance.createdAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };

const _$OrderStatusEnumMap = {
  OrderStatus.pending: 'pending',
  OrderStatus.accepted: 'accepted',
  OrderStatus.cancelled: 'cancelled',
};

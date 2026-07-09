// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'cart_order.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

CartOrder _$CartOrderFromJson(Map<String, dynamic> json) {
  return _CartOrder.fromJson(json);
}

/// @nodoc
mixin _$CartOrder {
  List<CartOrderItem> get items => throw _privateConstructorUsedError;
  String get paymentMethod => throw _privateConstructorUsedError;
  String get source => throw _privateConstructorUsedError;
  String get device => throw _privateConstructorUsedError;
  String get type => throw _privateConstructorUsedError;
  String? get notes => throw _privateConstructorUsedError;
  double? get deliveryPrice => throw _privateConstructorUsedError;

  /// Serializes this CartOrder to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CartOrder
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CartOrderCopyWith<CartOrder> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CartOrderCopyWith<$Res> {
  factory $CartOrderCopyWith(CartOrder value, $Res Function(CartOrder) then) =
      _$CartOrderCopyWithImpl<$Res, CartOrder>;
  @useResult
  $Res call({
    List<CartOrderItem> items,
    String paymentMethod,
    String source,
    String device,
    String type,
    String? notes,
    double? deliveryPrice,
  });
}

/// @nodoc
class _$CartOrderCopyWithImpl<$Res, $Val extends CartOrder>
    implements $CartOrderCopyWith<$Res> {
  _$CartOrderCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CartOrder
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? items = null,
    Object? paymentMethod = null,
    Object? source = null,
    Object? device = null,
    Object? type = null,
    Object? notes = freezed,
    Object? deliveryPrice = freezed,
  }) {
    return _then(
      _value.copyWith(
            items: null == items
                ? _value.items
                : items // ignore: cast_nullable_to_non_nullable
                      as List<CartOrderItem>,
            paymentMethod: null == paymentMethod
                ? _value.paymentMethod
                : paymentMethod // ignore: cast_nullable_to_non_nullable
                      as String,
            source: null == source
                ? _value.source
                : source // ignore: cast_nullable_to_non_nullable
                      as String,
            device: null == device
                ? _value.device
                : device // ignore: cast_nullable_to_non_nullable
                      as String,
            type: null == type
                ? _value.type
                : type // ignore: cast_nullable_to_non_nullable
                      as String,
            notes: freezed == notes
                ? _value.notes
                : notes // ignore: cast_nullable_to_non_nullable
                      as String?,
            deliveryPrice: freezed == deliveryPrice
                ? _value.deliveryPrice
                : deliveryPrice // ignore: cast_nullable_to_non_nullable
                      as double?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$CartOrderImplCopyWith<$Res>
    implements $CartOrderCopyWith<$Res> {
  factory _$$CartOrderImplCopyWith(
    _$CartOrderImpl value,
    $Res Function(_$CartOrderImpl) then,
  ) = __$$CartOrderImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    List<CartOrderItem> items,
    String paymentMethod,
    String source,
    String device,
    String type,
    String? notes,
    double? deliveryPrice,
  });
}

/// @nodoc
class __$$CartOrderImplCopyWithImpl<$Res>
    extends _$CartOrderCopyWithImpl<$Res, _$CartOrderImpl>
    implements _$$CartOrderImplCopyWith<$Res> {
  __$$CartOrderImplCopyWithImpl(
    _$CartOrderImpl _value,
    $Res Function(_$CartOrderImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CartOrder
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? items = null,
    Object? paymentMethod = null,
    Object? source = null,
    Object? device = null,
    Object? type = null,
    Object? notes = freezed,
    Object? deliveryPrice = freezed,
  }) {
    return _then(
      _$CartOrderImpl(
        items: null == items
            ? _value._items
            : items // ignore: cast_nullable_to_non_nullable
                  as List<CartOrderItem>,
        paymentMethod: null == paymentMethod
            ? _value.paymentMethod
            : paymentMethod // ignore: cast_nullable_to_non_nullable
                  as String,
        source: null == source
            ? _value.source
            : source // ignore: cast_nullable_to_non_nullable
                  as String,
        device: null == device
            ? _value.device
            : device // ignore: cast_nullable_to_non_nullable
                  as String,
        type: null == type
            ? _value.type
            : type // ignore: cast_nullable_to_non_nullable
                  as String,
        notes: freezed == notes
            ? _value.notes
            : notes // ignore: cast_nullable_to_non_nullable
                  as String?,
        deliveryPrice: freezed == deliveryPrice
            ? _value.deliveryPrice
            : deliveryPrice // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$CartOrderImpl implements _CartOrder {
  const _$CartOrderImpl({
    required final List<CartOrderItem> items,
    required this.paymentMethod,
    required this.source,
    required this.device,
    required this.type,
    this.notes,
    this.deliveryPrice,
  }) : _items = items;

  factory _$CartOrderImpl.fromJson(Map<String, dynamic> json) =>
      _$$CartOrderImplFromJson(json);

  final List<CartOrderItem> _items;
  @override
  List<CartOrderItem> get items {
    if (_items is EqualUnmodifiableListView) return _items;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_items);
  }

  @override
  final String paymentMethod;
  @override
  final String source;
  @override
  final String device;
  @override
  final String type;
  @override
  final String? notes;
  @override
  final double? deliveryPrice;

  @override
  String toString() {
    return 'CartOrder(items: $items, paymentMethod: $paymentMethod, source: $source, device: $device, type: $type, notes: $notes, deliveryPrice: $deliveryPrice)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CartOrderImpl &&
            const DeepCollectionEquality().equals(other._items, _items) &&
            (identical(other.paymentMethod, paymentMethod) ||
                other.paymentMethod == paymentMethod) &&
            (identical(other.source, source) || other.source == source) &&
            (identical(other.device, device) || other.device == device) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.notes, notes) || other.notes == notes) &&
            (identical(other.deliveryPrice, deliveryPrice) ||
                other.deliveryPrice == deliveryPrice));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    const DeepCollectionEquality().hash(_items),
    paymentMethod,
    source,
    device,
    type,
    notes,
    deliveryPrice,
  );

  /// Create a copy of CartOrder
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CartOrderImplCopyWith<_$CartOrderImpl> get copyWith =>
      __$$CartOrderImplCopyWithImpl<_$CartOrderImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$CartOrderImplToJson(this);
  }
}

abstract class _CartOrder implements CartOrder {
  const factory _CartOrder({
    required final List<CartOrderItem> items,
    required final String paymentMethod,
    required final String source,
    required final String device,
    required final String type,
    final String? notes,
    final double? deliveryPrice,
  }) = _$CartOrderImpl;

  factory _CartOrder.fromJson(Map<String, dynamic> json) =
      _$CartOrderImpl.fromJson;

  @override
  List<CartOrderItem> get items;
  @override
  String get paymentMethod;
  @override
  String get source;
  @override
  String get device;
  @override
  String get type;
  @override
  String? get notes;
  @override
  double? get deliveryPrice;

  /// Create a copy of CartOrder
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CartOrderImplCopyWith<_$CartOrderImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

CartOrderItem _$CartOrderItemFromJson(Map<String, dynamic> json) {
  return _CartOrderItem.fromJson(json);
}

/// @nodoc
mixin _$CartOrderItem {
  int get productId => throw _privateConstructorUsedError;
  int get quantity => throw _privateConstructorUsedError;
  List<int> get modificatorIds => throw _privateConstructorUsedError;

  /// Serializes this CartOrderItem to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CartOrderItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CartOrderItemCopyWith<CartOrderItem> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CartOrderItemCopyWith<$Res> {
  factory $CartOrderItemCopyWith(
    CartOrderItem value,
    $Res Function(CartOrderItem) then,
  ) = _$CartOrderItemCopyWithImpl<$Res, CartOrderItem>;
  @useResult
  $Res call({int productId, int quantity, List<int> modificatorIds});
}

/// @nodoc
class _$CartOrderItemCopyWithImpl<$Res, $Val extends CartOrderItem>
    implements $CartOrderItemCopyWith<$Res> {
  _$CartOrderItemCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CartOrderItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? productId = null,
    Object? quantity = null,
    Object? modificatorIds = null,
  }) {
    return _then(
      _value.copyWith(
            productId: null == productId
                ? _value.productId
                : productId // ignore: cast_nullable_to_non_nullable
                      as int,
            quantity: null == quantity
                ? _value.quantity
                : quantity // ignore: cast_nullable_to_non_nullable
                      as int,
            modificatorIds: null == modificatorIds
                ? _value.modificatorIds
                : modificatorIds // ignore: cast_nullable_to_non_nullable
                      as List<int>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$CartOrderItemImplCopyWith<$Res>
    implements $CartOrderItemCopyWith<$Res> {
  factory _$$CartOrderItemImplCopyWith(
    _$CartOrderItemImpl value,
    $Res Function(_$CartOrderItemImpl) then,
  ) = __$$CartOrderItemImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({int productId, int quantity, List<int> modificatorIds});
}

/// @nodoc
class __$$CartOrderItemImplCopyWithImpl<$Res>
    extends _$CartOrderItemCopyWithImpl<$Res, _$CartOrderItemImpl>
    implements _$$CartOrderItemImplCopyWith<$Res> {
  __$$CartOrderItemImplCopyWithImpl(
    _$CartOrderItemImpl _value,
    $Res Function(_$CartOrderItemImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CartOrderItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? productId = null,
    Object? quantity = null,
    Object? modificatorIds = null,
  }) {
    return _then(
      _$CartOrderItemImpl(
        productId: null == productId
            ? _value.productId
            : productId // ignore: cast_nullable_to_non_nullable
                  as int,
        quantity: null == quantity
            ? _value.quantity
            : quantity // ignore: cast_nullable_to_non_nullable
                  as int,
        modificatorIds: null == modificatorIds
            ? _value._modificatorIds
            : modificatorIds // ignore: cast_nullable_to_non_nullable
                  as List<int>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$CartOrderItemImpl implements _CartOrderItem {
  const _$CartOrderItemImpl({
    required this.productId,
    required this.quantity,
    final List<int> modificatorIds = const [],
  }) : _modificatorIds = modificatorIds;

  factory _$CartOrderItemImpl.fromJson(Map<String, dynamic> json) =>
      _$$CartOrderItemImplFromJson(json);

  @override
  final int productId;
  @override
  final int quantity;
  final List<int> _modificatorIds;
  @override
  @JsonKey()
  List<int> get modificatorIds {
    if (_modificatorIds is EqualUnmodifiableListView) return _modificatorIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_modificatorIds);
  }

  @override
  String toString() {
    return 'CartOrderItem(productId: $productId, quantity: $quantity, modificatorIds: $modificatorIds)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CartOrderItemImpl &&
            (identical(other.productId, productId) ||
                other.productId == productId) &&
            (identical(other.quantity, quantity) ||
                other.quantity == quantity) &&
            const DeepCollectionEquality().equals(
              other._modificatorIds,
              _modificatorIds,
            ));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    productId,
    quantity,
    const DeepCollectionEquality().hash(_modificatorIds),
  );

  /// Create a copy of CartOrderItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CartOrderItemImplCopyWith<_$CartOrderItemImpl> get copyWith =>
      __$$CartOrderItemImplCopyWithImpl<_$CartOrderItemImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$CartOrderItemImplToJson(this);
  }
}

abstract class _CartOrderItem implements CartOrderItem {
  const factory _CartOrderItem({
    required final int productId,
    required final int quantity,
    final List<int> modificatorIds,
  }) = _$CartOrderItemImpl;

  factory _CartOrderItem.fromJson(Map<String, dynamic> json) =
      _$CartOrderItemImpl.fromJson;

  @override
  int get productId;
  @override
  int get quantity;
  @override
  List<int> get modificatorIds;

  /// Create a copy of CartOrderItem
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CartOrderItemImplCopyWith<_$CartOrderItemImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

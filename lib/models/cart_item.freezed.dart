// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'cart_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

CartItem _$CartItemFromJson(Map<String, dynamic> json) {
  return _CartItem.fromJson(json);
}

/// @nodoc
mixin _$CartItem {
  Product get product => throw _privateConstructorUsedError;
  int get quantity => throw _privateConstructorUsedError;
  List<int> get modificatorIds => throw _privateConstructorUsedError;

  /// Which portion of the dish, by its own id. Null for a dish sold one way
  /// only. Two lines of the same dish in different sizes are two lines.
  String? get variantId => throw _privateConstructorUsedError;

  /// Selected dishes per combo slot. Empty for regular dishes.
  List<CartComboSlotSelection> get comboSlotSelections =>
      throw _privateConstructorUsedError;

  /// Serializes this CartItem to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CartItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CartItemCopyWith<CartItem> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CartItemCopyWith<$Res> {
  factory $CartItemCopyWith(CartItem value, $Res Function(CartItem) then) =
      _$CartItemCopyWithImpl<$Res, CartItem>;
  @useResult
  $Res call({
    Product product,
    int quantity,
    List<int> modificatorIds,
    String? variantId,
    List<CartComboSlotSelection> comboSlotSelections,
  });

  $ProductCopyWith<$Res> get product;
}

/// @nodoc
class _$CartItemCopyWithImpl<$Res, $Val extends CartItem>
    implements $CartItemCopyWith<$Res> {
  _$CartItemCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CartItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? product = null,
    Object? quantity = null,
    Object? modificatorIds = null,
    Object? variantId = freezed,
    Object? comboSlotSelections = null,
  }) {
    return _then(
      _value.copyWith(
            product: null == product
                ? _value.product
                : product // ignore: cast_nullable_to_non_nullable
                      as Product,
            quantity: null == quantity
                ? _value.quantity
                : quantity // ignore: cast_nullable_to_non_nullable
                      as int,
            modificatorIds: null == modificatorIds
                ? _value.modificatorIds
                : modificatorIds // ignore: cast_nullable_to_non_nullable
                      as List<int>,
            variantId: freezed == variantId
                ? _value.variantId
                : variantId // ignore: cast_nullable_to_non_nullable
                      as String?,
            comboSlotSelections: null == comboSlotSelections
                ? _value.comboSlotSelections
                : comboSlotSelections // ignore: cast_nullable_to_non_nullable
                      as List<CartComboSlotSelection>,
          )
          as $Val,
    );
  }

  /// Create a copy of CartItem
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ProductCopyWith<$Res> get product {
    return $ProductCopyWith<$Res>(_value.product, (value) {
      return _then(_value.copyWith(product: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$CartItemImplCopyWith<$Res>
    implements $CartItemCopyWith<$Res> {
  factory _$$CartItemImplCopyWith(
    _$CartItemImpl value,
    $Res Function(_$CartItemImpl) then,
  ) = __$$CartItemImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    Product product,
    int quantity,
    List<int> modificatorIds,
    String? variantId,
    List<CartComboSlotSelection> comboSlotSelections,
  });

  @override
  $ProductCopyWith<$Res> get product;
}

/// @nodoc
class __$$CartItemImplCopyWithImpl<$Res>
    extends _$CartItemCopyWithImpl<$Res, _$CartItemImpl>
    implements _$$CartItemImplCopyWith<$Res> {
  __$$CartItemImplCopyWithImpl(
    _$CartItemImpl _value,
    $Res Function(_$CartItemImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CartItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? product = null,
    Object? quantity = null,
    Object? modificatorIds = null,
    Object? variantId = freezed,
    Object? comboSlotSelections = null,
  }) {
    return _then(
      _$CartItemImpl(
        product: null == product
            ? _value.product
            : product // ignore: cast_nullable_to_non_nullable
                  as Product,
        quantity: null == quantity
            ? _value.quantity
            : quantity // ignore: cast_nullable_to_non_nullable
                  as int,
        modificatorIds: null == modificatorIds
            ? _value._modificatorIds
            : modificatorIds // ignore: cast_nullable_to_non_nullable
                  as List<int>,
        variantId: freezed == variantId
            ? _value.variantId
            : variantId // ignore: cast_nullable_to_non_nullable
                  as String?,
        comboSlotSelections: null == comboSlotSelections
            ? _value._comboSlotSelections
            : comboSlotSelections // ignore: cast_nullable_to_non_nullable
                  as List<CartComboSlotSelection>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$CartItemImpl implements _CartItem {
  const _$CartItemImpl({
    required this.product,
    required this.quantity,
    final List<int> modificatorIds = const [],
    this.variantId,
    final List<CartComboSlotSelection> comboSlotSelections = const [],
  }) : _modificatorIds = modificatorIds,
       _comboSlotSelections = comboSlotSelections;

  factory _$CartItemImpl.fromJson(Map<String, dynamic> json) =>
      _$$CartItemImplFromJson(json);

  @override
  final Product product;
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

  /// Which portion of the dish, by its own id. Null for a dish sold one way
  /// only. Two lines of the same dish in different sizes are two lines.
  @override
  final String? variantId;

  /// Selected dishes per combo slot. Empty for regular dishes.
  final List<CartComboSlotSelection> _comboSlotSelections;

  /// Selected dishes per combo slot. Empty for regular dishes.
  @override
  @JsonKey()
  List<CartComboSlotSelection> get comboSlotSelections {
    if (_comboSlotSelections is EqualUnmodifiableListView)
      return _comboSlotSelections;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_comboSlotSelections);
  }

  @override
  String toString() {
    return 'CartItem(product: $product, quantity: $quantity, modificatorIds: $modificatorIds, variantId: $variantId, comboSlotSelections: $comboSlotSelections)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CartItemImpl &&
            (identical(other.product, product) || other.product == product) &&
            (identical(other.quantity, quantity) ||
                other.quantity == quantity) &&
            const DeepCollectionEquality().equals(
              other._modificatorIds,
              _modificatorIds,
            ) &&
            (identical(other.variantId, variantId) ||
                other.variantId == variantId) &&
            const DeepCollectionEquality().equals(
              other._comboSlotSelections,
              _comboSlotSelections,
            ));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    product,
    quantity,
    const DeepCollectionEquality().hash(_modificatorIds),
    variantId,
    const DeepCollectionEquality().hash(_comboSlotSelections),
  );

  /// Create a copy of CartItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CartItemImplCopyWith<_$CartItemImpl> get copyWith =>
      __$$CartItemImplCopyWithImpl<_$CartItemImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$CartItemImplToJson(this);
  }
}

abstract class _CartItem implements CartItem {
  const factory _CartItem({
    required final Product product,
    required final int quantity,
    final List<int> modificatorIds,
    final String? variantId,
    final List<CartComboSlotSelection> comboSlotSelections,
  }) = _$CartItemImpl;

  factory _CartItem.fromJson(Map<String, dynamic> json) =
      _$CartItemImpl.fromJson;

  @override
  Product get product;
  @override
  int get quantity;
  @override
  List<int> get modificatorIds;

  /// Which portion of the dish, by its own id. Null for a dish sold one way
  /// only. Two lines of the same dish in different sizes are two lines.
  @override
  String? get variantId;

  /// Selected dishes per combo slot. Empty for regular dishes.
  @override
  List<CartComboSlotSelection> get comboSlotSelections;

  /// Create a copy of CartItem
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CartItemImplCopyWith<_$CartItemImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

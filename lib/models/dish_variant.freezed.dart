// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'dish_variant.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

DishVariant _$DishVariantFromJson(Map<String, dynamic> json) {
  return _DishVariant.fromJson(json);
}

/// @nodoc
mixin _$DishVariant {
  String get id => throw _privateConstructorUsedError;

  /// The base name every screen falls back to.
  String get nameEn => throw _privateConstructorUsedError;
  String? get nameRu => throw _privateConstructorUsedError;
  String? get nameTm => throw _privateConstructorUsedError;
  double get priceDelta => throw _privateConstructorUsedError;
  int get sortOrder => throw _privateConstructorUsedError;

  /// Serializes this DishVariant to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of DishVariant
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $DishVariantCopyWith<DishVariant> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DishVariantCopyWith<$Res> {
  factory $DishVariantCopyWith(
    DishVariant value,
    $Res Function(DishVariant) then,
  ) = _$DishVariantCopyWithImpl<$Res, DishVariant>;
  @useResult
  $Res call({
    String id,
    String nameEn,
    String? nameRu,
    String? nameTm,
    double priceDelta,
    int sortOrder,
  });
}

/// @nodoc
class _$DishVariantCopyWithImpl<$Res, $Val extends DishVariant>
    implements $DishVariantCopyWith<$Res> {
  _$DishVariantCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of DishVariant
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? nameEn = null,
    Object? nameRu = freezed,
    Object? nameTm = freezed,
    Object? priceDelta = null,
    Object? sortOrder = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            nameEn: null == nameEn
                ? _value.nameEn
                : nameEn // ignore: cast_nullable_to_non_nullable
                      as String,
            nameRu: freezed == nameRu
                ? _value.nameRu
                : nameRu // ignore: cast_nullable_to_non_nullable
                      as String?,
            nameTm: freezed == nameTm
                ? _value.nameTm
                : nameTm // ignore: cast_nullable_to_non_nullable
                      as String?,
            priceDelta: null == priceDelta
                ? _value.priceDelta
                : priceDelta // ignore: cast_nullable_to_non_nullable
                      as double,
            sortOrder: null == sortOrder
                ? _value.sortOrder
                : sortOrder // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$DishVariantImplCopyWith<$Res>
    implements $DishVariantCopyWith<$Res> {
  factory _$$DishVariantImplCopyWith(
    _$DishVariantImpl value,
    $Res Function(_$DishVariantImpl) then,
  ) = __$$DishVariantImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String nameEn,
    String? nameRu,
    String? nameTm,
    double priceDelta,
    int sortOrder,
  });
}

/// @nodoc
class __$$DishVariantImplCopyWithImpl<$Res>
    extends _$DishVariantCopyWithImpl<$Res, _$DishVariantImpl>
    implements _$$DishVariantImplCopyWith<$Res> {
  __$$DishVariantImplCopyWithImpl(
    _$DishVariantImpl _value,
    $Res Function(_$DishVariantImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of DishVariant
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? nameEn = null,
    Object? nameRu = freezed,
    Object? nameTm = freezed,
    Object? priceDelta = null,
    Object? sortOrder = null,
  }) {
    return _then(
      _$DishVariantImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        nameEn: null == nameEn
            ? _value.nameEn
            : nameEn // ignore: cast_nullable_to_non_nullable
                  as String,
        nameRu: freezed == nameRu
            ? _value.nameRu
            : nameRu // ignore: cast_nullable_to_non_nullable
                  as String?,
        nameTm: freezed == nameTm
            ? _value.nameTm
            : nameTm // ignore: cast_nullable_to_non_nullable
                  as String?,
        priceDelta: null == priceDelta
            ? _value.priceDelta
            : priceDelta // ignore: cast_nullable_to_non_nullable
                  as double,
        sortOrder: null == sortOrder
            ? _value.sortOrder
            : sortOrder // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$DishVariantImpl implements _DishVariant {
  const _$DishVariantImpl({
    required this.id,
    required this.nameEn,
    this.nameRu,
    this.nameTm,
    this.priceDelta = 0,
    this.sortOrder = 0,
  });

  factory _$DishVariantImpl.fromJson(Map<String, dynamic> json) =>
      _$$DishVariantImplFromJson(json);

  @override
  final String id;

  /// The base name every screen falls back to.
  @override
  final String nameEn;
  @override
  final String? nameRu;
  @override
  final String? nameTm;
  @override
  @JsonKey()
  final double priceDelta;
  @override
  @JsonKey()
  final int sortOrder;

  @override
  String toString() {
    return 'DishVariant(id: $id, nameEn: $nameEn, nameRu: $nameRu, nameTm: $nameTm, priceDelta: $priceDelta, sortOrder: $sortOrder)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DishVariantImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.nameEn, nameEn) || other.nameEn == nameEn) &&
            (identical(other.nameRu, nameRu) || other.nameRu == nameRu) &&
            (identical(other.nameTm, nameTm) || other.nameTm == nameTm) &&
            (identical(other.priceDelta, priceDelta) ||
                other.priceDelta == priceDelta) &&
            (identical(other.sortOrder, sortOrder) ||
                other.sortOrder == sortOrder));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    nameEn,
    nameRu,
    nameTm,
    priceDelta,
    sortOrder,
  );

  /// Create a copy of DishVariant
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$DishVariantImplCopyWith<_$DishVariantImpl> get copyWith =>
      __$$DishVariantImplCopyWithImpl<_$DishVariantImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$DishVariantImplToJson(this);
  }
}

abstract class _DishVariant implements DishVariant {
  const factory _DishVariant({
    required final String id,
    required final String nameEn,
    final String? nameRu,
    final String? nameTm,
    final double priceDelta,
    final int sortOrder,
  }) = _$DishVariantImpl;

  factory _DishVariant.fromJson(Map<String, dynamic> json) =
      _$DishVariantImpl.fromJson;

  @override
  String get id;

  /// The base name every screen falls back to.
  @override
  String get nameEn;
  @override
  String? get nameRu;
  @override
  String? get nameTm;
  @override
  double get priceDelta;
  @override
  int get sortOrder;

  /// Create a copy of DishVariant
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$DishVariantImplCopyWith<_$DishVariantImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

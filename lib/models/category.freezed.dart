// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'category.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Category _$CategoryFromJson(Map<String, dynamic> json) {
  return _Category.fromJson(json);
}

/// @nodoc
mixin _$Category {
  int get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  List<Product> get products => throw _privateConstructorUsedError;
  bool get isAvailable => throw _privateConstructorUsedError;

  /// The folder this category sits in, or null at the top level. A category
  /// is a folder because categories point at it, not because of a flag —
  /// see the backends' `category-folders`.
  int? get parentCategoryId => throw _privateConstructorUsedError;

  /// The folder's picture. A folder is a screen the guest taps into, so it
  /// is shown as a card and needs one; an ordinary category rarely has it.
  String? get imageUrl => throw _privateConstructorUsedError;
  String? get nameTm => throw _privateConstructorUsedError;
  String? get nameRu => throw _privateConstructorUsedError;
  String? get nameEn =>
      throw _privateConstructorUsedError; // buy_x_get_y offers for a virtual "Promotions" category (cards, not
  // products). Built manually from the catalog, not part of JSON.
  @JsonKey(includeFromJson: false, includeToJson: false)
  List<MenuPromotion> get promotions => throw _privateConstructorUsedError;

  /// What covers the whole section — for the pill on its tab. Built from
  /// the catalog, like [promotions] above.
  @JsonKey(includeFromJson: false, includeToJson: false)
  List<PromoBadge> get sectionOffers => throw _privateConstructorUsedError;

  /// Serializes this Category to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Category
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CategoryCopyWith<Category> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CategoryCopyWith<$Res> {
  factory $CategoryCopyWith(Category value, $Res Function(Category) then) =
      _$CategoryCopyWithImpl<$Res, Category>;
  @useResult
  $Res call({
    int id,
    String name,
    List<Product> products,
    bool isAvailable,
    int? parentCategoryId,
    String? imageUrl,
    String? nameTm,
    String? nameRu,
    String? nameEn,
    @JsonKey(includeFromJson: false, includeToJson: false)
    List<MenuPromotion> promotions,
    @JsonKey(includeFromJson: false, includeToJson: false)
    List<PromoBadge> sectionOffers,
  });
}

/// @nodoc
class _$CategoryCopyWithImpl<$Res, $Val extends Category>
    implements $CategoryCopyWith<$Res> {
  _$CategoryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Category
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? products = null,
    Object? isAvailable = null,
    Object? parentCategoryId = freezed,
    Object? imageUrl = freezed,
    Object? nameTm = freezed,
    Object? nameRu = freezed,
    Object? nameEn = freezed,
    Object? promotions = null,
    Object? sectionOffers = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as int,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            products: null == products
                ? _value.products
                : products // ignore: cast_nullable_to_non_nullable
                      as List<Product>,
            isAvailable: null == isAvailable
                ? _value.isAvailable
                : isAvailable // ignore: cast_nullable_to_non_nullable
                      as bool,
            parentCategoryId: freezed == parentCategoryId
                ? _value.parentCategoryId
                : parentCategoryId // ignore: cast_nullable_to_non_nullable
                      as int?,
            imageUrl: freezed == imageUrl
                ? _value.imageUrl
                : imageUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            nameTm: freezed == nameTm
                ? _value.nameTm
                : nameTm // ignore: cast_nullable_to_non_nullable
                      as String?,
            nameRu: freezed == nameRu
                ? _value.nameRu
                : nameRu // ignore: cast_nullable_to_non_nullable
                      as String?,
            nameEn: freezed == nameEn
                ? _value.nameEn
                : nameEn // ignore: cast_nullable_to_non_nullable
                      as String?,
            promotions: null == promotions
                ? _value.promotions
                : promotions // ignore: cast_nullable_to_non_nullable
                      as List<MenuPromotion>,
            sectionOffers: null == sectionOffers
                ? _value.sectionOffers
                : sectionOffers // ignore: cast_nullable_to_non_nullable
                      as List<PromoBadge>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$CategoryImplCopyWith<$Res>
    implements $CategoryCopyWith<$Res> {
  factory _$$CategoryImplCopyWith(
    _$CategoryImpl value,
    $Res Function(_$CategoryImpl) then,
  ) = __$$CategoryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int id,
    String name,
    List<Product> products,
    bool isAvailable,
    int? parentCategoryId,
    String? imageUrl,
    String? nameTm,
    String? nameRu,
    String? nameEn,
    @JsonKey(includeFromJson: false, includeToJson: false)
    List<MenuPromotion> promotions,
    @JsonKey(includeFromJson: false, includeToJson: false)
    List<PromoBadge> sectionOffers,
  });
}

/// @nodoc
class __$$CategoryImplCopyWithImpl<$Res>
    extends _$CategoryCopyWithImpl<$Res, _$CategoryImpl>
    implements _$$CategoryImplCopyWith<$Res> {
  __$$CategoryImplCopyWithImpl(
    _$CategoryImpl _value,
    $Res Function(_$CategoryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Category
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? products = null,
    Object? isAvailable = null,
    Object? parentCategoryId = freezed,
    Object? imageUrl = freezed,
    Object? nameTm = freezed,
    Object? nameRu = freezed,
    Object? nameEn = freezed,
    Object? promotions = null,
    Object? sectionOffers = null,
  }) {
    return _then(
      _$CategoryImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        products: null == products
            ? _value._products
            : products // ignore: cast_nullable_to_non_nullable
                  as List<Product>,
        isAvailable: null == isAvailable
            ? _value.isAvailable
            : isAvailable // ignore: cast_nullable_to_non_nullable
                  as bool,
        parentCategoryId: freezed == parentCategoryId
            ? _value.parentCategoryId
            : parentCategoryId // ignore: cast_nullable_to_non_nullable
                  as int?,
        imageUrl: freezed == imageUrl
            ? _value.imageUrl
            : imageUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        nameTm: freezed == nameTm
            ? _value.nameTm
            : nameTm // ignore: cast_nullable_to_non_nullable
                  as String?,
        nameRu: freezed == nameRu
            ? _value.nameRu
            : nameRu // ignore: cast_nullable_to_non_nullable
                  as String?,
        nameEn: freezed == nameEn
            ? _value.nameEn
            : nameEn // ignore: cast_nullable_to_non_nullable
                  as String?,
        promotions: null == promotions
            ? _value._promotions
            : promotions // ignore: cast_nullable_to_non_nullable
                  as List<MenuPromotion>,
        sectionOffers: null == sectionOffers
            ? _value._sectionOffers
            : sectionOffers // ignore: cast_nullable_to_non_nullable
                  as List<PromoBadge>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$CategoryImpl implements _Category {
  const _$CategoryImpl({
    required this.id,
    required this.name,
    required final List<Product> products,
    this.isAvailable = true,
    this.parentCategoryId,
    this.imageUrl,
    this.nameTm,
    this.nameRu,
    this.nameEn,
    @JsonKey(includeFromJson: false, includeToJson: false)
    final List<MenuPromotion> promotions = const <MenuPromotion>[],
    @JsonKey(includeFromJson: false, includeToJson: false)
    final List<PromoBadge> sectionOffers = const <PromoBadge>[],
  }) : _products = products,
       _promotions = promotions,
       _sectionOffers = sectionOffers;

  factory _$CategoryImpl.fromJson(Map<String, dynamic> json) =>
      _$$CategoryImplFromJson(json);

  @override
  final int id;
  @override
  final String name;
  final List<Product> _products;
  @override
  List<Product> get products {
    if (_products is EqualUnmodifiableListView) return _products;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_products);
  }

  @override
  @JsonKey()
  final bool isAvailable;

  /// The folder this category sits in, or null at the top level. A category
  /// is a folder because categories point at it, not because of a flag —
  /// see the backends' `category-folders`.
  @override
  final int? parentCategoryId;

  /// The folder's picture. A folder is a screen the guest taps into, so it
  /// is shown as a card and needs one; an ordinary category rarely has it.
  @override
  final String? imageUrl;
  @override
  final String? nameTm;
  @override
  final String? nameRu;
  @override
  final String? nameEn;
  // buy_x_get_y offers for a virtual "Promotions" category (cards, not
  // products). Built manually from the catalog, not part of JSON.
  final List<MenuPromotion> _promotions;
  // buy_x_get_y offers for a virtual "Promotions" category (cards, not
  // products). Built manually from the catalog, not part of JSON.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  List<MenuPromotion> get promotions {
    if (_promotions is EqualUnmodifiableListView) return _promotions;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_promotions);
  }

  /// What covers the whole section — for the pill on its tab. Built from
  /// the catalog, like [promotions] above.
  final List<PromoBadge> _sectionOffers;

  /// What covers the whole section — for the pill on its tab. Built from
  /// the catalog, like [promotions] above.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  List<PromoBadge> get sectionOffers {
    if (_sectionOffers is EqualUnmodifiableListView) return _sectionOffers;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_sectionOffers);
  }

  @override
  String toString() {
    return 'Category(id: $id, name: $name, products: $products, isAvailable: $isAvailable, parentCategoryId: $parentCategoryId, imageUrl: $imageUrl, nameTm: $nameTm, nameRu: $nameRu, nameEn: $nameEn, promotions: $promotions, sectionOffers: $sectionOffers)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CategoryImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            const DeepCollectionEquality().equals(other._products, _products) &&
            (identical(other.isAvailable, isAvailable) ||
                other.isAvailable == isAvailable) &&
            (identical(other.parentCategoryId, parentCategoryId) ||
                other.parentCategoryId == parentCategoryId) &&
            (identical(other.imageUrl, imageUrl) ||
                other.imageUrl == imageUrl) &&
            (identical(other.nameTm, nameTm) || other.nameTm == nameTm) &&
            (identical(other.nameRu, nameRu) || other.nameRu == nameRu) &&
            (identical(other.nameEn, nameEn) || other.nameEn == nameEn) &&
            const DeepCollectionEquality().equals(
              other._promotions,
              _promotions,
            ) &&
            const DeepCollectionEquality().equals(
              other._sectionOffers,
              _sectionOffers,
            ));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    name,
    const DeepCollectionEquality().hash(_products),
    isAvailable,
    parentCategoryId,
    imageUrl,
    nameTm,
    nameRu,
    nameEn,
    const DeepCollectionEquality().hash(_promotions),
    const DeepCollectionEquality().hash(_sectionOffers),
  );

  /// Create a copy of Category
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CategoryImplCopyWith<_$CategoryImpl> get copyWith =>
      __$$CategoryImplCopyWithImpl<_$CategoryImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$CategoryImplToJson(this);
  }
}

abstract class _Category implements Category {
  const factory _Category({
    required final int id,
    required final String name,
    required final List<Product> products,
    final bool isAvailable,
    final int? parentCategoryId,
    final String? imageUrl,
    final String? nameTm,
    final String? nameRu,
    final String? nameEn,
    @JsonKey(includeFromJson: false, includeToJson: false)
    final List<MenuPromotion> promotions,
    @JsonKey(includeFromJson: false, includeToJson: false)
    final List<PromoBadge> sectionOffers,
  }) = _$CategoryImpl;

  factory _Category.fromJson(Map<String, dynamic> json) =
      _$CategoryImpl.fromJson;

  @override
  int get id;
  @override
  String get name;
  @override
  List<Product> get products;
  @override
  bool get isAvailable;

  /// The folder this category sits in, or null at the top level. A category
  /// is a folder because categories point at it, not because of a flag —
  /// see the backends' `category-folders`.
  @override
  int? get parentCategoryId;

  /// The folder's picture. A folder is a screen the guest taps into, so it
  /// is shown as a card and needs one; an ordinary category rarely has it.
  @override
  String? get imageUrl;
  @override
  String? get nameTm;
  @override
  String? get nameRu;
  @override
  String? get nameEn; // buy_x_get_y offers for a virtual "Promotions" category (cards, not
  // products). Built manually from the catalog, not part of JSON.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  List<MenuPromotion> get promotions;

  /// What covers the whole section — for the pill on its tab. Built from
  /// the catalog, like [promotions] above.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  List<PromoBadge> get sectionOffers;

  /// Create a copy of Category
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CategoryImplCopyWith<_$CategoryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

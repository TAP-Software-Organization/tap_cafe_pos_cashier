// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'product.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Product _$ProductFromJson(Map<String, dynamic> json) {
  return _Product.fromJson(json);
}

/// @nodoc
mixin _$Product {
  int get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  double get price => throw _privateConstructorUsedError;
  String? get imageUrl => throw _privateConstructorUsedError;
  bool get isAvailable => throw _privateConstructorUsedError;
  String? get nameTm => throw _privateConstructorUsedError;
  String? get nameRu => throw _privateConstructorUsedError;
  String? get nameEn => throw _privateConstructorUsedError;

  /// Турецкий. Колонка в базе была с самого начала, а ввести его было
  /// негде: в карточке блюда не было поля (Расул, 21 дек 2026).
  String? get nameTr => throw _privateConstructorUsedError;
  List<Modificator> get modificators => throw _privateConstructorUsedError;

  /// Whether anything says what one portion takes off the shelf. True by
  /// default: an older box does not send it, and a menu list shouting «no
  /// card» at every dish because the box is a version behind would be
  /// worse than saying nothing.
  bool get hasTechCard => throw _privateConstructorUsedError;

  /// The sizes this dish is sold in. Empty for a dish sold one way only;
  /// where there are any, one of them has to be chosen — the till refuses
  /// a line without one, and so does the backend.
  List<DishVariant> get variants =>
      throw _privateConstructorUsedError; // Display-only promo pricing from the catalog (null when no item-level
  // discount is active right now). Original price stays in [price].
  double? get promoPrice => throw _privateConstructorUsedError;
  int? get promoDiscountPercent => throw _privateConstructorUsedError;

  /// What the photo says about the offer — the kind of promotion and its
  /// own number. Null when nothing applies right now.
  PromoBadge? get badge => throw _privateConstructorUsedError;

  /// A buy-x-get-y this dish counts towards. Changes no price.
  PromoBadge? get offer => throw _privateConstructorUsedError;

  /// Serializes this Product to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Product
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ProductCopyWith<Product> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ProductCopyWith<$Res> {
  factory $ProductCopyWith(Product value, $Res Function(Product) then) =
      _$ProductCopyWithImpl<$Res, Product>;
  @useResult
  $Res call({
    int id,
    String name,
    double price,
    String? imageUrl,
    bool isAvailable,
    String? nameTm,
    String? nameRu,
    String? nameEn,
    String? nameTr,
    List<Modificator> modificators,
    bool hasTechCard,
    List<DishVariant> variants,
    double? promoPrice,
    int? promoDiscountPercent,
    PromoBadge? badge,
    PromoBadge? offer,
  });
}

/// @nodoc
class _$ProductCopyWithImpl<$Res, $Val extends Product>
    implements $ProductCopyWith<$Res> {
  _$ProductCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Product
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? price = null,
    Object? imageUrl = freezed,
    Object? isAvailable = null,
    Object? nameTm = freezed,
    Object? nameRu = freezed,
    Object? nameEn = freezed,
    Object? nameTr = freezed,
    Object? modificators = null,
    Object? hasTechCard = null,
    Object? variants = null,
    Object? promoPrice = freezed,
    Object? promoDiscountPercent = freezed,
    Object? badge = freezed,
    Object? offer = freezed,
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
            price: null == price
                ? _value.price
                : price // ignore: cast_nullable_to_non_nullable
                      as double,
            imageUrl: freezed == imageUrl
                ? _value.imageUrl
                : imageUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            isAvailable: null == isAvailable
                ? _value.isAvailable
                : isAvailable // ignore: cast_nullable_to_non_nullable
                      as bool,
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
            nameTr: freezed == nameTr
                ? _value.nameTr
                : nameTr // ignore: cast_nullable_to_non_nullable
                      as String?,
            modificators: null == modificators
                ? _value.modificators
                : modificators // ignore: cast_nullable_to_non_nullable
                      as List<Modificator>,
            hasTechCard: null == hasTechCard
                ? _value.hasTechCard
                : hasTechCard // ignore: cast_nullable_to_non_nullable
                      as bool,
            variants: null == variants
                ? _value.variants
                : variants // ignore: cast_nullable_to_non_nullable
                      as List<DishVariant>,
            promoPrice: freezed == promoPrice
                ? _value.promoPrice
                : promoPrice // ignore: cast_nullable_to_non_nullable
                      as double?,
            promoDiscountPercent: freezed == promoDiscountPercent
                ? _value.promoDiscountPercent
                : promoDiscountPercent // ignore: cast_nullable_to_non_nullable
                      as int?,
            badge: freezed == badge
                ? _value.badge
                : badge // ignore: cast_nullable_to_non_nullable
                      as PromoBadge?,
            offer: freezed == offer
                ? _value.offer
                : offer // ignore: cast_nullable_to_non_nullable
                      as PromoBadge?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ProductImplCopyWith<$Res> implements $ProductCopyWith<$Res> {
  factory _$$ProductImplCopyWith(
    _$ProductImpl value,
    $Res Function(_$ProductImpl) then,
  ) = __$$ProductImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int id,
    String name,
    double price,
    String? imageUrl,
    bool isAvailable,
    String? nameTm,
    String? nameRu,
    String? nameEn,
    String? nameTr,
    List<Modificator> modificators,
    bool hasTechCard,
    List<DishVariant> variants,
    double? promoPrice,
    int? promoDiscountPercent,
    PromoBadge? badge,
    PromoBadge? offer,
  });
}

/// @nodoc
class __$$ProductImplCopyWithImpl<$Res>
    extends _$ProductCopyWithImpl<$Res, _$ProductImpl>
    implements _$$ProductImplCopyWith<$Res> {
  __$$ProductImplCopyWithImpl(
    _$ProductImpl _value,
    $Res Function(_$ProductImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Product
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? price = null,
    Object? imageUrl = freezed,
    Object? isAvailable = null,
    Object? nameTm = freezed,
    Object? nameRu = freezed,
    Object? nameEn = freezed,
    Object? nameTr = freezed,
    Object? modificators = null,
    Object? hasTechCard = null,
    Object? variants = null,
    Object? promoPrice = freezed,
    Object? promoDiscountPercent = freezed,
    Object? badge = freezed,
    Object? offer = freezed,
  }) {
    return _then(
      _$ProductImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        price: null == price
            ? _value.price
            : price // ignore: cast_nullable_to_non_nullable
                  as double,
        imageUrl: freezed == imageUrl
            ? _value.imageUrl
            : imageUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        isAvailable: null == isAvailable
            ? _value.isAvailable
            : isAvailable // ignore: cast_nullable_to_non_nullable
                  as bool,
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
        nameTr: freezed == nameTr
            ? _value.nameTr
            : nameTr // ignore: cast_nullable_to_non_nullable
                  as String?,
        modificators: null == modificators
            ? _value._modificators
            : modificators // ignore: cast_nullable_to_non_nullable
                  as List<Modificator>,
        hasTechCard: null == hasTechCard
            ? _value.hasTechCard
            : hasTechCard // ignore: cast_nullable_to_non_nullable
                  as bool,
        variants: null == variants
            ? _value._variants
            : variants // ignore: cast_nullable_to_non_nullable
                  as List<DishVariant>,
        promoPrice: freezed == promoPrice
            ? _value.promoPrice
            : promoPrice // ignore: cast_nullable_to_non_nullable
                  as double?,
        promoDiscountPercent: freezed == promoDiscountPercent
            ? _value.promoDiscountPercent
            : promoDiscountPercent // ignore: cast_nullable_to_non_nullable
                  as int?,
        badge: freezed == badge
            ? _value.badge
            : badge // ignore: cast_nullable_to_non_nullable
                  as PromoBadge?,
        offer: freezed == offer
            ? _value.offer
            : offer // ignore: cast_nullable_to_non_nullable
                  as PromoBadge?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ProductImpl implements _Product {
  const _$ProductImpl({
    required this.id,
    required this.name,
    required this.price,
    this.imageUrl,
    this.isAvailable = true,
    this.nameTm,
    this.nameRu,
    this.nameEn,
    this.nameTr,
    final List<Modificator> modificators = const [],
    this.hasTechCard = true,
    final List<DishVariant> variants = const [],
    this.promoPrice,
    this.promoDiscountPercent,
    this.badge,
    this.offer,
  }) : _modificators = modificators,
       _variants = variants;

  factory _$ProductImpl.fromJson(Map<String, dynamic> json) =>
      _$$ProductImplFromJson(json);

  @override
  final int id;
  @override
  final String name;
  @override
  final double price;
  @override
  final String? imageUrl;
  @override
  @JsonKey()
  final bool isAvailable;
  @override
  final String? nameTm;
  @override
  final String? nameRu;
  @override
  final String? nameEn;

  /// Турецкий. Колонка в базе была с самого начала, а ввести его было
  /// негде: в карточке блюда не было поля (Расул, 21 дек 2026).
  @override
  final String? nameTr;
  final List<Modificator> _modificators;
  @override
  @JsonKey()
  List<Modificator> get modificators {
    if (_modificators is EqualUnmodifiableListView) return _modificators;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_modificators);
  }

  /// Whether anything says what one portion takes off the shelf. True by
  /// default: an older box does not send it, and a menu list shouting «no
  /// card» at every dish because the box is a version behind would be
  /// worse than saying nothing.
  @override
  @JsonKey()
  final bool hasTechCard;

  /// The sizes this dish is sold in. Empty for a dish sold one way only;
  /// where there are any, one of them has to be chosen — the till refuses
  /// a line without one, and so does the backend.
  final List<DishVariant> _variants;

  /// The sizes this dish is sold in. Empty for a dish sold one way only;
  /// where there are any, one of them has to be chosen — the till refuses
  /// a line without one, and so does the backend.
  @override
  @JsonKey()
  List<DishVariant> get variants {
    if (_variants is EqualUnmodifiableListView) return _variants;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_variants);
  }

  // Display-only promo pricing from the catalog (null when no item-level
  // discount is active right now). Original price stays in [price].
  @override
  final double? promoPrice;
  @override
  final int? promoDiscountPercent;

  /// What the photo says about the offer — the kind of promotion and its
  /// own number. Null when nothing applies right now.
  @override
  final PromoBadge? badge;

  /// A buy-x-get-y this dish counts towards. Changes no price.
  @override
  final PromoBadge? offer;

  @override
  String toString() {
    return 'Product(id: $id, name: $name, price: $price, imageUrl: $imageUrl, isAvailable: $isAvailable, nameTm: $nameTm, nameRu: $nameRu, nameEn: $nameEn, nameTr: $nameTr, modificators: $modificators, hasTechCard: $hasTechCard, variants: $variants, promoPrice: $promoPrice, promoDiscountPercent: $promoDiscountPercent, badge: $badge, offer: $offer)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ProductImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.price, price) || other.price == price) &&
            (identical(other.imageUrl, imageUrl) ||
                other.imageUrl == imageUrl) &&
            (identical(other.isAvailable, isAvailable) ||
                other.isAvailable == isAvailable) &&
            (identical(other.nameTm, nameTm) || other.nameTm == nameTm) &&
            (identical(other.nameRu, nameRu) || other.nameRu == nameRu) &&
            (identical(other.nameEn, nameEn) || other.nameEn == nameEn) &&
            (identical(other.nameTr, nameTr) || other.nameTr == nameTr) &&
            const DeepCollectionEquality().equals(
              other._modificators,
              _modificators,
            ) &&
            (identical(other.hasTechCard, hasTechCard) ||
                other.hasTechCard == hasTechCard) &&
            const DeepCollectionEquality().equals(other._variants, _variants) &&
            (identical(other.promoPrice, promoPrice) ||
                other.promoPrice == promoPrice) &&
            (identical(other.promoDiscountPercent, promoDiscountPercent) ||
                other.promoDiscountPercent == promoDiscountPercent) &&
            (identical(other.badge, badge) || other.badge == badge) &&
            (identical(other.offer, offer) || other.offer == offer));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    name,
    price,
    imageUrl,
    isAvailable,
    nameTm,
    nameRu,
    nameEn,
    nameTr,
    const DeepCollectionEquality().hash(_modificators),
    hasTechCard,
    const DeepCollectionEquality().hash(_variants),
    promoPrice,
    promoDiscountPercent,
    badge,
    offer,
  );

  /// Create a copy of Product
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ProductImplCopyWith<_$ProductImpl> get copyWith =>
      __$$ProductImplCopyWithImpl<_$ProductImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ProductImplToJson(this);
  }
}

abstract class _Product implements Product {
  const factory _Product({
    required final int id,
    required final String name,
    required final double price,
    final String? imageUrl,
    final bool isAvailable,
    final String? nameTm,
    final String? nameRu,
    final String? nameEn,
    final String? nameTr,
    final List<Modificator> modificators,
    final bool hasTechCard,
    final List<DishVariant> variants,
    final double? promoPrice,
    final int? promoDiscountPercent,
    final PromoBadge? badge,
    final PromoBadge? offer,
  }) = _$ProductImpl;

  factory _Product.fromJson(Map<String, dynamic> json) = _$ProductImpl.fromJson;

  @override
  int get id;
  @override
  String get name;
  @override
  double get price;
  @override
  String? get imageUrl;
  @override
  bool get isAvailable;
  @override
  String? get nameTm;
  @override
  String? get nameRu;
  @override
  String? get nameEn;

  /// Турецкий. Колонка в базе была с самого начала, а ввести его было
  /// негде: в карточке блюда не было поля (Расул, 21 дек 2026).
  @override
  String? get nameTr;
  @override
  List<Modificator> get modificators;

  /// Whether anything says what one portion takes off the shelf. True by
  /// default: an older box does not send it, and a menu list shouting «no
  /// card» at every dish because the box is a version behind would be
  /// worse than saying nothing.
  @override
  bool get hasTechCard;

  /// The sizes this dish is sold in. Empty for a dish sold one way only;
  /// where there are any, one of them has to be chosen — the till refuses
  /// a line without one, and so does the backend.
  @override
  List<DishVariant> get variants; // Display-only promo pricing from the catalog (null when no item-level
  // discount is active right now). Original price stays in [price].
  @override
  double? get promoPrice;
  @override
  int? get promoDiscountPercent;

  /// What the photo says about the offer — the kind of promotion and its
  /// own number. Null when nothing applies right now.
  @override
  PromoBadge? get badge;

  /// A buy-x-get-y this dish counts towards. Changes no price.
  @override
  PromoBadge? get offer;

  /// Create a copy of Product
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ProductImplCopyWith<_$ProductImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

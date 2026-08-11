import 'package:equatable/equatable.dart';

/// One chosen option inside a combo slot, stored on a [CartItem] line.
class CartComboSlotSelection extends Equatable {
  const CartComboSlotSelection({
    required this.comboSlotId,
    required this.dishId,
    this.priceDelta = 0,
    this.extraIds = const [],
    this.extrasPriceDelta = 0,
  });

  final String comboSlotId;
  final String dishId;
  final double priceDelta;

  /// Selected extra UUIDs for this dish pick (sorted).
  final List<String> extraIds;

  /// Sum of [priceDelta] for selected extras.
  final double extrasPriceDelta;

  double get totalDelta => priceDelta + extrasPriceDelta;

  Map<String, dynamic> toJson() => {
    'comboSlotId': comboSlotId,
    'dishId': dishId,
    'priceDelta': priceDelta,
    'extraIds': extraIds,
    'extrasPriceDelta': extrasPriceDelta,
  };

  factory CartComboSlotSelection.fromJson(Map<String, dynamic> json) {
    final extrasJson = json['extraIds'] as List<dynamic>? ?? const [];
    return CartComboSlotSelection(
      comboSlotId: json['comboSlotId'] as String,
      dishId: json['dishId'] as String,
      priceDelta: (json['priceDelta'] as num?)?.toDouble() ?? 0,
      extraIds: extrasJson.cast<String>(),
      extrasPriceDelta: (json['extrasPriceDelta'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Identity is slot + dish + extras; price fields are pricing only.
  @override
  List<Object?> get props => [comboSlotId, dishId, extraIds];
}

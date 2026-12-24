import 'package:equatable/equatable.dart';

/// Район курьерской службы с ценой поездки — вместо точки на карте.
///
/// Заказ с районом уходит городским курьерам сам, и цена у него — тариф
/// службы. Без района заказ везёт курьер ресторана по цене ресторана.
class DeliveryRegion extends Equatable {
  const DeliveryRegion({
    required this.id,
    required this.name,
    required this.fee,
  });

  /// null — строка, которую бокс прислал непонятной: предлагать нечего.
  static DeliveryRegion? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    final fee = json['fee'];
    if (id is! int || name is! String || fee is! num) return null;
    return DeliveryRegion(id: id, name: name, fee: fee.toDouble());
  }

  final int id;
  final String name;
  final double fee;

  @override
  List<Object?> get props => [id, name, fee];
}

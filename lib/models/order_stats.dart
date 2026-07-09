/// Response from GET /orders/stats
class OrderStats {
  const OrderStats({
    required this.netSalesToday,
    required this.netSalesInRange,
    required this.orderCountByStatus,
    required this.todayOrderCountByStatus,
    required this.mostSoldProducts,
  });

  final double netSalesToday;
  final double netSalesInRange;
  final Map<String, int> orderCountByStatus;
  final Map<String, int> todayOrderCountByStatus;
  final List<MostSoldProduct> mostSoldProducts;

  factory OrderStats.fromJson(Map<String, dynamic> json) {
    final statusMap = json['orderCountByStatus'] as Map<String, dynamic>?;
    final counts = <String, int>{};
    if (statusMap != null) {
      for (final e in statusMap.entries) {
        final v = e.value;
        counts[e.key] = v is int ? v : (v as num).toInt();
      }
    }
    final todayStatusMap =
        json['todayOrderCountByStatus'] as Map<String, dynamic>?;
    final todayCounts = <String, int>{};
    if (todayStatusMap != null) {
      for (final e in todayStatusMap.entries) {
        final v = e.value;
        todayCounts[e.key] = v is int ? v : (v as num).toInt();
      }
    }
    final list = json['mostSoldProducts'] as List<dynamic>? ?? [];
    return OrderStats(
      netSalesToday: (json['netSalesToday'] as num?)?.toDouble() ?? 0,
      netSalesInRange: (json['netSalesInRange'] as num?)?.toDouble() ?? 0,
      orderCountByStatus: counts,
      todayOrderCountByStatus: todayCounts,
      mostSoldProducts: list
          .map((e) => MostSoldProduct.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class MostSoldProduct {
  const MostSoldProduct({
    required this.productId,
    required this.name,
    required this.quantitySold,
    required this.totalRevenue,
  });

  final int productId;
  final String name;
  final int quantitySold;
  final double totalRevenue;

  factory MostSoldProduct.fromJson(Map<String, dynamic> json) {
    return MostSoldProduct(
      productId: (json['productId'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      quantitySold: (json['quantitySold'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['totalRevenue'] as num?)?.toDouble() ?? 0,
    );
  }
}

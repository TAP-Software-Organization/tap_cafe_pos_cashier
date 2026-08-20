import 'pos_order.dart';

/// One page of orders as the API returns them. Filtering, searching and
/// slicing all happen server-side now — the admin used to hold every order of
/// the shift and sift them in the browser, which cannot work once only one
/// page is in memory.
class PaginatedOrders {
  const PaginatedOrders({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  final List<PosOrder> items;
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  static const empty = PaginatedOrders(
    items: [],
    total: 0,
    page: 1,
    limit: 25,
    totalPages: 1,
  );

  factory PaginatedOrders.fromJson(Map<String, dynamic> json) {
    return PaginatedOrders(
      items: (json['items'] as List<dynamic>? ?? const [])
          .map((e) => PosOrder.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: (json['total'] as num?)?.toInt() ?? 0,
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 25,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
    );
  }

  bool get hasNextPage => page < totalPages;
  bool get hasPreviousPage => page > 1;
}

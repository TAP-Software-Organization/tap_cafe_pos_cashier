import 'package:dio/dio.dart';

import '../models/pos_order.dart' show parseApiDecimal;
import '../utils/api_error_message.dart';
import 'auth_service.dart';

/// Последняя отметка админа на пункте «На проверке».
class ReviewMark {
  const ReviewMark({required this.status, this.note, this.by, this.at});

  /// CHECKED или QUESTION. Незнакомое слово от бокса новее — читается как
  /// «проверено», лишь бы пункт не вернулся в очередь.
  final String status;
  final String? note;
  final String? by;
  final DateTime? at;

  bool get isQuestion => status == 'QUESTION';

  factory ReviewMark.fromJson(Map<String, dynamic> json) => ReviewMark(
    status: (json['status'] as String?) ?? 'CHECKED',
    note: json['note'] as String?,
    by: json['by'] as String?,
    at: DateTime.tryParse('${json['at']}')?.toLocal(),
  );
}

/// Один пункт «На проверке»: скидка, отмена, списание, закрытый без денег…
///
/// Вид — строка как есть: бокс новее может прислать вид, которого эта касса
/// не знает, и пункт всё равно показывается (C2).
class ReviewItem {
  const ReviewItem({
    required this.key,
    required this.kind,
    this.orderId,
    this.orderNumber,
    this.publicNumber,
    this.orderType,
    this.at,
    this.who,
    required this.amount,
    this.reason,
    this.note,
    this.extra = const {},
    this.review,
  });

  final String key;
  final String kind;
  final String? orderId;
  final int? orderNumber;
  final int? publicNumber;
  final String? orderType;
  final DateTime? at;
  final String? who;
  final double amount;
  final String? reason;
  final String? note;
  final Map<String, dynamic> extra;
  final ReviewMark? review;

  int? get number => publicNumber ?? orderNumber;

  factory ReviewItem.fromJson(Map<String, dynamic> json) => ReviewItem(
    key: json['key'] as String,
    kind: (json['kind'] as String?) ?? '',
    orderId: json['orderId'] as String?,
    orderNumber: (json['orderNumber'] as num?)?.toInt(),
    publicNumber: (json['publicNumber'] as num?)?.toInt(),
    orderType: json['orderType'] as String?,
    at: DateTime.tryParse('${json['at']}')?.toLocal(),
    who: json['who'] as String?,
    amount: parseApiDecimal(json['amount']),
    reason: json['reason'] as String?,
    note: json['note'] as String?,
    extra: json['extra'] is Map
        ? Map<String, dynamic>.from(json['extra'] as Map)
        : const {},
    review: json['review'] is Map
        ? ReviewMark.fromJson(Map<String, dynamic>.from(json['review'] as Map))
        : null,
  );
}

class ReviewPage {
  const ReviewPage({
    required this.items,
    required this.open,
    required this.total,
  });

  final List<ReviewItem> items;
  final int open;
  final int total;
}

/// «На проверке» на боксе: GET /review и POST /review/mark (право reports.view).
class ReviewApiService {
  ReviewApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// [filter]: open | question | checked | reviewed | all.
  Future<ReviewPage> list({
    String filter = 'open',
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/review',
        queryParameters: {
          'filter': filter,
          if (from != null) 'from': from.toUtc().toIso8601String(),
          if (to != null) 'to': to.toUtc().toIso8601String(),
        },
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final items = ((data['items'] as List?) ?? const [])
          .whereType<Map>()
          .map((m) => ReviewItem.fromJson(Map<String, dynamic>.from(m)))
          .toList();
      return ReviewPage(
        items: items,
        open: (data['open'] as num?)?.toInt() ?? 0,
        total: (data['total'] as num?)?.toInt() ?? items.length,
      );
    } on DioException catch (error) {
      // Бокс до 1.1.15 такого пути не знает.
      if (error.response?.statusCode == 404) {
        throw const BoxTooOld('Failed to load the review list');
      }
      rethrow;
    }
  }

  /// «Проверено» (CHECKED) или «Вопрос» (QUESTION) с заметкой.
  Future<void> mark(
    ReviewItem item, {
    required String status,
    String? note,
  }) async {
    await _authService.authenticatedDio.post(
      '/review/mark',
      data: {
        'key': item.key,
        'status': status,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        if (item.orderId != null) 'orderId': item.orderId,
        if (item.orderNumber != null) 'orderNumber': item.orderNumber,
      },
    );
  }
}

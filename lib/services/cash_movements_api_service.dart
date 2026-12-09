import 'dart:math';

import 'package:dio/dio.dart';

import '../l10n/role_names.dart' show rolesFromJson;
import '../models/pos_order.dart' show parseApiDecimal;
import 'auth_service.dart';

/// The kinds of money moved through the drawer not for an order
/// («Бухгалтерия», фаза 2). The box accepts all four; the till offers the
/// expense and the advance.
class CashMovementType {
  CashMovementType._();

  static const expense = 'EXPENSE';
  static const salaryAdvance = 'SALARY_ADVANCE';
  static const cashIn = 'CASH_IN';
  static const cashOut = 'CASH_OUT';
}

/// An expense category of the cloud's accounting, once it reached the box.
class CashCategory {
  const CashCategory({
    required this.id,
    required this.name,
    this.names = const {},
  });

  final String id;
  final String name;

  /// By language code (`ru`, `tk`, `en`, `tr`), where the cloud has them.
  final Map<String, String> names;

  String nameFor(String lang) => names[lang] ?? name;

  factory CashCategory.fromJson(Map<String, dynamic> json) {
    String? s(String key) {
      final v = json[key];
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    }

    return CashCategory(
      id: '${json['id']}',
      name: s('name') ?? '${json['id']}',
      names: {
        if (s('nameRu') != null) 'ru': s('nameRu')!,
        if (s('nameTk') != null) 'tk': s('nameTk')!,
        if (s('nameEn') != null) 'en': s('nameEn')!,
        if (s('nameTr') != null) 'tr': s('nameTr')!,
      },
    );
  }
}

/// Someone on the staff an advance can go to.
class CashStaff {
  const CashStaff({
    required this.id,
    required this.name,
    this.phone,
    this.roles = const [],
  });

  final String id;
  final String name;
  final String? phone;

  /// Role codes (box 1.1.28); empty from an older box.
  final List<String> roles;

  factory CashStaff.fromJson(Map<String, dynamic> json) => CashStaff(
    id: '${json['id']}',
    name: (json['name'] as String?) ?? (json['phone'] as String?) ?? '',
    phone: json['phone'] as String?,
    roles: rolesFromJson(json['roles']),
  );
}

/// One row the box wrote: money out of the drawer or into it.
class CashMovement {
  const CashMovement({
    required this.id,
    required this.type,
    required this.amount,
    required this.comment,
    this.shiftId,
    this.categoryId,
    this.staffId,
    this.reversalOf,
    this.createdAt,
  });

  final String id;
  final String type;

  /// Positive; a reversal is negative.
  final double amount;
  final String comment;
  final String? shiftId;
  final String? categoryId;
  final String? staffId;
  final String? reversalOf;
  final DateTime? createdAt;

  factory CashMovement.fromJson(Map<String, dynamic> json) => CashMovement(
    id: '${json['id']}',
    type: (json['type'] as String?) ?? '',
    amount: parseApiDecimal(json['amount']),
    comment: (json['comment'] as String?) ?? '',
    shiftId: json['shiftId'] as String?,
    categoryId: json['categoryId'] as String?,
    staffId: json['staffId'] as String?,
    reversalOf: json['reversalOf'] as String?,
    createdAt: DateTime.tryParse('${json['createdAt']}')?.toLocal(),
  );
}

/// «Расход из кассы» and «Аванс сотруднику» on the box.
class CashMovementsApiService {
  CashMovementsApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// Expense categories, or an empty list when the box has none (an older
  /// box answers 404 — that is an empty list too: the comment carries it).
  Future<List<CashCategory>> categories() async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/cash-movements/categories',
      );
      return ((response.data as List?) ?? const [])
          .whereType<Map>()
          .map((m) => CashCategory.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return const [];
      throw Exception(_message(error));
    }
  }

  Future<List<CashStaff>> staff() async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/cash-movements/staff',
      );
      return ((response.data as List?) ?? const [])
          .whereType<Map>()
          .map((m) => CashStaff.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// Writes one movement in the open shift. [id] is chosen here, so pressing
  /// again after a dropped connection cannot take the money out twice.
  Future<CashMovement> create({
    required String id,
    required String type,
    required double amount,
    required String comment,
    String? categoryId,
    String? staffId,
  }) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/cash-movements',
        data: buildCreateBody(
          id: id,
          type: type,
          amount: amount,
          comment: comment,
          categoryId: categoryId,
          staffId: staffId,
        ),
      );
      return CashMovement.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// The body of POST /cash-movements. Only the keys the box knows: it
  /// refuses unknown ones.
  static Map<String, dynamic> buildCreateBody({
    required String id,
    required String type,
    required double amount,
    required String comment,
    String? categoryId,
    String? staffId,
  }) => {
    'id': id,
    'type': type,
    'amount': double.parse(amount.toStringAsFixed(2)),
    'comment': comment.trim(),
    if (categoryId != null && type == CashMovementType.expense)
      'categoryId': categoryId,
    if (staffId != null) 'staffId': staffId,
  };

  static String _message(DioException error) {
    final data = error.response?.data;
    if (data is Map && data['message'] != null) {
      final m = data['message'];
      return m is List ? m.join(', ') : m.toString();
    }
    return error.message ?? 'unknown error';
  }
}

/// A random (version 4) uuid — the movement's id, made on the till.
String newMovementId([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

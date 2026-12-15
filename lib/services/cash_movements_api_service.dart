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

/// Касса филиала кроме ящика смены (бокс 1.1.35): сейф, касса управляющего, банк.
class CashDesk {
  const CashDesk({
    required this.id,
    required this.name,
    this.kind = 'CASH',
    this.holderName,
    this.mine = false,
    this.balance = 0,
    this.pendingIn = 0,
    this.pendingInCount = 0,
  });

  final String id;
  final String name;
  final String kind;
  final String? holderName;

  /// Ответственный за эту кассу — тот, кто сейчас за кассой.
  final bool mine;
  final double balance;
  final double pendingIn;
  final int pendingInCount;

  bool get isBank => kind == 'BANK';

  factory CashDesk.fromJson(Map<String, dynamic> json) => CashDesk(
    id: '${json['id']}',
    name: (json['name'] as String?) ?? '',
    kind: (json['kind'] as String?) ?? 'CASH',
    holderName: json['holderName'] as String?,
    mine: json['mine'] == true,
    balance: parseApiDecimal(json['balance']),
    pendingIn: parseApiDecimal(json['pendingIn']),
    pendingInCount: (json['pendingInCount'] as num?)?.toInt() ?? 0,
  );
}

/// Ящик смены и кассы.
class CashDesks {
  const CashDesks({
    this.drawerBalance,
    this.drawerPendingIn = 0,
    this.drawerPendingInCount = 0,
    this.desks = const [],
  });

  static const none = CashDesks();

  /// Ожидаемые наличные открытой смены; null — смена закрыта.
  final double? drawerBalance;
  final double drawerPendingIn;
  final int drawerPendingInCount;
  final List<CashDesk> desks;

  factory CashDesks.fromJson(Map<String, dynamic> json) {
    final drawer = Map<String, dynamic>.from(
      (json['drawer'] as Map?) ?? const {},
    );
    return CashDesks(
      drawerBalance: drawer['balance'] == null
          ? null
          : parseApiDecimal(drawer['balance']),
      drawerPendingIn: parseApiDecimal(drawer['pendingIn'] ?? 0),
      drawerPendingInCount: (drawer['pendingInCount'] as num?)?.toInt() ?? 0,
      desks: ((json['desks'] as List?) ?? const [])
          .whereType<Map>()
          .map((m) => CashDesk.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }
}

/// Перевод между кассами. Откуда/куда null — ящик смены.
class CashTransfer {
  const CashTransfer({
    required this.id,
    required this.amount,
    required this.status,
    this.fromDeskId,
    this.toDeskId,
    this.fromName,
    this.toName,
    this.comment,
    this.createdByName,
    this.decidedByName,
    this.createdAt,
    this.canDecide = false,
    this.canCancel = false,
  });

  final String id;
  final double amount;

  /// PENDING | ACCEPTED | REJECTED | CANCELLED
  final String status;
  final String? fromDeskId;
  final String? toDeskId;
  final String? fromName;
  final String? toName;
  final String? comment;
  final String? createdByName;
  final String? decidedByName;
  final DateTime? createdAt;
  final bool canDecide;
  final bool canCancel;

  bool get pending => status == 'PENDING';

  factory CashTransfer.fromJson(Map<String, dynamic> json) => CashTransfer(
    id: '${json['id']}',
    amount: parseApiDecimal(json['amount']),
    status: (json['status'] as String?) ?? 'PENDING',
    fromDeskId: json['fromDeskId'] as String?,
    toDeskId: json['toDeskId'] as String?,
    fromName: json['fromName'] as String?,
    toName: json['toName'] as String?,
    comment: json['comment'] as String?,
    createdByName: json['createdByName'] as String?,
    decidedByName: json['decidedByName'] as String?,
    createdAt: DateTime.tryParse('${json['createdAt']}')?.toLocal(),
    canDecide: json['canDecide'] == true,
    canCancel: json['canCancel'] == true,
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
    String? cashDeskId,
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
          cashDeskId: cashDeskId,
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
    String? cashDeskId,
  }) => {
    'id': id,
    'type': type,
    'amount': double.parse(amount.toStringAsFixed(2)),
    'comment': comment.trim(),
    if (categoryId != null && type == CashMovementType.expense)
      'categoryId': categoryId,
    if (staffId != null) 'staffId': staffId,
    // Из кассы, не из ящика (бокс 1.1.35). Без кассы ключа нет — старый бокс
    // лишний ключ отверг бы.
    if (cashDeskId != null && cashDeskId.isNotEmpty) 'cashDeskId': cashDeskId,
  };

  // ----- кассы и переводы (бокс 1.1.35) -----

  /// Кассы филиала; старый бокс (404) — касс нет, только ящик смены.
  Future<CashDesks> desks() async {
    try {
      final response = await _authService.authenticatedDio.get('/cash-desks');
      return CashDesks.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return CashDesks.none;
      throw Exception(_message(error));
    }
  }

  Future<List<CashTransfer>> transfers({
    String? status,
    int limit = 100,
  }) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/cash-desks/transfers',
        queryParameters: {'limit': limit, if (status != null) 'status': status},
      );
      return ((response.data as List?) ?? const [])
          .whereType<Map>()
          .map((m) => CashTransfer.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return const [];
      throw Exception(_message(error));
    }
  }

  /// Отдать деньги: [fromDeskId] / [toDeskId] null — ящик смены.
  Future<CashTransfer> transfer({
    required String id,
    String? fromDeskId,
    String? toDeskId,
    required double amount,
    String? comment,
  }) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/cash-desks/transfers',
        data: {
          'id': id,
          if (fromDeskId != null) 'fromDeskId': fromDeskId,
          if (toDeskId != null) 'toDeskId': toDeskId,
          'amount': double.parse(amount.toStringAsFixed(2)),
          if (comment != null && comment.trim().isNotEmpty)
            'comment': comment.trim(),
        },
      );
      return CashTransfer.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// [action]: `accept`, `reject` или `cancel`.
  Future<CashTransfer> decide(String transferId, String action) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/cash-desks/transfers/$transferId/$action',
        data: const <String, dynamic>{},
      );
      return CashTransfer.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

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

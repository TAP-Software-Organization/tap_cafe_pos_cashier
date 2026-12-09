import 'package:dio/dio.dart';

import '../l10n/role_names.dart' show rolesFromJson;
import '../models/pos_order.dart' show parseApiDecimal;
import '../utils/api_error_message.dart' show BoxTooOld;
import 'auth_service.dart';

/// Someone a bill can be put on: a customer of the branch or one of the staff.
class Debtor {
  const Debtor({
    required this.id,
    required this.name,
    this.phone,
    this.roles = const [],
  });

  final String id;
  final String name;
  final String? phone;

  /// Role codes of a staff member (box 1.1.28); empty for a guest or from an
  /// older box.
  final List<String> roles;

  factory Debtor.fromJson(Map<String, dynamic> json) => Debtor(
    id: json['id'] as String,
    name: (json['name'] as String?) ?? '',
    phone: json['phone'] as String?,
    roles: rolesFromJson(json['roles']),
  );
}

class DebtPaymentRow {
  const DebtPaymentRow({
    required this.type,
    required this.amount,
    required this.createdAt,
  });

  final String type;
  final double amount;
  final DateTime? createdAt;

  factory DebtPaymentRow.fromJson(Map<String, dynamic> json) => DebtPaymentRow(
    type: (json['type'] as String?) ?? 'CASH',
    amount: parseApiDecimal(json['amount']),
    createdAt: DateTime.tryParse('${json['createdAt']}')?.toLocal(),
  );
}

/// Who a debt was on before or after a change; null in [DebtHistoryRow] means
/// nobody (the debt was unlinked).
class DebtorRef {
  const DebtorRef({required this.kind, required this.id, required this.name});

  final String kind;
  final String id;
  final String name;

  static DebtorRef? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! String) return null;
    return DebtorRef(
      kind: (json['kind'] as String?) ?? 'CUSTOMER',
      id: id,
      name: (json['name'] as String?) ?? '',
    );
  }
}

/// A debt moved to someone else, unlinked from its person, or linked again
/// (box 1.1.27): who did it, when, from whom to whom, and why.
class DebtHistoryRow {
  const DebtHistoryRow({
    required this.action,
    this.at,
    this.actorName,
    this.from,
    this.to,
    this.reason,
  });

  /// debt.transferred | debt.unlinked | debt.linked
  final String action;
  final DateTime? at;
  final String? actorName;
  final DebtorRef? from;
  final DebtorRef? to;
  final String? reason;

  factory DebtHistoryRow.fromJson(Map<String, dynamic> json) => DebtHistoryRow(
    action: (json['action'] as String?) ?? '',
    at: DateTime.tryParse('${json['at']}')?.toLocal(),
    actorName: json['actorName'] as String?,
    from: DebtorRef.fromJson(json['from']),
    to: DebtorRef.fromJson(json['to']),
    reason: json['reason'] as String?,
  );
}

/// A bill closed «В долг».
class Debt {
  const Debt({
    required this.id,
    required this.orderId,
    this.orderNumber,
    required this.debtorKind,
    this.debtorId,
    this.linked = true,
    required this.debtorName,
    this.debtorPhone,
    this.debtorRoles = const [],
    required this.amount,
    required this.repaidAmount,
    required this.remaining,
    this.note,
    this.createdAt,
    this.closedAt,
    this.payments = const [],
    this.history = const [],
  });

  final String id;
  final String orderId;
  final int? orderNumber;

  /// CUSTOMER | STAFF. An unlinked debt keeps the kind it had.
  final String debtorKind;
  final String? debtorId;

  /// False — unlinked: the order's debt, owed by nobody yet (box 1.1.27).
  final bool linked;
  final String debtorName;
  final String? debtorPhone;

  /// Roles of a staff debtor (box 1.1.28); empty otherwise.
  final List<String> debtorRoles;
  final double amount;
  final double repaidAmount;
  final double remaining;
  final String? note;
  final DateTime? createdAt;
  final DateTime? closedAt;
  final List<DebtPaymentRow> payments;
  final List<DebtHistoryRow> history;

  bool get isStaff => linked && debtorKind == 'STAFF';
  bool get isOpen => closedAt == null;

  factory Debt.fromJson(Map<String, dynamic> json) => Debt(
    id: json['id'] as String,
    orderId: (json['orderId'] as String?) ?? '',
    orderNumber: (json['orderNumber'] as num?)?.toInt(),
    debtorKind: (json['debtorKind'] as String?) ?? 'CUSTOMER',
    debtorId: json['debtorId'] as String?,
    // A box before 1.1.27 sends no `linked`; every debt there is on someone.
    linked: json['linked'] is bool
        ? json['linked'] as bool
        : !json.containsKey('debtorId') || json['debtorId'] != null,
    debtorName: (json['debtorName'] as String?) ?? '',
    debtorPhone: json['debtorPhone'] as String?,
    debtorRoles: rolesFromJson(json['debtorRoles']),
    amount: parseApiDecimal(json['amount']),
    repaidAmount: parseApiDecimal(json['repaidAmount']),
    remaining: parseApiDecimal(json['remaining']),
    note: json['note'] as String?,
    createdAt: DateTime.tryParse('${json['createdAt']}')?.toLocal(),
    closedAt: json['closedAt'] == null
        ? null
        : DateTime.tryParse('${json['closedAt']}')?.toLocal(),
    payments: ((json['payments'] as List?) ?? const [])
        .whereType<Map>()
        .map((p) => DebtPaymentRow.fromJson(Map<String, dynamic>.from(p)))
        .toList(),
    history: ((json['history'] as List?) ?? const [])
        .whereType<Map>()
        .map((h) => DebtHistoryRow.fromJson(Map<String, dynamic>.from(h)))
        .toList(),
  );
}

/// The box is older than 1.1.27 and has no «перенести / отвязать» route:
/// Nest answers `404 Cannot POST …`. The screen says «обновите бокс».
class DebtMoveNotOnBox extends BoxTooOld {
  const DebtMoveNotOnBox() : super('Failed to move the debt');

  static const version = '1.1.27';

  static bool matches(DioException error) {
    if (error.response?.statusCode != 404) return false;
    final data = error.response?.data;
    final m = data is Map ? '${data['message']}' : '$data';
    return m.startsWith('Cannot POST');
  }

  @override
  String toString() => 'Exception: $action: the box is older than $version';
}

/// «В долг» and «Долги» on the box, and the cost of an order for
/// «По закупочной».
class DebtsApiService {
  DebtsApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Future<({List<Debtor> customers, List<Debtor> staff})> debtors({
    String? query,
  }) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/debts/debtors',
        queryParameters: {
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        },
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      List<Debtor> list(String key) => ((data[key] as List?) ?? const [])
          .whereType<Map>()
          .map((m) => Debtor.fromJson(Map<String, dynamic>.from(m)))
          .toList();
      return (customers: list('customers'), staff: list('staff'));
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// Close [orderId] as a debt. Either [debtorId] or [newCustomerName].
  Future<Debt> closeAsDebt({
    required String orderId,
    required String debtorKind,
    String? debtorId,
    String? newCustomerName,
    String? newCustomerPhone,
    String? note,
  }) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/orders/$orderId/debt',
        data: {
          'debtorKind': debtorKind,
          if (debtorId != null) 'debtorId': debtorId,
          if (debtorId == null && newCustomerName != null)
            'newCustomer': {
              'fullName': newCustomerName.trim(),
              if (newCustomerPhone != null &&
                  newCustomerPhone.trim().isNotEmpty)
                'phone': newCustomerPhone.trim(),
            },
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      return Debt.fromJson(Map<String, dynamic>.from(data['debt'] as Map));
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  Future<({double totalOwed, List<Debt> debts})> list({
    String status = 'open',
    String? debtorKind,
    String? query,
  }) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/debts',
        queryParameters: {
          'status': status,
          if (debtorKind != null) 'debtorKind': debtorKind,
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        },
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      return (
        totalOwed: parseApiDecimal(data['totalOwed']),
        debts: ((data['debts'] as List?) ?? const [])
            .whereType<Map>()
            .map((m) => Debt.fromJson(Map<String, dynamic>.from(m)))
            .toList(),
      );
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  Future<Debt> repay({
    required String debtId,
    required String type,
    required double amount,
  }) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/debts/$debtId/payments',
        data: {'type': type, 'amount': amount},
      );
      return Debt.fromJson(Map<String, dynamic>.from(response.data as Map));
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// Put what is still owed on someone else — or on someone at all, if the
  /// debt was unlinked. Either [debtorId] or [newCustomerName]. Box 1.1.27.
  Future<Debt> transfer({
    required String debtId,
    required String debtorKind,
    String? debtorId,
    String? newCustomerName,
    String? newCustomerPhone,
    required String reason,
  }) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/debts/$debtId/transfer',
        data: {
          'debtorKind': debtorKind,
          if (debtorId != null) 'debtorId': debtorId,
          if (debtorId == null && newCustomerName != null)
            'newCustomer': {
              'fullName': newCustomerName.trim(),
              if (newCustomerPhone != null &&
                  newCustomerPhone.trim().isNotEmpty)
                'phone': newCustomerPhone.trim(),
            },
          'reason': reason.trim(),
        },
      );
      return Debt.fromJson(Map<String, dynamic>.from(response.data as Map));
    } on DioException catch (error) {
      if (DebtMoveNotOnBox.matches(error)) throw const DebtMoveNotOnBox();
      throw Exception(_message(error));
    }
  }

  /// Take the debt off its person: it stays the order's debt. Box 1.1.27.
  Future<Debt> unlink({required String debtId, required String reason}) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/debts/$debtId/unlink',
        data: {'reason': reason.trim()},
      );
      return Debt.fromJson(Map<String, dynamic>.from(response.data as Map));
    } on DioException catch (error) {
      if (DebtMoveNotOnBox.matches(error)) throw const DebtMoveNotOnBox();
      throw Exception(_message(error));
    }
  }

  /// What the order cost by its tech cards, and the lines that have no cost.
  Future<({double cost, List<String> unpriced})> orderCost(
    String orderId,
  ) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/orders/$orderId/cost',
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      return (
        cost: parseApiDecimal(data['cost']),
        unpriced: ((data['unpriced'] as List?) ?? const [])
            .map((e) => '$e')
            .toList(),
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

import 'package:dio/dio.dart';

import '../models/pos_order.dart' show parseApiDecimal;
import 'auth_service.dart';

/// Someone a bill can be put on: a customer of the branch or one of the staff.
class Debtor {
  const Debtor({required this.id, required this.name, this.phone});

  final String id;
  final String name;
  final String? phone;

  factory Debtor.fromJson(Map<String, dynamic> json) => Debtor(
    id: json['id'] as String,
    name: (json['name'] as String?) ?? '',
    phone: json['phone'] as String?,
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

/// A bill closed «В долг».
class Debt {
  const Debt({
    required this.id,
    required this.orderId,
    this.orderNumber,
    required this.debtorKind,
    required this.debtorName,
    this.debtorPhone,
    required this.amount,
    required this.repaidAmount,
    required this.remaining,
    this.note,
    this.createdAt,
    this.closedAt,
    this.payments = const [],
  });

  final String id;
  final String orderId;
  final int? orderNumber;

  /// CUSTOMER | STAFF
  final String debtorKind;
  final String debtorName;
  final String? debtorPhone;
  final double amount;
  final double repaidAmount;
  final double remaining;
  final String? note;
  final DateTime? createdAt;
  final DateTime? closedAt;
  final List<DebtPaymentRow> payments;

  bool get isStaff => debtorKind == 'STAFF';
  bool get isOpen => closedAt == null;

  factory Debt.fromJson(Map<String, dynamic> json) => Debt(
    id: json['id'] as String,
    orderId: (json['orderId'] as String?) ?? '',
    orderNumber: (json['orderNumber'] as num?)?.toInt(),
    debtorKind: (json['debtorKind'] as String?) ?? 'CUSTOMER',
    debtorName: (json['debtorName'] as String?) ?? '',
    debtorPhone: json['debtorPhone'] as String?,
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
  );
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
              if (newCustomerPhone != null && newCustomerPhone.trim().isNotEmpty)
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

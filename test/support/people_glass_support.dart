import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/dashboard_tab.dart';
import 'package:tap_console/models/guest.dart';
import 'package:tap_console/models/guest_hit.dart';
import 'package:tap_console/models/promotion.dart';
import 'package:tap_console/screens/promotions_control/promotion_pick_entity.dart';
import 'package:tap_console/services/customers_api_service.dart';
import 'package:tap_console/services/debts_api_service.dart';
import 'package:tap_console/services/promotions_api_service.dart';
import 'package:tap_console/services/review_api_service.dart';

import 'glass_shell.dart';
import 'pay_glass_support.dart';

// «Гости», «На проверке», «Акции» внутри оболочки кассы на подставных
// данных — для тестов раскладки и снимков.

class GuestBook implements CustomersApiService {
  GuestBook(this.guests);

  final List<Guest> guests;

  @override
  Future<GuestPage> list({
    String query = '',
    int page = 1,
    int pageSize = 50,
  }) async {
    final q = query.trim().toLowerCase();
    final found = q.isEmpty
        ? guests
        : guests.where((g) => g.fullName.toLowerCase().contains(q)).toList();
    return GuestPage(items: found, total: q.isEmpty ? 214 : found.length);
  }

  /// Что записали: (id или null для нового, имя).
  final saved = <(String?, String)>[];

  /// Если задан, запись ждёт его — «бокс ещё отвечает».
  Completer<void>? gate;

  /// Если задано, запись кончается этой ошибкой.
  Object? failure;

  Future<void> _write(String? id, String fullName) async {
    saved.add((id, fullName));
    await gate?.future;
    if (failure != null) throw failure!;
  }

  @override
  Future<void> create({
    required String fullName,
    String? phone,
    String? address,
    String? birthday,
    String? notes,
  }) => _write(null, fullName);

  @override
  Future<void> update(
    String id, {
    required String fullName,
    String? phone,
    String? address,
    String? birthday,
    String? notes,
  }) => _write(id, fullName);

  @override
  Future<List<GuestHit>> lookup(String phone) async => const [];
}

const previewGuests = [
  Guest(
    id: '1',
    fullName: 'Айгуль Аннаева',
    phone: '+993 65 12-34-56',
    birthday: '1990-03-21',
    visitsCount: 14,
    totalSpent: 3480,
  ),
  Guest(
    id: '2',
    fullName: 'Арслан',
    phone: '+993 61 33-22-11',
    visitsCount: 5,
    totalSpent: 1050,
  ),
  Guest(
    id: '3',
    fullName: 'Бегенч Оразов',
    phone: '+993 64 00-11-22',
    visitsCount: 4,
    totalSpent: 884,
  ),
  Guest(
    id: '4',
    fullName: 'Гульшат',
    phone: '+993 63 55-66-77',
    birthday: '1995-12-30',
    visitsCount: 2,
    totalSpent: 1640,
    address: 'Парахат 4, дом 12, кв. 8',
    notes: 'Без лука, столик у окна',
  ),
  Guest(
    id: '5',
    fullName: 'Довлет Аманов',
    phone: '+993 61 10-20-30',
    birthday: '1988-07-14',
    visitsCount: 9,
    totalSpent: 2310,
  ),
  Guest(id: '6', fullName: 'Майса', phone: '+993 63 77-88-99', visitsCount: 1),
  Guest(
    id: '7',
    fullName: 'Огулджан',
    phone: '+993 61 44-55-66',
    visitsCount: 3,
    totalSpent: 742.5,
  ),
  Guest(
    id: '8',
    fullName: 'Сердар Мередов',
    phone: '+993 62 10-20-30',
    visitsCount: 6,
    totalSpent: 1126,
  ),
];

class ReviewBox extends ReviewApiService {
  ReviewBox(this.items);

  final List<Map<String, dynamic>> items;
  final marks = <(String, String, String?)>[];

  @override
  Future<ReviewPage> list({
    String filter = 'open',
    DateTime? from,
    DateTime? to,
  }) async {
    final all = items.map(ReviewItem.fromJson).toList();
    return ReviewPage(
      items: all,
      open: all.where((i) => i.review == null).length,
      total: 23,
    );
  }

  @override
  Future<void> mark(
    ReviewItem item, {
    required String status,
    String? note,
  }) async {
    marks.add((item.key, status, note));
    await gate?.future;
  }

  /// Если задан, отметка ждёт его — «бокс ещё отвечает».
  Completer<void>? gate;
}

Map<String, dynamic> _review(
  String key,
  String kind,
  int number,
  String who,
  String at,
  num amount,
  Map<String, dynamic> extra, {
  String? reason,
  Map<String, dynamic>? review,
}) => {
  'key': key,
  'kind': kind,
  'orderNumber': number,
  'orderType': 'DINE_IN',
  'at': at,
  'who': who,
  'amount': amount,
  'extra': extra,
  if (reason != null) 'reason': reason,
  if (review != null) 'review': review,
};

final previewReview = [
  _review('a', 'DISCOUNT', 1056, 'Айна', '2026-12-25T19:20:00', 84.5, {
    'name': 'Постоянный гость',
  }),
  _review(
    'b',
    'UNPAID_CLOSE',
    1047,
    'Айна',
    '2026-12-25T17:05:00',
    350,
    {'onTab': true, 'debtor': 'Сердар Мередов'},
    review: {
      'status': 'QUESTION',
      'note': 'кто разрешил в долг?',
      'by': 'Джерен',
      'at': '2026-12-25T18:00:00',
    },
  ),
  _review(
    'c',
    'ORDER_CANCEL',
    1040,
    'Айна',
    '2026-12-25T14:12:00',
    160,
    const {},
    reason: 'Гость ушёл, не дождавшись',
  ),
  _review(
    'd',
    'WRITE_OFF',
    1033,
    'Мерген',
    '2026-12-24T21:40:00',
    65,
    {'name': 'Салат «Цезарь» с курицей', 'unpaid': true},
    reason: 'уронили',
    review: {'status': 'CHECKED', 'by': 'Джерен', 'at': '2026-12-25T10:00:00'},
  ),
  _review('e', 'SERVICE_WAIVED', 1029, 'Айна', '2026-12-24T20:15:00', 48, {
    'name': 'Обслуживание',
  }, reason: 'просьба гостя'),
  _review(
    'f',
    'REFUND',
    1012,
    'Айна',
    '2026-12-23T13:30:00',
    70,
    const {},
    reason: 'Холодное блюдо',
  ),
];

class PromoBox extends PromotionsApiService {
  PromoBox(this.promotions);

  final List<Promotion> promotions;
  final toggled = <(String, bool)>[];

  @override
  Future<List<Promotion>> list() async => promotions;

  @override
  Future<Promotion> setActive(String id, bool isActive) async {
    toggled.add((id, isActive));
    return promotions.firstWhere((p) => p.id == id);
  }
}

Promotion _promo(
  String id,
  String name,
  String type,
  String scope, {
  num? percent,
  num? amount,
  num? maxDiscount,
  num? minOrder,
  List<int> days = const [],
  int? from,
  int? to,
  String? startsAt,
  String? endsAt,
  bool active = true,
  bool exclusive = false,
}) => Promotion.fromJson({
  'id': id,
  'nameEn': name,
  'nameRu': name,
  'type': type,
  'scope': scope,
  if (percent != null) 'percent': percent,
  if (amount != null) 'amount': amount,
  if (maxDiscount != null) 'maxDiscountAmount': maxDiscount,
  if (minOrder != null) 'minOrderAmount': minOrder,
  'daysOfWeek': days,
  if (from != null) 'timeFromMinutes': from,
  if (to != null) 'timeToMinutes': to,
  if (startsAt != null) 'startsAt': startsAt,
  if (endsAt != null) 'endsAt': endsAt,
  'isActive': active,
  'isExclusive': exclusive,
});

/// Что можно выбрать целью акции на снимках.
const previewPickEntities = <PickEntity>[
  PickEntity(id: 'c1', name: 'Шашлыки', kind: PickKind.category),
  PickEntity(id: 'c2', name: 'Салаты', kind: PickKind.category),
  PickEntity(id: 'c3', name: 'Кальяны', kind: PickKind.category),
  PickEntity(id: 'd1', name: 'Шашлык из баранины', kind: PickKind.dish),
  PickEntity(id: 'd2', name: 'Салат «Цезарь» с курицей', kind: PickKind.dish),
  PickEntity(id: 'd3', name: 'Люля-кебаб', kind: PickKind.dish),
  PickEntity(id: 'd4', name: 'Чай зелёный, чайник', kind: PickKind.dish),
  PickEntity(id: 'k1', name: 'Бизнес-ланч', kind: PickKind.combo),
];

/// Те же восемь акций, что на макете GlassPromos.
final previewPromos = [
  _promo(
    '1',
    'Счастливые часы',
    'PERCENT_OFF',
    'ORDER',
    percent: 10,
    days: [1, 2, 3, 4, 5],
    from: 14 * 60,
    to: 17 * 60,
  ),
  _promo(
    '2',
    'Скидка именинникам',
    'PERCENT_OFF',
    'ORDER',
    percent: 15,
    maxDiscount: 150,
  ),
  _promo('3', '2 + 1 на шашлык', 'BUY_X_GET_Y', 'ITEMS'),
  _promo(
    '4',
    'Бизнес-ланч',
    'FIXED_PRICE',
    'ITEMS',
    amount: 65,
    days: [1, 2, 3, 4, 5],
    from: 12 * 60,
    to: 15 * 60,
  ),
  _promo(
    '5',
    'Минус 50 от 500',
    'FIXED_OFF',
    'ORDER',
    amount: 50,
    minOrder: 500,
    exclusive: true,
  ),
  _promo(
    '6',
    'Новогодняя неделя',
    'PERCENT_OFF',
    'ORDER',
    percent: 20,
    startsAt: '2026-12-25T12:00:00',
    endsAt: '2026-12-31T12:00:00',
  ),
  _promo(
    '7',
    'Кальян по будням',
    'PERCENT_OFF',
    'ITEMS',
    percent: 25,
    days: [1, 2, 3, 4],
    from: 22 * 60,
    to: 2 * 60,
    active: false,
  ),
  _promo('8', 'Чай в подарок к плову', 'BUY_X_GET_Y', 'ITEMS', active: false),
];

class DebtBox extends DebtsApiService {
  DebtBox(this.debts) : super(authService: null);

  final List<Debt> debts;
  final repaid = <(String, String, double)>[];

  /// Погашенные целиком: из списка «не погашены» они уходят.
  final _gone = <String>{};

  /// Если задан, запрос погашения ждёт его — «бокс ещё отвечает».
  Completer<void>? gate;

  /// Если задано, запрос погашения кончается этой ошибкой.
  Object? failure;

  @override
  Future<({double totalOwed, List<Debt> debts})> list({
    String status = 'open',
    String? debtorKind,
    String? query,
  }) async => (
    totalOwed: 1850.0,
    debts: [
      for (final d in debts)
        if (!_gone.contains(d.id)) d,
    ],
  );

  @override
  Future<Debt> repay({
    required String debtId,
    required String type,
    required double amount,
  }) async {
    repaid.add((debtId, type, amount));
    await gate?.future;
    if (failure != null) throw failure!;
    final debt = debts.firstWhere((d) => d.id == debtId);
    if (amount >= debt.remaining - 0.001) _gone.add(debtId);
    return debt;
  }
}

Debt _debt(
  String id,
  int number,
  String name,
  String at,
  num amount, {
  String kind = 'CUSTOMER',
  String? phone,
  List<String> roles = const [],
  num repaid = 0,
  bool linked = true,
  String? note,
  List<Map<String, dynamic>> history = const [],
}) => Debt.fromJson({
  'id': id,
  'orderId': 'o-$id',
  'orderNumber': number,
  'debtorKind': kind,
  'debtorId': linked ? 'p-$id' : null,
  'linked': linked,
  'debtorName': name,
  'debtorPhone': phone,
  'debtorRoles': roles,
  'amount': amount.toStringAsFixed(2),
  'repaidAmount': repaid.toStringAsFixed(2),
  'remaining': (amount - repaid).toStringAsFixed(2),
  'note': note,
  'createdAt': at,
  'closedAt': null,
  'payments': const [],
  'history': history,
});

final previewDebts = [
  _debt(
    '1',
    1042,
    'Сердар Мередов',
    '2026-12-24T21:14:00',
    350,
    phone: '+993 62 10-20-30',
  ),
  _debt(
    '2',
    1038,
    'Мерген',
    '2026-12-24T18:40:00',
    45,
    kind: 'STAFF',
    roles: const ['WAITER'],
    note: 'обед',
  ),
  _debt(
    '3',
    1017,
    'Довлет Аманов',
    '2026-12-22T22:05:00',
    800,
    phone: '+993 61 10-20-30',
    repaid: 500,
    note: 'день рождения',
  ),
  _debt(
    '4',
    1009,
    '',
    '2026-12-21T23:10:00',
    160,
    linked: false,
    history: const [
      {
        'action': 'debt.unlinked',
        'from': {'kind': 'STAFF', 'id': 'u1', 'name': 'Керим'},
        'to': null,
        'reason': 'уволился',
        'actorName': 'Айна',
      },
    ],
  ),
  _debt(
    '5',
    998,
    'Гульшат',
    '2026-12-20T20:31:00',
    215,
    phone: '+993 63 55-66-77',
  ),
  _debt(
    '6',
    990,
    'Айна',
    '2026-12-19T15:02:00',
    60,
    kind: 'STAFF',
    roles: const ['CASHIER'],
  ),
  _debt(
    '7',
    981,
    'Арслан',
    '2026-12-18T19:48:00',
    220,
    phone: '+993 61 33-22-11',
  ),
];

/// Раздел внутри оболочки кассы (шторка и верхняя полоса настоящие).
Future<void> pumpSection(
  WidgetTester tester,
  Size size, {
  required DashboardTab tab,
  required Widget body,
  bool softShadows = false,
}) async {
  await setGlassSize(tester, size, softShadows: softShadows);
  await tester.pumpWidget(
    shellApp(
      home: GlassShellDemo(selected: tab, body: body),
    ),
  );
  await tester.pumpAndSettle();
}

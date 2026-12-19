// Один счёт — это пять-шесть событий подряд. Касса не должна на каждое
// перечитывать всё заново, но последнее обязана увидеть.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/blocs.dart';
import 'package:tap_console/models/paginated_orders.dart';
import 'package:tap_console/models/restaurant_hall.dart';
import 'package:tap_console/models/restaurant_table.dart';
import 'package:tap_console/models/staff_member.dart';
import 'package:tap_console/providers/order_provider.dart';
import 'package:tap_console/services/iam_api_service.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/services/tables_api_service.dart';

class _Orders implements OrdersApiService {
  int asked = 0;
  final answers = <Completer<PaginatedOrders>>[];

  @override
  Future<PaginatedOrders> fetchOrders({
    int page = 1,
    int limit = 25,
    String? status,
    String? tableId,
    String? search,
    String? orderType,
    DateTime? dateFrom,
    DateTime? dateTo,
    bool settledToday = false,
  }) {
    asked++;
    answers.add(Completer());
    return answers.last.future;
  }

  void answer(int i, {int total = 0}) => answers[i].complete(
    PaginatedOrders(
      items: const [],
      total: total,
      page: 1,
      limit: 25,
      totalPages: 1,
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Tables implements TablesApiService {
  int asked = 0;
  final gate = <Completer<void>>[];

  @override
  Future<List<RestaurantHall>> fetchHalls() async {
    asked++;
    gate.add(Completer());
    await gate.last.future;
    return const [];
  }

  @override
  Future<List<RestaurantTable>> fetchTables({String? hallId}) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Iam implements IamApiService {
  @override
  Future<List<StaffMember>> fetchStaff() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('шесть событий подряд — два запроса, и верен последний', () async {
    final api = _Orders();
    final provider = OrderProvider(ordersApiService: api);

    final handled = [
      for (var i = 0; i < 6; i++)
        provider.handleEventForTest({'type': 'ORDER_UPDATED'}),
    ];
    await pumpEventQueue();
    expect(api.asked, 1);

    api.answer(0, total: 1);
    await pumpEventQueue();
    expect(api.asked, 2, reason: 'то, что пришло в пути, спрошено ещё раз');

    api.answer(1, total: 7);
    await Future.wait(handled);
    expect(api.asked, 2);
    expect(provider.totalOrders, 7);

    // Следующее событие снова спрашивает сразу.
    final later = provider.handleEventForTest({'type': 'ORDER_UPDATED'});
    await pumpEventQueue();
    expect(api.asked, 3);
    api.answer(2);
    await later;
  });

  test('зал перечитывается так же', () async {
    final tables = _Tables();
    final bloc = TablesControlBloc(apiService: tables, iamApiService: _Iam());
    for (var i = 0; i < 6; i++) {
      bloc.add(const TablesControlFetchAll());
    }
    await pumpEventQueue();
    expect(tables.asked, 1);
    tables.gate[0].complete();
    await pumpEventQueue();
    expect(tables.asked, 2);
    tables.gate[1].complete();
    await pumpEventQueue();
    expect(tables.asked, 2);
    expect(bloc.state.isLoading, isFalse);
    await bloc.close();
  });
}

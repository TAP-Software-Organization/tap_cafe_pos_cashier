import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/blocs/tables_control/tables_control.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/services/iam_api_service.dart';
import 'package:tap_console/services/tables_api_service.dart';

/// Порядок залов и столов перетаскиванием и отказ в удалении
/// (Расул, 24 дек 2026).
class _Box extends TablesApiService {
  List<String> halls = ['h1', 'h2', 'h3'];
  List<String> tables = ['a', 'b', 'c'];
  final List<List<String>> saved = [];
  Object? refuse;
  int reads = 0;

  /// Пока не отпустят, бокс молчит.
  Completer<void>? gate;

  @override
  Future<List<RestaurantHall>> fetchHalls() async {
    reads++;
    return [
      for (final id in halls) RestaurantHall(id: id, branchId: 'b', name: id),
    ];
  }

  @override
  Future<List<RestaurantTable>> fetchTables({String? hallId}) async => [
    for (final id in tables) RestaurantTable(id: id, hallId: 'h1', name: id),
    const RestaurantTable(id: 'z', hallId: 'h2', name: 'z'),
  ];

  @override
  Future<void> reorderHalls(List<String> ids) async {
    await gate?.future;
    if (refuse != null) throw refuse!;
    saved.add(ids);
    halls = ids;
  }

  @override
  Future<void> reorderTables(String hallId, List<String> ids) async {
    if (refuse != null) throw refuse!;
    saved.add([hallId, ...ids]);
    tables = ids;
  }

  @override
  Future<void> deleteTable(String id) async {
    if (refuse != null) throw refuse!;
    tables = tables.where((t) => t != id).toList();
  }
}

class _NoStaff extends IamApiService {
  @override
  Future<List<StaffMember>> fetchStaff() async => const [];
}

void main() {
  late _Box box;
  late TablesControlBloc bloc;

  List<String> halls() => [for (final h in bloc.state.halls) h.id];
  List<String> tables() => [for (final t in bloc.state.tables) t.id];
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() async {
    box = _Box();
    bloc = TablesControlBloc(apiService: box, iamApiService: _NoStaff());
    bloc.add(const TablesControlFetchAll());
    await bloc.stream.firstWhere((s) => !s.isLoading && s.halls.isNotEmpty);
  });
  tearDown(() => bloc.close());

  test('места считаются так, как их отдаёт ReorderableListView', () {
    expect(movedIds(['a', 'b', 'c'], 0, 3), ['b', 'c', 'a']);
    expect(movedIds(['a', 'b', 'c'], 2, 0), ['c', 'a', 'b']);
    expect(movedIds(['a', 'b', 'c'], 1, 2), ['a', 'b', 'c']);
  });

  test('зал встаёт на место сразу, не дожидаясь бокса', () async {
    box.gate = Completer<void>();
    bloc.add(const TablesControlReorderHalls(['h3', 'h1', 'h2']));
    await settle();
    expect(halls(), ['h3', 'h1', 'h2']);
    expect(box.saved, isEmpty);

    box.gate!.complete();
    await settle();
    await settle();
    expect(box.saved, [
      ['h3', 'h1', 'h2'],
    ]);
    expect(halls(), ['h3', 'h1', 'h2']);
  });

  test('столы переставляются внутри своего зала, чужие стоят', () async {
    bloc.add(
      const TablesControlReorderTables(hallId: 'h1', ids: ['c', 'a', 'b']),
    );
    await settle();
    expect(tables(), ['c', 'a', 'b', 'z']);
    await settle();
    expect(box.saved, [
      ['h1', 'c', 'a', 'b'],
    ]);
  });

  test('два перетаскивания подряд: запросы по очереди, зал читается один раз, '
      'и первое не возвращает на место второе', () async {
    final before = box.reads;
    box.gate = Completer<void>();
    final seen = <String>[];
    final sub = bloc.stream.listen((s) => seen.add(halls().join()));
    bloc.add(const TablesControlReorderHalls(['h2', 'h1', 'h3']));
    bloc.add(const TablesControlReorderHalls(['h2', 'h3', 'h1']));
    await settle();
    box.gate!.complete();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await sub.cancel();

    expect(box.saved, [
      ['h2', 'h1', 'h3'],
      ['h2', 'h3', 'h1'],
    ]);
    expect(box.reads, before + 1);
    expect(halls(), ['h2', 'h3', 'h1']);
    expect(seen.last, 'h2h3h1');
  });

  test(
    'прежний бокс порядка не знает: всё на своих местах и сказано почему',
    () async {
      box.refuse = const TablesOrderUnsupportedException();
      bloc.add(const TablesControlReorderHalls(['h3', 'h1', 'h2']));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(halls(), ['h1', 'h2', 'h3']);
      expect(bloc.state.error, kFloorOrderUnsupported);
    },
  );

  test('отказ в удалении показывается словами бокса, стол остаётся', () async {
    box.refuse = const TablesRefusedException('На столе «a» открыт заказ');
    bloc.add(const TablesControlDeleteTable('a'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.error, 'На столе «a» открыт заказ');
    expect(tables(), contains('a'));

    box.refuse = null;
    bloc.add(const TablesControlDeleteTable('a'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(tables(), isNot(contains('a')));
    expect(bloc.state.error, isNull);
  });
}

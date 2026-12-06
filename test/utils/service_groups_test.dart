import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/services/settings_api_service.dart';
import 'package:tap_console/utils/service_groups.dart';

ServiceChargeRow row(
  String id, {
  String name = 'Сервис',
  double amount = 10,
  String? hallId,
  String? tableId,
}) => ServiceChargeRow(
  id: id,
  name: name,
  chargeType: 'PERCENT',
  amount: amount,
  hallId: hallId,
  tableId: tableId,
  isAuto: true,
);

const floor = [
  ServiceFloorHall(
    id: 'h1',
    name: 'Зал 1',
    tables: [
      ServiceFloorTable(id: 't1', name: 'Stol 1'),
      ServiceFloorTable(id: 't2', name: 'Stol 2'),
    ],
  ),
  ServiceFloorHall(
    id: 'h2',
    name: 'Зал 2',
    tables: [ServiceFloorTable(id: 't3', name: 'Stol 3')],
  ),
];

void main() {
  test('строки, одинаковые во всём, кроме места, — одна услуга', () {
    final groups = groupServiceCharges([
      row('a', hallId: 'h2'),
      row('b', tableId: 't1'),
      row('c', name: 'VIP', amount: 50),
      row('d', tableId: 't2', amount: 10.001),
    ]);
    expect(groups, hasLength(2));
    expect(groups.first.rows.map((r) => r.id), ['a', 'b', 'd']);
    expect(groups.first.where.hallIds, ['h2']);
    expect(groups.first.where.tableIds, ['t1', 't2']);
    expect(groups.last.where.everywhere, isTrue);
  });

  test('стол зала, выбранного целиком, отдельно не пишется', () {
    final w = normalizeWhere(
      const ServiceWhere(hallIds: ['h1', 'gone'], tableIds: ['t1', 't3']),
      floor,
    );
    expect(w.hallIds, ['h1']);
    expect(w.tableIds, ['t3']);
  });

  test('зал целиком забывает свои отдельные столы', () {
    final w = toggleHall(const ServiceWhere(tableIds: ['t1', 't3']), floor[0]);
    expect(w.hallIds, ['h1']);
    expect(w.tableIds, ['t3']);
  });

  test('подпись: залы, потом столы', () {
    final parts = whereParts(
      const ServiceWhere(hallIds: ['h2'], tableIds: ['t1', 't2']),
      floor,
    )!;
    expect(parts.halls, ['Зал 2']);
    expect(parts.tables, ['Stol 1', 'Stol 2']);
    expect(whereParts(const ServiceWhere(everywhere: true), floor), isNull);
  });

  test('сохранение: свои места правятся, лишние строки переезжают', () {
    final plan = planServiceSave([
      row('a', hallId: 'h2'),
      row('b', tableId: 't1'),
      row('c', tableId: 't2'),
    ], const ServiceWhere(hallIds: ['h1'], tableIds: ['t1']));
    expect(plan.keep.map((r) => r.id), ['b']);
    expect(plan.move.map((m) => (m.$1.id, m.$2.hallId)), [('a', 'h1')]);
    expect(plan.create, isEmpty);
    expect(plan.delete.map((r) => r.id), ['c']);
  });

  test('сохранение: новых мест больше, чем строк — создаются', () {
    final plan = planServiceSave([
      row('a'),
    ], const ServiceWhere(hallIds: ['h1', 'h2']));
    expect(plan.move.single.$2.hallId, 'h1');
    expect(plan.create.single.hallId, 'h2');
    expect(plan.delete, isEmpty);
  });
}

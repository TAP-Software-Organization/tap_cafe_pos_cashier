import '../services/settings_api_service.dart';

/// Одна услуга на много столов — как её видит касса.
///
/// В таблице у строки услуги один зал или один стол (так её читает бокс).
/// «Сервис 10% на Зал 2 и четыре стола Зала 1» — это пять строк с одинаковым
/// именем и ценой. Кабинет собирает их в одну услугу; касса делает то же
/// самое, по тому же ключу (`groupServiceCharges` в gateway), чтобы оба
/// экрана показывали одно и то же.

/// Где стоит услуга: на всех столах или на выбранных залах и столах.
class ServiceWhere {
  const ServiceWhere({
    this.everywhere = false,
    this.hallIds = const [],
    this.tableIds = const [],
  });

  final bool everywhere;
  final List<String> hallIds;
  final List<String> tableIds;

  bool get isEmpty => !everywhere && hallIds.isEmpty && tableIds.isEmpty;

  ServiceWhere copyWith({
    bool? everywhere,
    List<String>? hallIds,
    List<String>? tableIds,
  }) => ServiceWhere(
    everywhere: everywhere ?? this.everywhere,
    hallIds: hallIds ?? this.hallIds,
    tableIds: tableIds ?? this.tableIds,
  );
}

/// Зал с его столами — ровно то, что нужно выбору места.
class ServiceFloorHall {
  const ServiceFloorHall({
    required this.id,
    required this.name,
    this.tables = const [],
  });

  final String id;
  final String name;
  final List<ServiceFloorTable> tables;
}

class ServiceFloorTable {
  const ServiceFloorTable({required this.id, required this.name});
  final String id;
  final String name;
}

/// Строки одной услуги и где она стоит.
class ServiceGroup {
  const ServiceGroup({required this.rows, required this.where});

  /// В порядке, в котором бокс их отдал; первая — «лицо» услуги.
  final List<ServiceChargeRow> rows;
  final ServiceWhere where;

  ServiceChargeRow get first => rows.first;
  String get id => first.id;
}

String _key(ServiceChargeRow r) => [
  r.name.trim(),
  r.nameRu?.trim().isEmpty ?? true ? '' : r.nameRu!.trim(),
  r.nameTm?.trim().isEmpty ?? true ? '' : r.nameTm!.trim(),
  r.direction,
  r.chargeType,
  r.amount.toStringAsFixed(2),
  r.isAuto,
  r.isActive,
].join('\u0001');

/// Строки, одинаковые во всём, кроме места, — одна услуга.
List<ServiceGroup> groupServiceCharges(List<ServiceChargeRow> rows) {
  final groups = <String, List<ServiceChargeRow>>{};
  for (final r in rows) {
    groups.putIfAbsent(_key(r), () => []).add(r);
  }
  return [
    for (final list in groups.values)
      ServiceGroup(
        rows: list,
        where: ServiceWhere(
          everywhere: list.any((r) => r.tableId == null && r.hallId == null),
          hallIds: [
            for (final r in list)
              if (r.tableId == null && r.hallId != null) r.hallId!,
          ],
          tableIds: [
            for (final r in list)
              if (r.tableId != null) r.tableId!,
          ],
        ),
      ),
  ];
}

/// Выбор, приведённый к тому, что запишется: стол зала, выбранного целиком,
/// отдельно не пишется (бокс поставил бы ему услугу дважды), а зал или стол,
/// которого больше нет на плане, отбрасывается.
ServiceWhere normalizeWhere(ServiceWhere w, List<ServiceFloorHall> halls) {
  if (w.everywhere) return const ServiceWhere(everywhere: true);
  final known = {for (final h in halls) h.id};
  final hallIds = [
    for (final id in w.hallIds)
      if (known.contains(id)) id,
  ];
  final whole = hallIds.toSet();
  final tableIds = <String>[];
  for (final h in halls) {
    if (whole.contains(h.id)) continue;
    for (final t in h.tables) {
      if (w.tableIds.contains(t.id)) tableIds.add(t.id);
    }
  }
  return ServiceWhere(hallIds: hallIds, tableIds: tableIds);
}

/// Включить или выключить один стол.
ServiceWhere toggleTable(ServiceWhere w, String tableId) {
  final on = w.tableIds.contains(tableId);
  return w.copyWith(
    everywhere: false,
    tableIds: on
        ? [
            for (final id in w.tableIds)
              if (id != tableId) id,
          ]
        : [...w.tableIds, tableId],
  );
}

/// Включить или выключить зал целиком; его отдельные столы при этом
/// забываются — зал их и так покрывает.
ServiceWhere toggleHall(ServiceWhere w, ServiceFloorHall hall) {
  final on = w.hallIds.contains(hall.id);
  final own = {for (final t in hall.tables) t.id};
  return w.copyWith(
    everywhere: false,
    hallIds: on
        ? [
            for (final id in w.hallIds)
              if (id != hall.id) id,
          ]
        : [...w.hallIds, hall.id],
    tableIds: [
      for (final id in w.tableIds)
        if (!own.contains(id)) id,
    ],
  );
}

/// Подпись места: «Зал 2 · 4 стола (Stol 2, Stol 4, Stol 5, Stol 6)».
/// Пустые части не пишутся; `null` — услуга стоит везде.
({List<String> halls, List<String> tables})? whereParts(
  ServiceWhere w,
  List<ServiceFloorHall> halls,
) {
  if (w.everywhere) return null;
  final hallNames = [
    for (final h in halls)
      if (w.hallIds.contains(h.id)) h.name,
  ];
  final tableNames = <String>[];
  for (final h in halls) {
    for (final t in h.tables) {
      if (w.tableIds.contains(t.id)) tableNames.add(t.name);
    }
  }
  return (halls: hallNames, tables: tableNames);
}

/// Одно место, куда встаёт строка услуги.
class ServicePlace {
  const ServicePlace({this.hallId, this.tableId});
  final String? hallId;
  final String? tableId;

  bool get everywhere => hallId == null && tableId == null;

  @override
  bool operator ==(Object other) =>
      other is ServicePlace &&
      other.hallId == hallId &&
      other.tableId == tableId;

  @override
  int get hashCode => Object.hash(hallId, tableId);
}

List<ServicePlace> placesOf(ServiceWhere w) => w.everywhere
    ? const [ServicePlace()]
    : [
        for (final h in w.hallIds) ServicePlace(hallId: h),
        for (final t in w.tableIds) ServicePlace(tableId: t),
      ];

ServicePlace placeOfRow(ServiceChargeRow r) => r.tableId != null
    ? ServicePlace(tableId: r.tableId)
    : ServicePlace(hallId: r.hallId);

/// Что сделать со строками группы, чтобы она встала на новые места.
///
/// Строка, чьё место осталось, правится на месте. Лишние строки переезжают
/// на новые места — id сохраняется, и открытый заказ, на котором эта услуга
/// уже стоит, не получит её второй раз. Что не хватило — создаётся, что
/// осталось без места — удаляется.
class ServiceSavePlan {
  const ServiceSavePlan({
    required this.keep,
    required this.move,
    required this.create,
    required this.delete,
  });

  /// Строки, которые остаются на своём месте (правится только цена/имя).
  final List<ServiceChargeRow> keep;

  /// Строка → новое место.
  final List<(ServiceChargeRow, ServicePlace)> move;

  /// Новые места без строки.
  final List<ServicePlace> create;

  /// Строки, которым места не осталось.
  final List<ServiceChargeRow> delete;
}

ServiceSavePlan planServiceSave(
  List<ServiceChargeRow> existing,
  ServiceWhere target,
) {
  final wanted = placesOf(target).toList();
  final keep = <ServiceChargeRow>[];
  final spare = <ServiceChargeRow>[];
  for (final r in existing) {
    final p = placeOfRow(r);
    if (wanted.remove(p)) {
      keep.add(r);
    } else {
      spare.add(r);
    }
  }
  final move = <(ServiceChargeRow, ServicePlace)>[];
  while (spare.isNotEmpty && wanted.isNotEmpty) {
    move.add((spare.removeAt(0), wanted.removeAt(0)));
  }
  return ServiceSavePlan(keep: keep, move: move, create: wanted, delete: spare);
}

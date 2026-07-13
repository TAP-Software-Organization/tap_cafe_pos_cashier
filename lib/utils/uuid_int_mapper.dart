/// Assigns stable, incrementing `int` ids to UUID strings, for reusing
/// existing int-keyed models/widgets (cart, product grid, etc.) with menu
/// data coming from an API that uses UUIDs.
///
/// The mapping only needs to stay stable for the lifetime of the app run;
/// it is not persisted and is not meant to be sent back to any backend.
class UuidIntMapper {
  final Map<String, int> _uuidToInt = {};
  final Map<int, String> _intToUuid = {};
  int _next = 1;

  /// Returns the int id for [uuid], assigning a new one on first sight.
  int idFor(String uuid) {
    return _uuidToInt.putIfAbsent(uuid, () {
      final id = _next++;
      _intToUuid[id] = uuid;
      return id;
    });
  }

  /// Reverse lookup: the original UUID for a previously assigned int id.
  String? uuidFor(int id) => _intToUuid[id];
}

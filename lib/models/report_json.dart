/// A read-only view over one answer of the box's `/reports/*` routes.
///
/// Those routes copy the cloud cabinet's JSON byte for byte, and the cabinet
/// is free to add fields to it; the till only reads what it draws. Money comes
/// as numbers in most reports and as strings in a few («Долги» sends
/// `"54.00"`, stock sends Prisma decimals) — every getter here takes either,
/// and a field that is missing reads as zero or null, never as a crash.
class ReportJson {
  const ReportJson(this.raw);

  ReportJson.empty() : raw = const {};

  final Map<String, dynamic> raw;

  dynamic operator [](String key) => raw[key];

  bool has(String key) => raw[key] != null;

  /// A number (money, quantity, share). Zero when missing.
  double n(String key) => toNum(raw[key]);

  /// A count. Zero when missing.
  int i(String key) => toNum(raw[key]).round();

  /// A string, or null when missing or empty.
  String? s(String key) {
    final v = raw[key];
    if (v == null) return null;
    final text = '$v';
    return text.isEmpty ? null : text;
  }

  /// A nested object; empty when missing.
  ReportJson o(String key) {
    final v = raw[key];
    return v is Map
        ? ReportJson(Map<String, dynamic>.from(v))
        : ReportJson.empty();
  }

  /// A list of objects; empty when missing.
  List<ReportJson> l(String key) {
    final v = raw[key];
    if (v is! List) return const [];
    return [
      for (final e in v)
        if (e is Map) ReportJson(Map<String, dynamic>.from(e)),
    ];
  }

  /// A date-time, in the till's zone.
  DateTime? at(String key) => DateTime.tryParse('${raw[key]}')?.toLocal();

  /// The dish / category / product name in the till's language: `nameRu` /
  /// `nameTm` when they are there, else the base name.
  String name(String lang, {String base = 'name'}) {
    final ru = s('${base}Ru');
    final tm = s('${base}Tm');
    final en = s('${base}En');
    if (lang == 'ru' && ru != null) return ru;
    if (lang == 'tm' && tm != null) return tm;
    return s(base) ?? en ?? ru ?? tm ?? '';
  }

  static double toNum(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse('$v') ?? 0;
  }
}

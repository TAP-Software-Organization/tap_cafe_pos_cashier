/// The name an order line recorded, in [lang].
///
/// A line snapshots the name so a later rename — or a deletion — cannot
/// rewrite what the guest ordered. It snapshots all three languages, but only
/// since the columns existed, and an order that arrived over sync carries
/// whatever the server that took it had, often the English name alone. So:
/// the snapshot in this language when there is one, else the catalog entry the
/// line came from, else the English snapshot.
String resolveSnapshotName(
  String lang,
  String snapshot,
  String? ru,
  String? tm,
  String? Function() fromCatalog,
) {
  final localized = lang == 'ru' ? ru : (lang == 'tm' ? tm : null);
  if (localized != null && localized.trim().isNotEmpty) return localized;
  if (lang == 'en') return snapshot;
  return fromCatalog() ?? snapshot;
}

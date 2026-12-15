import '../l10n/app_localizations.dart';
import '../models/table_time.dart';

/// Как говорят о времени стола — часы на карточке и часы в отчёте.
///
/// Жило при экране «Время столов», откуда это тянули к себе и план зала, и
/// панель, и отчёт. Экрана больше нет — игра переехала на план зала, — а
/// счёт времени остался общим, и место ему здесь, а не при одном из тех,
/// кто его показывает.

/// Сколько натикало и на сколько — с секундами, которые прошли после ответа
/// бокса. Пауза не тикает.
({int seconds, double amount}) liveTime(TableTimeTile tile, DateTime since) {
  final session = tile.session;
  if (session == null) return (seconds: 0, amount: 0);
  final base = session.elapsedSeconds;
  if (!session.running) {
    return (seconds: base, amount: session.amount);
  }
  final extra = DateTime.now().difference(since).inSeconds.clamp(0, 24 * 3600);
  final price = tile.pricePerHour ?? 0;
  return (seconds: base + extra, amount: session.amount + price * extra / 3600);
}

int minutesLeft(DateTime until) {
  final left = until.difference(DateTime.now()).inMinutes;
  return left < 0 ? 0 : left;
}

/// «1:40:05» — часы бильярдной, где спорят о минутах.
String formatClock(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}

/// «1 ч 40 мин» — так время называют в чеке и в отчёте.
String humanMinutes(AppLocalizations l10n, int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return l10n.ttMinutesShort(m);
  if (m == 0) return l10n.ttHoursShort(h);
  return '${l10n.ttHoursShort(h)} ${l10n.ttMinutesShort(m)}';
}

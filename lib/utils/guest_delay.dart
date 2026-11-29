/// «Не успеваем на N%» (карточка #170): то же правило, что у бокса и сервера
/// (`guest-delay.ts`) — время гостя ×(1 + N/100), вверх до 5 минут; при
/// N = 0 как есть. Касса им только показывает пример в настройках.
const int delayPercentMax = 300;
const List<int> delayPercentQuick = [0, 25, 50, 100];

int guestMinutes(int minutes, int percent) {
  final p = percent.clamp(0, delayPercentMax);
  if (p == 0 || minutes <= 0) return minutes;
  final padded = (minutes * (100 + p) + 99) ~/ 100; // вверх до минуты
  return ((padded + 4) ~/ 5) * 5; // вверх до 5 минут
}

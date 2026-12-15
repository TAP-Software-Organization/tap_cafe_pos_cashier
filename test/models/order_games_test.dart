import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/table_time.dart';

import '../support/table_time_fakes.dart';

void main() {
  test('игры счёта: партии, должники и ушедшие', () {
    final games = OrderGames.fromJson(orderGamesJson());

    expect(games.running, isTrue);
    expect(games.games.single.tableName, 'VIP 1');
    expect(games.games.single.rounds.last.payers, ['Мурат', 'Айдар']);
    expect(games.playerNames, ['Мурат', 'Айдар']);
    // «Общее» — последним: сначала те, у кого есть имя.
    expect(games.payers.map((p) => p.name), ['Мурат', 'Айдар', null]);
    expect(games.payers.first.due, 50);
    expect(games.settled.single.name, 'Гость 1');
    expect(games.settled.single.paid, isFalse);
    expect(games.timeDue, 60);
  });

  test('пустой ответ не роняет экран', () {
    final games = OrderGames.fromJson({'orderId': 'o1'});
    expect(games.games, isEmpty);
    expect(games.settled, isEmpty);
    expect(games.timeDue, 0);
  });

  test('плитка стола знает, на чей счёт игра', () {
    Map<String, dynamic> tile(String? orderTableId) => {
      'tableId': 'vip1',
      'tableName': 'VIP 1',
      'sellsTime': true,
      'orderId': 'o12',
      'orderNumber': 12,
      'orderTableId': ?orderTableId,
    };
    expect(TableTimeTile.fromJson(tile('t3')).billElsewhere, isTrue);
    expect(TableTimeTile.fromJson(tile('vip1')).billElsewhere, isFalse);
    // Бокс старше 1.1.43 поля не присылает: счёт тогда всегда свой.
    expect(TableTimeTile.fromJson(tile(null)).billElsewhere, isFalse);
  });
}

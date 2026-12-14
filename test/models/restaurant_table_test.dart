import 'package:tap_console/models/restaurant_table.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RestaurantTable.fromJson', () {
    test('reads what the floor grid needs', () {
      // The tables API used to report only how many orders were waiting to be
      // accepted, which said nothing about whether a table had a live bill.
      final table = RestaurantTable.fromJson(const {
        'id': 't1',
        'hallId': 'h1',
        'name': 'Table 1',
        'maxPeople': 4,
        'pendingOrdersCount': 0,
        'openOrdersCount': 1,
        'dueTotal': '44.88',
      });

      expect(table.openOrdersCount, 1);
      expect(table.dueTotal, 44.88);
      expect(table.isBusy, isTrue);
    });

    test('a table with no live order is free', () {
      final table = RestaurantTable.fromJson(const {
        'id': 't2',
        'hallId': 'h1',
        'name': 'Table 2',
        'openOrdersCount': 0,
        'dueTotal': '0.00',
      });

      expect(table.isBusy, isFalse);
      expect(table.dueTotal, 0);
    });

    test('an order waiting to be accepted still makes the table busy', () {
      // pendingOrdersCount counts a subset of openOrdersCount; a guest order
      // nobody has taken yet is still a bill on that table.
      final table = RestaurantTable.fromJson(const {
        'id': 't3',
        'hallId': 'h1',
        'name': 'Table 3',
        'pendingOrdersCount': 1,
        'openOrdersCount': 1,
        'dueTotal': '12.00',
      });

      expect(table.pendingOrdersCount, 1);
      expect(table.isBusy, isTrue);
    });

    test('an older backend without the new fields reads as free', () {
      // Better a quiet floor than every table wrongly marked busy.
      final table = RestaurantTable.fromJson(const {
        'id': 't4',
        'hallId': 'h1',
        'name': 'Table 4',
      });

      expect(table.openOrdersCount, 0);
      expect(table.dueTotal, 0);
      expect(table.isBusy, isFalse);
    });

    test('copyWith keeps the floor figures', () {
      final table = RestaurantTable.fromJson(const {
        'id': 't5',
        'hallId': 'h1',
        'name': 'Table 5',
        'openOrdersCount': 2,
        'dueTotal': '30.00',
      });

      final renamed = table.copyWith(name: 'Table 5A');
      expect(renamed.openOrdersCount, 2);
      expect(renamed.dueTotal, 30);
    });
  });

  /// Tables pushed together for a banquet: one bill on the head, the rest
  /// named on its card.
  group('joined tables', () {
    RestaurantTable head() => RestaurantTable.fromJson(const {
      'id': 't1',
      'hallId': 'h1',
      'name': 'Table 1',
      'maxPeople': 4,
      'seats': 10,
      'joinedTables': [
        {'id': 't2', 'name': 'Table 2', 'maxPeople': 2},
        {'id': 't3', 'name': 'Table 3', 'maxPeople': 4},
      ],
    });

    test('reads the party and what it seats', () {
      final table = head();

      expect(table.hasJoinedTables, isTrue);
      expect(table.joinedTables.map((t) => t.name), ['Table 2', 'Table 3']);
      // Its own four places plus the six it was pushed against.
      expect(table.seats, 10);
      expect(table.maxPeople, 4);
    });

    test('a table on its own seats what it always did', () {
      final table = RestaurantTable.fromJson(const {
        'id': 't9',
        'hallId': 'h1',
        'name': 'Table 9',
        'maxPeople': 6,
      });

      expect(table.hasJoinedTables, isFalse);
      expect(table.isJoinedToAnother, isFalse);
      expect(table.seats, 6);
    });

    test('a server that knows nothing about joining still seats a table', () {
      // No `seats` in the payload: fall back to the table's own places rather
      // than to zero, which would read as a table nobody can sit at.
      final table = RestaurantTable.fromJson(const {
        'id': 't9',
        'hallId': 'h1',
        'name': 'Table 9',
        'maxPeople': 6,
      });

      expect(table.seats, 6);
    });

    test('a table pushed into someone else\'s party says so', () {
      final table = RestaurantTable.fromJson(const {
        'id': 't2',
        'hallId': 'h1',
        'name': 'Table 2',
        'parentTableId': 't1',
      });

      expect(table.isJoinedToAnother, isTrue);
      expect(table.hasJoinedTables, isFalse);
    });

    test('copyWith keeps the party together', () {
      final renamed = head().copyWith(name: 'Head');

      expect(renamed.joinedTables, hasLength(2));
      expect(renamed.seats, 10);
    });
  });

  /// The floor status the server keeps. OCCUPIED it sets and clears itself;
  /// RESERVED a person sets by hand, and nothing else in the payload records
  /// that a table is being held for someone.
  group('floor status', () {
    RestaurantTable with_({
      String? status,
      int openOrders = 0,
      String? session,
    }) => RestaurantTable.fromJson({
      'id': 't1',
      'hallId': 'h1',
      'name': 'Table 1',
      'openOrdersCount': openOrders,
      if (status != null) 'status': status,
      if (session != null)
        'timer': {
          'id': 's1',
          'status': session,
          'minutes': 20,
          'seconds': 1200,
          'amount': '23.33',
        },
    });

    test('reads what the server stores', () {
      expect(with_(status: 'FREE').status, TableFloorStatus.free);
      expect(with_(status: 'OCCUPIED').status, TableFloorStatus.occupied);
      expect(with_(status: 'RESERVED').status, TableFloorStatus.reserved);
    });

    test('a status this build has never heard of reads as free', () {
      // A newer server adding a fourth value must not make every table on the
      // floor unselectable, or read as something it is not.
      expect(with_(status: 'CLEANING').status, TableFloorStatus.free);
      expect(with_(status: '').status, TableFloorStatus.free);
    });

    test('a server that does not send it at all reads as free', () {
      expect(with_().status, TableFloorStatus.free);
      expect(with_().floorStatus, TableFloorStatus.free);
    });

    test('a live bill decides, whatever the stored status says', () {
      // The server clears OCCUPIED when the last order closes, so the stored
      // value can lag a bill by a moment. Every other surface in the console
      // calls a table busy from openOrdersCount, and this agrees with them.
      expect(
        with_(status: 'FREE', openOrders: 1).floorStatus,
        TableFloorStatus.occupied,
      );
      expect(with_(status: 'OCCUPIED').floorStatus, TableFloorStatus.free);
    });

    test('идущая игра занимает стол, как и счёт', () {
      // Бильярдный стол, на котором катают партию, но пока ничего не
      // заказали: заказов нет, брони нет — и до этой проверки карточка
      // рисовалась зелёным «Свободен» с бегущим таймером под самым словом.
      expect(with_(session: 'RUNNING').floorStatus, TableFloorStatus.occupied);
    });

    test('пауза держит стол так же, как игра', () {
      // Счётчик стоит, а кий лежит на сукне: вторую компанию туда не сажают.
      // Бокс перестаёт присылать таймер только на «Стоп».
      expect(with_(session: 'PAUSED').floorStatus, TableFloorStatus.occupied);
    });

    test('стол без игры остаётся свободным', () {
      expect(with_().floorStatus, TableFloorStatus.free);
    });

    test('a booking is believed only while nobody is sitting there', () {
      expect(with_(status: 'RESERVED').floorStatus, TableFloorStatus.reserved);
      expect(
        with_(status: 'RESERVED', openOrders: 1).floorStatus,
        TableFloorStatus.occupied,
      );
    });

    test('copyWith keeps the status', () {
      final renamed = with_(status: 'RESERVED').copyWith(name: 'Table 1A');

      expect(renamed.status, TableFloorStatus.reserved);
      expect(renamed.floorStatus, TableFloorStatus.reserved);
    });
  });

  group('a booking on the card', () {
    Map<String, dynamic> withBooking(Map<String, dynamic> booking) => {
      'id': 't9',
      'hallId': 'h1',
      'name': 'Table 9',
      'openOrdersCount': 0,
      'dueTotal': '0.00',
      'booking': booking,
    };

    final booking = {
      'id': 'b1',
      'reservedFor': '2026-10-14T06:00:00.000Z',
      'durationMinutes': 90,
      'guestName': 'Maral',
      'guestsCount': 4,
      'seated': false,
    };

    test('reads the booking the backend worked out', () {
      // The table row itself says nothing about bookings — it never has. The
      // floor plan answers the question per request instead.
      final table = RestaurantTable.fromJson(withBooking(booking));

      expect(table.booking!.id, 'b1');
      expect(table.booking!.guestName, 'Maral');
      expect(table.booking!.guestsCount, 4);
      expect(table.booking!.seated, isFalse);
      expect(table.booking!.reservedFor.toUtc(), DateTime.utc(2026, 10, 14, 6));
    });

    test('a booked table reads as reserved without any stored status', () {
      final table = RestaurantTable.fromJson(withBooking(booking));

      expect(table.status, TableFloorStatus.free);
      expect(table.floorStatus, TableFloorStatus.reserved);
    });

    test('a live bill still wins over a booking', () {
      // Whoever is about to add a round needs the money before the booking.
      final table = RestaurantTable.fromJson({
        ...withBooking(booking),
        'openOrdersCount': 1,
        'dueTotal': '12.00',
      });

      expect(table.floorStatus, TableFloorStatus.occupied);
    });

    test('a seated party makes the table taken, before any bill', () {
      // Sat down from a booking, the party is not being waited for any more:
      // the table is theirs, and the floor says so with no order on it yet.
      final table = RestaurantTable.fromJson(
        withBooking({...booking, 'seated': true}),
      );

      expect(table.isBusy, isFalse);
      expect(table.booking!.seated, isTrue);
      expect(table.floorStatus, TableFloorStatus.occupied);
    });

    test('a backend that does not send one leaves the card as it was', () {
      final table = RestaurantTable.fromJson(const {
        'id': 't9',
        'hallId': 'h1',
        'name': 'Table 9',
        'openOrdersCount': 0,
        'dueTotal': '0.00',
      });

      expect(table.booking, isNull);
      expect(table.floorStatus, TableFloorStatus.free);
    });

    test('the hand-set hold still shows, booking or no booking', () {
      final table = RestaurantTable.fromJson(const {
        'id': 't9',
        'hallId': 'h1',
        'name': 'Table 9',
        'openOrdersCount': 0,
        'dueTotal': '0.00',
        'status': 'RESERVED',
      });

      expect(table.booking, isNull);
      expect(table.floorStatus, TableFloorStatus.reserved);
    });

    test('a booking with no hour is not drawn at all', () {
      // Rather than an exception on a card, or a pill reading 00:00.
      final table = RestaurantTable.fromJson(
        withBooking({...booking, 'reservedFor': ''}),
      );

      expect(table.booking, isNull);
      expect(table.floorStatus, TableFloorStatus.free);
    });

    test('copyWith keeps it', () {
      final table = RestaurantTable.fromJson(withBooking(booking));

      expect(table.copyWith(name: 'Table 10').booking!.id, 'b1');
    });
  });
}

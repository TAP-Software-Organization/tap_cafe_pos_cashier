import 'package:tap_console/models/reservation.dart';
import 'package:flutter_test/flutter_test.dart';

/// The shape `GET /reservations` returns, and the two the card counts.
void main() {
  group('reading a booking', () {
    test('carries who is coming, when, and where they will sit', () {
      final booking = Reservation.fromJson({
        'id': 'r1',
        'customerNameSnapshot': 'Aman',
        'customerPhoneSnapshot': '+99365000000',
        'guestsCount': 4,
        'reservedFor': '2026-09-08T15:00:00.000Z',
        'durationMinutes': 120,
        'status': 'CONFIRMED',
        'tableId': 't1',
        'table': {'id': 't1', 'name': 'Table 1'},
        'notes': 'у окна',
      });

      expect(booking.customerName, 'Aman');
      expect(booking.customerPhone, '+99365000000');
      expect(booking.guestsCount, 4);
      expect(booking.tableName, 'Table 1');
      expect(booking.hasTable, isTrue);
      expect(booking.notes, 'у окна');
      expect(booking.reservedFor.isUtc, isFalse, reason: 'shown in local time');
    });

    test('a booking from outside arrives unanswered and without a table', () {
      final booking = Reservation.fromJson({
        'id': 'r2',
        'customerNameSnapshot': 'Maral',
        'customerPhoneSnapshot': '+99365111111',
        'guestsCount': 2,
        'reservedFor': '2026-09-08T18:00:00.000Z',
        'status': 'PENDING',
        'tableId': null,
        'table': null,
      });

      expect(booking.isUnanswered, isTrue);
      expect(booking.isOpen, isTrue);
      expect(booking.hasTable, isFalse);
    });

    test('a booking that is history is no longer worked on', () {
      Reservation of(String status) => Reservation.fromJson({
        'id': 'r3',
        'customerNameSnapshot': 'X',
        'customerPhoneSnapshot': '+993',
        'guestsCount': 2,
        'reservedFor': '2026-09-08T18:00:00.000Z',
        'status': status,
      });

      expect(of('SEATED').isOpen, isFalse);
      expect(of('CANCELLED').isOpen, isFalse);
      expect(of('NO_SHOW').isOpen, isFalse);
      expect(of('CONFIRMED').isOpen, isTrue);
    });
  });

  group('counts', () {
    test('reads what the card shows', () {
      final counts = ReservationCounts.fromJson(const {
        'today': 5,
        'pending': 2,
      });

      expect(counts.today, 5);
      expect(counts.pending, 2);
    });

    test('an answer with nothing in it counts nothing', () {
      final counts = ReservationCounts.fromJson(const {});

      expect(counts.today, 0);
      expect(counts.pending, 0);
    });
  });

  group('preorder', () {
    Map<String, dynamic> booking({Map<String, dynamic>? order}) => {
      'id': 'r1',
      'customerNameSnapshot': 'Maral',
      'customerPhoneSnapshot': '+99365111111',
      'guestsCount': 2,
      'reservedFor': '2026-09-10T19:00:00.000Z',
      'status': 'PENDING',
      if (order != null) 'order': order,
    };

    test('a booking taken over the phone carries no food', () {
      final b = Reservation.fromJson(booking());

      expect(b.preorder, isNull);
      expect(b.hasPreorder, isFalse);
    });

    test('reads the food a guest chose before the visit', () {
      final b = Reservation.fromJson(
        booking(
          order: {
            'id': 'o1',
            'orderNumber': 214,
            'orderStatus': 'OPEN',
            'total': '40.00',
            'sentAt': null,
            'items': [
              {
                'nameSnapshot': 'Latte',
                'nameRuSnapshot': 'Латте',
                'quantity': 2,
                'totalPrice': '40.00',
                'note': 'без сахара',
              },
            ],
          },
        ),
      );

      expect(b.hasPreorder, isTrue);
      expect(b.preorder!.orderNumber, 214);
      expect(b.preorder!.total, 40);
      expect(b.preorder!.items.single.nameForLang('ru'), 'Латте');
      expect(b.preorder!.items.single.nameForLang('en'), 'Latte');
      expect(b.preorder!.items.single.note, 'без сахара');
    });

    test('says whether the kitchen has it yet', () {
      final waiting = Reservation.fromJson(
        booking(order: {'id': 'o1', 'orderStatus': 'OPEN', 'sentAt': null}),
      );
      final cooking = Reservation.fromJson(
        booking(
          order: {
            'id': 'o1',
            'orderStatus': 'SENT_TO_KITCHEN',
            'sentAt': '2026-09-10T18:45:00.000Z',
          },
        ),
      );

      // Most of a preorder's life is spent waiting for its hour.
      expect(waiting.preorder!.isCooking, isFalse);
      expect(cooking.preorder!.isCooking, isTrue);
    });


    test('takes the kitchen hour from the server, not from arithmetic', () {
      final b = Reservation.fromJson({
        ...booking(order: {'id': 'o1', 'orderStatus': 'OPEN', 'sentAt': null}),
        'preorderDueAt': '2026-09-10T18:45:00.000Z',
      });

      // The delay is a server setting; a card working it out itself would keep
      // promising the old hour after someone changed it.
      expect(b.preorderDueAt, isNotNull);
      expect(b.preorderDueAt!.toUtc().hour, 18);
      expect(b.preorderDueAt!.toUtc().minute, 45);
    });

    test('names no hour when the server names none', () {
      final b = Reservation.fromJson(
        booking(order: {'id': 'o1', 'orderStatus': 'OPEN', 'sentAt': null}),
      );

      expect(b.preorderDueAt, isNull);
    });

    test('a preorder with no lines is not something to show', () {
      final b = Reservation.fromJson(
        booking(order: {'id': 'o1', 'orderStatus': 'CANCELLED', 'items': []}),
      );

      expect(b.preorder, isNotNull);
      expect(b.hasPreorder, isFalse);
      expect(b.preorder!.isCancelled, isTrue);
    });
  });
}

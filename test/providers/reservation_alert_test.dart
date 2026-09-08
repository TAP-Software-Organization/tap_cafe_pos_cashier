import 'package:baytown_admin/models/reservation.dart';
import 'package:baytown_admin/providers/reservation_provider.dart';
import 'package:baytown_admin/services/reservations_api_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// A server that answers without a network.
class _FakeApi implements ReservationsApiService {
  List<Reservation> book = const [];
  ReservationCounts counts = const ReservationCounts();

  @override
  Future<List<Reservation>> fetch({DateTime? from, DateTime? to}) async => book;

  @override
  Future<ReservationCounts> fetchCounts() async => counts;

  @override
  noSuchMethod(Invocation invocation) => Future<void>.value();
}

ReservationProvider providerWith(_FakeApi api) => ReservationProvider(api: api);

/// The counts ride along with the event, so the card moves before the book has
/// been re-read — the same bargain the delivery card struck.
void main() {
  test('a booking arriving moves the card and raises it once', () async {
    final api = _FakeApi();
    final provider = providerWith(api);

    await provider.handleEventForTest({
      'type': 'RESERVATION_CREATED',
      'reservation': {'customerNameSnapshot': 'Maral'},
      'reservationCounts': {'today': 3, 'pending': 1},
    });

    expect(provider.counts.today, 3);
    expect(provider.counts.pending, 1);
    expect(provider.arrivalName, 'Maral');
    expect(provider.arrivalSeq, 1);
  });

  test('a booking merely changing does not raise anything', () async {
    final api = _FakeApi();
    final provider = providerWith(api);

    await provider.handleEventForTest({
      'type': 'RESERVATION_UPDATED',
      'reservationCounts': {'today': 2, 'pending': 0},
    });

    expect(provider.counts.today, 2);
    expect(provider.arrivalSeq, 0);
  });

  test('an order event is none of its business', () async {
    final api = _FakeApi();
    final provider = providerWith(api);

    await provider.handleEventForTest({
      'type': 'NEW_ORDER_PENDING',
      'counts': {
        'DELIVERY': {'active': 4, 'pending': 1},
      },
    });

    expect(provider.counts.today, 0);
    expect(provider.arrivalSeq, 0);
  });

  test('the open book leaves out what is already history', () async {
    Map<String, dynamic> row(String id, String status) => {
      'id': id,
      'customerNameSnapshot': 'X',
      'customerPhoneSnapshot': '+993',
      'guestsCount': 2,
      'reservedFor': '2026-09-08T18:00:00.000Z',
      'status': status,
    };
    final api = _FakeApi()
      ..book = [
        Reservation.fromJson(row('r1', 'PENDING')),
        Reservation.fromJson(row('r2', 'CANCELLED')),
        Reservation.fromJson(row('r3', 'CONFIRMED')),
      ];
    final provider = providerWith(api);

    await provider.load();

    expect(provider.reservations, hasLength(3));
    expect(provider.open.map((r) => r.id), ['r1', 'r3']);
  });
}

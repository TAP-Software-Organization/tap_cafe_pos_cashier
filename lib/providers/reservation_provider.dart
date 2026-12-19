import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/reservation.dart';
import '../services/auth_service.dart';
import '../services/reservations_api_service.dart';
import '../services/socket_service.dart';

/// The booking book, and the two numbers the card on the orders screen shows.
///
/// Bookings arrive without anyone here doing anything — a guest books from
/// home, the remote server takes it, and it is replicated in — so the counts
/// come down the same socket the orders do rather than being polled.
class ReservationProvider extends ChangeNotifier {
  ReservationProvider({
    ReservationsApiService? api,
    SocketService? socketService,
    AuthService? authService,
  }) : _api = api ?? ReservationsApiService(),
       _socket = socketService ?? SocketService.instance,
       _auth = authService ?? AuthService.instance;

  final ReservationsApiService _api;
  final SocketService _socket;
  final AuthService _auth;

  StreamSubscription<Map<String, dynamic>>? _eventSub;

  List<Reservation> _reservations = const [];
  ReservationCounts _counts = const ReservationCounts();
  bool _isLoading = false;
  String? _error;

  /// Raised when a booking turns up that nobody here took, so the screen can
  /// say so once and then stop.
  int _arrivalSeq = 0;
  String? _arrivalName;

  List<Reservation> get reservations => _reservations;
  ReservationCounts get counts => _counts;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get arrivalSeq => _arrivalSeq;
  String? get arrivalName => _arrivalName;

  /// Bookings still being worked on, soonest first.
  List<Reservation> get open => _reservations.where((r) => r.isOpen).toList();

  void connectRealtime() {
    final token = _auth.accessToken;
    if (token == null || token.isEmpty) return;
    _eventSub ??= _socket.eventStream.listen(_onEvent);
    _socket.connect(accessToken: token);
  }

  void disconnectRealtime() {
    _eventSub?.cancel();
    _eventSub = null;
  }

  /// The socket handler, reachable from a test without a socket.
  @visibleForTesting
  Future<void> handleEventForTest(Map<String, dynamic> payload) =>
      _onEvent(payload);

  Future<void> _onEvent(Map<String, dynamic> payload) async {
    final type = payload['type']?.toString() ?? '';
    if (!type.startsWith('RESERVATION_')) return;

    // The counts ride along with the event, so the card moves before the list
    // has been re-read.
    final raw = payload['reservationCounts'];
    if (raw is Map) {
      _counts = ReservationCounts.fromJson(Map<String, dynamic>.from(raw));
      notifyListeners();
    }

    if (type == 'RESERVATION_CREATED') {
      final booking = payload['reservation'];
      _arrivalName = booking is Map
          ? booking['customerNameSnapshot'] as String?
          : null;
      _arrivalSeq++;
      notifyListeners();
    }

    await load();
  }

  Future<void> loadCounts() async {
    try {
      _counts = await _api.fetchCounts();
      notifyListeners();
    } catch (e) {
      debugPrint('[Reservations] counts failed: $e');
    }
  }

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _reservations = await _api.fetch();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> take({
    required String customerName,
    required String customerPhone,
    required DateTime reservedFor,
    required int guestsCount,
    int? durationMinutes,
    String? tableId,
    String? notes,
  }) async {
    await _api.create(
      customerName: customerName,
      customerPhone: customerPhone,
      reservedFor: reservedFor,
      guestsCount: guestsCount,
      durationMinutes: durationMinutes,
      tableId: tableId,
      notes: notes,
    );
    await _refresh();
  }

  Future<void> setTable(String id, String tableId) async {
    await _api.setTable(id, tableId);
    await _refresh();
  }

  Future<void> changePreorder(
    String id, {
    List<Map<String, dynamic>> add = const [],
    List<String> remove = const [],
  }) async {
    await _api.changePreorder(id, add: add, remove: remove);
    await _refresh();
  }

  Future<void> confirm(String id) async {
    await _api.confirm(id);
    await _refresh();
  }

  Future<void> seat(String id) async {
    await _api.seat(id);
    await _refresh();
  }

  Future<void> noShow(String id) async {
    await _api.noShow(id);
    await _refresh();
  }

  Future<void> cancel(String id, {String? reason}) async {
    await _api.cancel(id, reason: reason);
    await _refresh();
  }

  Future<void> _refresh() async {
    await Future.wait([load(), loadCounts()]);
  }

  @override
  void dispose() {
    disconnectRealtime();
    super.dispose();
  }
}

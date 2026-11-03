import '../models/models.dart';
import './demo_database.dart';
import './event_service.dart';

/// Seat reservations: who holds how many places, and what happens on cancel.
class BookingService {
  BookingService(this._db, this._events);

  final DemoDatabase _db;
  final EventService _events;

  List<Booking> get all => List.unmodifiable(_db.bookings);

  Booking? byId(String id) {
    for (final booking in _db.bookings) {
      if (booking.id == id) return booking;
    }
    return null;
  }

  List<Booking> forEvent(String eventId) =>
      _db.bookings.where((b) => b.eventId == eventId).toList();

  List<Booking> _byTiming({required bool upcoming}) {
    final now = DateTime.now();
    final list =
        _db.bookings.where((b) {
          if (b.status == BookingStatus.cancelled) return false;
          final event = _db.eventById(b.eventId);
          if (event == null) return false;
          return upcoming
              ? !event.startsAt.isBefore(now)
              : event.startsAt.isBefore(now);
        }).toList()..sort((a, b) {
          final da = _db.eventById(a.eventId)!.startsAt;
          final db = _db.eventById(b.eventId)!.startsAt;
          return upcoming ? da.compareTo(db) : db.compareTo(da);
        });
    return list;
  }

  List<Booking> get upcoming => _byTiming(upcoming: true);

  List<Booking> get past => _byTiming(upcoming: false);

  int get activeCount => upcoming.length + past.length;

  List<Booking> get cancellable =>
      _db.bookings.where((b) => b.isCancellable).toList();

  int get ticketsAttended =>
      _db.bookings.where((b) => b.status == BookingStatus.validated).length;

  Booking book({
    required AppEvent event,
    required SeatTier tier,
    required int seats,
    required String attendeeName,
    BookingStatus status = BookingStatus.confirmed,
    String orderId = '',
  }) {
    _db.bookingCounter += 1;
    final code = event.title.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    final prefix = code.substring(0, code.length < 4 ? code.length : 4);
    final booking = Booking(
      id: 'bk-${_db.bookingCounter}',
      ref: 'EVN-${DateTime.now().year}-$prefix${_db.bookingCounter}',
      eventId: event.id,
      tierLabel: '$seats place${seats > 1 ? 's' : ''} (${tier.label})',
      seats: seats,
      total: tier.price * seats,
      status: status,
      purchasedAt: DateTime.now(),
      seatLabel: event.gateLabel,
      attendeeName: attendeeName,
      orderId: orderId,
    );
    _db.bookings.add(booking);
    if (status != BookingStatus.pending) _events.takeSeats(event.id, seats);
    return booking;
  }

  bool cancel(String bookingId) {
    final index = _db.bookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) return false;
    final booking = _db.bookings[index];
    _db.bookings[index] = booking.copyWith(status: BookingStatus.cancelled);
    if (booking.status != BookingStatus.pending) {
      _events.releaseSeats(booking.eventId, booking.seats);
    }
    return true;
  }

  bool confirm(String bookingId) {
    final index = _db.bookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) return false;
    final booking = _db.bookings[index];
    if (booking.status != BookingStatus.pending) return false;
    _db.bookings[index] = booking.copyWith(status: BookingStatus.confirmed);
    _events.takeSeats(booking.eventId, booking.seats);
    return true;
  }
}

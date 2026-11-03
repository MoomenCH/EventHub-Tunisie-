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

  // ---------------------------------------------------------------- panier

  List<CartLine> get cart => List.unmodifiable(_db.cart);

  List<Order> get orders => List.unmodifiable(_db.orders);

  int get cartSeats => _db.cart.fold(0, (sum, line) => sum + line.seats);

  double get cartTotal => _db.cart.fold(0, (sum, line) => sum + line.total);

  int seatsInCart(String eventId) => _db.cart
      .where((line) => line.eventId == eventId)
      .fold(0, (sum, line) => sum + line.seats);

  /// Adding the same tier twice merges into one line instead of duplicating
  /// it, so the cart stays readable during the demo.
  void addToCart(AppEvent event, SeatTier tier, {int seats = 1}) {
    final index = _db.cart.indexWhere(
      (line) => line.eventId == event.id && line.tierLabel == tier.label,
    );
    if (index == -1) {
      _db.cart.add(
        CartLine(
          eventId: event.id,
          tierLabel: tier.label,
          unitPrice: tier.price,
          seats: seats,
        ),
      );
      return;
    }
    _db.cart[index] = _db.cart[index].copyWith(
      seats: _db.cart[index].seats + seats,
    );
  }

  /// Changing seats to zero drops the line, the way a stepper is expected to
  /// behave on a touch screen.
  void setCartSeats(String eventId, String tierLabel, int seats) {
    final index = _db.cart.indexWhere(
      (line) => line.eventId == eventId && line.tierLabel == tierLabel,
    );
    if (index == -1) return;
    if (seats <= 0) {
      _db.cart.removeAt(index);
      return;
    }
    _db.cart[index] = _db.cart[index].copyWith(seats: seats);
  }

  void removeFromCart(String eventId, String tierLabel) => _db.cart.removeWhere(
    (line) => line.eventId == eventId && line.tierLabel == tierLabel,
  );

  void clearCart() => _db.cart.clear();

  /// One payment for the whole basket: every line becomes a booking that
  /// shares the same order reference.
  Order? checkout({
    required String attendeeName,
    required String paymentMethod,
    BookingStatus status = BookingStatus.confirmed,
  }) {
    if (_db.cart.isEmpty) return null;
    _db.orderCounter += 1;
    final id = 'ord-${_db.orderCounter}';
    final bookingIds = <String>[];

    for (final line in List<CartLine>.from(_db.cart)) {
      final event = _db.eventById(line.eventId);
      if (event == null) continue;
      final tier = event.seatTiers.firstWhere(
        (t) => t.label == line.tierLabel,
        orElse: () => SeatTier(
          label: line.tierLabel,
          price: line.unitPrice,
          remaining: event.remaining,
        ),
      );
      bookingIds.add(
        book(
          event: event,
          tier: tier,
          seats: line.seats,
          attendeeName: attendeeName,
          status: status,
          orderId: id,
        ).id,
      );
    }

    if (bookingIds.isEmpty) return null;
    final total = bookingIds
        .map((bookedId) => byId(bookedId)!.total)
        .fold(0.0, (sum, value) => sum + value);
    final order = Order(
      id: id,
      ref: 'CMD-${DateTime.now().year}-${_db.orderCounter}',
      bookingIds: bookingIds,
      total: total,
      placedAt: DateTime.now(),
      paymentMethod: paymentMethod,
    );
    _db.orders.add(order);
    clearCart();
    return order;
  }
}

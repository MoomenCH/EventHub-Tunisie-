import '../models/models.dart';
import './demo_database.dart';
import './event_service.dart';

/// Seat reservations: who holds how many places, and what happens on cancel.
///
/// Every ticket belongs to an account, identified by its email. A guest has an
/// empty email, so they own nothing and cannot book.
class BookingService {
  BookingService(this._db, this._events);

  final DemoDatabase _db;
  final EventService _events;

  List<Booking> get all {
    releaseExpiredHolds();
    return List.unmodifiable(_db.bookings);
  }

  /// Cancels the unpaid gate bookings whose deadline has passed, which puts
  /// their seats back on sale.
  void releaseExpiredHolds({DateTime? now}) {
    final reference = now ?? DateTime.now();
    for (var i = 0; i < _db.bookings.length; i++) {
      final booking = _db.bookings[i];
      if (booking.status != BookingStatus.pending) continue;
      final event = _db.eventById(booking.eventId);
      if (event == null || reference.isBefore(event.gateDeadline)) continue;
      _db.bookings[i] = booking.copyWith(status: BookingStatus.cancelled);
      _events.moveSeats(event.id, tier: booking.tier, held: -booking.seats);
    }
  }

  Booking? byId(String id) {
    for (final booking in _db.bookings) {
      if (booking.id == id) return booking;
    }
    return null;
  }

  List<Booking> forEvent(String eventId) =>
      _db.bookings.where((b) => b.eventId == eventId).toList();

  Iterable<Booking> _ownedBy(String owner) {
    releaseExpiredHolds();
    return owner.isEmpty
        ? const <Booking>[]
        : _db.bookings.where((b) => b.ownerEmail == owner);
  }

  List<Booking> _byTiming(String owner, {required bool upcoming}) {
    final now = DateTime.now();
    final list =
        _ownedBy(owner).where((b) {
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

  List<Booking> upcomingFor(String owner) => _byTiming(owner, upcoming: true);

  List<Booking> pastFor(String owner) => _byTiming(owner, upcoming: false);

  int activeCountFor(String owner) =>
      upcomingFor(owner).length + pastFor(owner).length;

  List<Booking> cancellableFor(String owner) =>
      _ownedBy(owner).where((b) => b.isCancellable).toList();

  int ticketsAttendedFor(String owner) =>
      _ownedBy(owner).where((b) => b.status == BookingStatus.validated).length;

  /// Why these seats cannot be booked, or null when they can.
  String? seatProblem(
    String eventId,
    String tierLabel,
    int seats, {
    bool atGate = false,
  }) {
    releaseExpiredHolds();
    final event = _db.eventById(eventId);
    if (event == null) return 'Cet événement n\'existe plus.';
    if (seats < 1) return 'Choisissez au moins une place.';
    if (event.effectiveStatus == EventStatus.soldOut) {
      return '« ${event.title} » est complet.';
    }
    if (!event.isBookable) return '« ${event.title} » n\'est pas en vente.';
    if (atGate && !DateTime.now().isBefore(event.gateDeadline)) {
      return '« ${event.title} » : trop tard pour payer à l\'entrée.';
    }
    final left = event.availableIn(tierLabel);
    if (left == 0) return '« ${event.title} » : $tierLabel est complet.';
    if (seats > left) {
      return '« ${event.title} » : plus que $left place${left > 1 ? 's' : ''} '
          'en $tierLabel.';
    }
    return null;
  }

  /// Returns null when there is no account to attach the ticket to, or when
  /// the seats are no longer available.
  Booking? book({
    required String owner,
    required AppEvent event,
    required SeatTier tier,
    required int seats,
    required String attendeeName,
    BookingStatus status = BookingStatus.confirmed,
    String orderId = '',
  }) {
    if (owner.isEmpty) return null;
    final atGate = status == BookingStatus.pending;
    if (seatProblem(event.id, tier.label, seats, atGate: atGate) != null) {
      return null;
    }
    _db.bookingCounter += 1;
    final code = event.title.replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    final prefix = code.substring(0, code.length < 4 ? code.length : 4);
    final booking = Booking(
      id: 'bk-${_db.bookingCounter}',
      ref: 'EVN-${DateTime.now().year}-$prefix${_db.bookingCounter}',
      ownerEmail: owner,
      eventId: event.id,
      tierLabel: '$seats place${seats > 1 ? 's' : ''} (${tier.label})',
      tier: tier.label,
      seats: seats,
      total: tier.price * seats,
      status: status,
      purchasedAt: DateTime.now(),
      seatLabel: event.gateLabel,
      attendeeName: attendeeName,
      orderId: orderId,
    );
    _db.bookings.add(booking);
    _events.moveSeats(
      event.id,
      tier: tier.label,
      sold: atGate ? 0 : seats,
      held: atGate ? seats : 0,
    );
    return booking;
  }

  /// Only the holder of a ticket may cancel it.
  bool cancel(String bookingId, {required String owner}) {
    final index = _db.bookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) return false;
    final booking = _db.bookings[index];
    if (owner.isEmpty || booking.ownerEmail != owner) return false;
    if (booking.status == BookingStatus.cancelled) return false;
    _db.bookings[index] = booking.copyWith(status: BookingStatus.cancelled);
    final pending = booking.status == BookingStatus.pending;
    _events.moveSeats(
      booking.eventId,
      tier: booking.tier,
      sold: pending ? 0 : -booking.seats,
      held: pending ? -booking.seats : 0,
    );
    return true;
  }

  /// Records a payment made at the gate. Reserved to the organiser of the
  /// event.
  bool confirm(String bookingId, UserAccount? user) {
    releaseExpiredHolds();
    final index = _db.bookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) return false;
    final booking = _db.bookings[index];
    if (booking.status != BookingStatus.pending) return false;
    if (!_events.canModify(booking.eventId, user)) return false;
    _db.bookings[index] = booking.copyWith(status: BookingStatus.confirmed);
    _events.moveSeats(
      booking.eventId,
      tier: booking.tier,
      sold: booking.seats,
      held: -booking.seats,
    );
    return true;
  }

  // ---------------------------------------------------------------- panier

  List<CartLine> get cart => List.unmodifiable(_db.cart);

  List<Order> ordersFor(String owner) => owner.isEmpty
      ? const <Order>[]
      : _db.orders.where((o) => o.ownerEmail == owner).toList();

  int get cartSeats => _db.cart.fold(0, (sum, line) => sum + line.seats);

  double get cartTotal => _db.cart.fold(0, (sum, line) => sum + line.total);

  int seatsInCart(String eventId) => _db.cart
      .where((line) => line.eventId == eventId)
      .fold(0, (sum, line) => sum + line.seats);

  /// Adding the same tier twice merges into one line instead of duplicating
  /// it, so the cart stays readable during the demo. Returns the reason when
  /// the seats cannot be added.
  String? addToCart(AppEvent event, SeatTier tier, {int seats = 1}) {
    final wanted = seats + _seatsInLine(event.id, tier.label);
    if (wanted > kMaxSeatsPerLine) {
      return 'Maximum $kMaxSeatsPerLine places par catégorie.';
    }
    final problem = seatProblem(event.id, tier.label, wanted);
    if (problem != null) return problem;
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
      return null;
    }
    _db.cart[index] = _db.cart[index].copyWith(seats: wanted);
    return null;
  }

  int _seatsInLine(String eventId, String tierLabel) => _db.cart
      .where((line) => line.eventId == eventId && line.tierLabel == tierLabel)
      .fold(0, (sum, line) => sum + line.seats);

  /// Why the basket cannot be paid as it stands, or null when it can.
  String? cartProblem({bool atGate = false}) {
    for (final line in _db.cart) {
      final problem = seatProblem(
        line.eventId,
        line.tierLabel,
        line.seats,
        atGate: atGate,
      );
      if (problem != null) return problem;
      // Several categories of one event share the seats of the venue.
      final event = _db.eventById(line.eventId)!;
      if (seatsInCart(line.eventId) > event.remaining) {
        return '« ${event.title} » : plus que ${event.remaining} places.';
      }
    }
    return null;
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
  /// shares the same order reference. Nothing is booked when a line cannot be.
  Order? checkout({
    required String owner,
    required String attendeeName,
    required String paymentMethod,
    BookingStatus status = BookingStatus.confirmed,
  }) {
    if (owner.isEmpty || _db.cart.isEmpty) return null;
    final atGate = status == BookingStatus.pending;
    if (cartProblem(atGate: atGate) != null) return null;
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
          owner: owner,
          event: event,
          tier: tier,
          seats: line.seats,
          attendeeName: attendeeName,
          status: status,
          orderId: id,
        )!.id,
      );
    }

    if (bookingIds.isEmpty) return null;
    final total = bookingIds
        .map((bookedId) => byId(bookedId)!.total)
        .fold(0.0, (sum, value) => sum + value);
    final order = Order(
      id: id,
      ref: 'CMD-${DateTime.now().year}-${_db.orderCounter}',
      ownerEmail: owner,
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

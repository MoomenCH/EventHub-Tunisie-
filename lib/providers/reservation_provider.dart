import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/booking_service.dart';
import './auth_provider.dart';

/// The signed-in member's tickets: upcoming, past, cancellation.
class ReservationProvider extends ChangeNotifier {
  ReservationProvider(this._service, {required this.auth})
    : _cartOwner = auth.accountEmail {
    auth.addListener(_onSessionChanged);
  }

  final BookingService _service;
  final AuthProvider auth;

  String _cartOwner;

  String get _owner => auth.accountEmail;

  /// A guest keeps their basket when they sign in to pay, but no basket
  /// survives a sign-out or leaks from a member into the next session.
  void _onSessionChanged() {
    if (!auth.isSignedIn) clearCart();
    if (_cartOwner == _owner) return;
    if (_cartOwner.isNotEmpty) clearCart();
    _cartOwner = _owner;
  }

  @override
  void dispose() {
    auth.removeListener(_onSessionChanged);
    super.dispose();
  }

  BookingService get service => _service;

  /// Every ticket of the platform, for the organiser and admin figures.
  List<Booking> get allBookings => _service.all;
  List<Booking> get upcomingBookings => _service.upcomingFor(_owner);
  List<Booking> get pastBookings => _service.pastFor(_owner);
  int get activeBookingCount => _service.activeCountFor(_owner);
  List<Booking> get cancellableBookings => _service.cancellableFor(_owner);
  int get ticketsAttended => _service.ticketsAttendedFor(_owner);

  Booking? bookingById(String id) => _service.byId(id);

  String? seatProblem(
    String eventId,
    String tierLabel,
    int seats, {
    bool atGate = false,
  }) => _service.seatProblem(eventId, tierLabel, seats, atGate: atGate);

  String? cartProblem({bool atGate = false}) =>
      _service.cartProblem(atGate: atGate);

  /// Returns null for a guest, or when the seats are no longer available.
  Booking? book({
    required AppEvent event,
    required SeatTier tier,
    required int seats,
    required String attendeeName,
    BookingStatus status = BookingStatus.confirmed,
    String orderId = '',
  }) {
    final booking = _service.book(
      owner: _owner,
      event: event,
      tier: tier,
      seats: seats,
      attendeeName: attendeeName,
      status: status,
      orderId: orderId,
    );
    if (booking != null) notifyListeners();
    return booking;
  }

  bool cancelBooking(String bookingId) {
    final changed = _service.cancel(bookingId, owner: _owner);
    if (changed) notifyListeners();
    return changed;
  }

  /// Payment received at the gate by the organiser of the event.
  bool confirmBooking(String bookingId) {
    final changed = _service.confirm(bookingId, auth.user);
    if (changed) notifyListeners();
    return changed;
  }

  // ---------------------------------------------------------------- panier

  List<CartLine> get cart => _service.cart;
  List<Order> get orders => _service.ordersFor(_owner);
  int get cartSeats => _service.cartSeats;
  double get cartTotal => _service.cartTotal;
  bool get hasCart => cart.isNotEmpty;

  int seatsInCart(String eventId) => _service.seatsInCart(eventId);

  /// Returns the reason when the seats cannot be added.
  String? addToCart(AppEvent event, SeatTier tier, {int seats = 1}) {
    final problem = _service.addToCart(event, tier, seats: seats);
    if (problem == null) notifyListeners();
    return problem;
  }

  void setCartSeats(String eventId, String tierLabel, int seats) {
    _service.setCartSeats(eventId, tierLabel, seats);
    notifyListeners();
  }

  void removeFromCart(String eventId, String tierLabel) {
    _service.removeFromCart(eventId, tierLabel);
    notifyListeners();
  }

  void clearCart() {
    if (cart.isEmpty) return;
    _service.clearCart();
    notifyListeners();
  }

  /// Pays every cart line at once and returns the group order, or null when
  /// the basket is empty or unavailable, or the visitor is a guest.
  Order? checkoutCart({
    required String attendeeName,
    required String paymentMethod,
    BookingStatus status = BookingStatus.confirmed,
  }) {
    final order = _service.checkout(
      owner: _owner,
      attendeeName: attendeeName,
      paymentMethod: paymentMethod,
      status: status,
    );
    if (order != null) notifyListeners();
    return order;
  }
}

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/booking_service.dart';

/// The member's tickets: upcoming, past, cancellation.
class ReservationProvider extends ChangeNotifier {
  ReservationProvider(this._service);

  final BookingService _service;

  BookingService get service => _service;

  List<Booking> get allBookings => _service.all;
  List<Booking> get upcomingBookings => _service.upcoming;
  List<Booking> get pastBookings => _service.past;
  int get activeBookingCount => _service.activeCount;
  List<Booking> get cancellableBookings => _service.cancellable;
  int get ticketsAttended => _service.ticketsAttended;

  Booking? bookingById(String id) => _service.byId(id);

  Booking book({
    required AppEvent event,
    required SeatTier tier,
    required int seats,
    required String attendeeName,
    BookingStatus status = BookingStatus.confirmed,
    String orderId = '',
  }) {
    final booking = _service.book(
      event: event,
      tier: tier,
      seats: seats,
      attendeeName: attendeeName,
      status: status,
      orderId: orderId,
    );
    notifyListeners();
    return booking;
  }

  bool cancelBooking(String bookingId) {
    final changed = _service.cancel(bookingId);
    if (changed) notifyListeners();
    return changed;
  }

  bool confirmBooking(String bookingId) {
    final changed = _service.confirm(bookingId);
    if (changed) notifyListeners();
    return changed;
  }
}

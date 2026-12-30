import '../models/models.dart';
import './seed_data.dart';

/// Mutable in-memory tables backing the demo. Everything the services read
/// and write lives here, so the whole app state can be rebuilt from scratch
/// in a test with `DemoDatabase()`.
class DemoDatabase {
  DemoDatabase()
    : events = List<AppEvent>.from(kSeedEvents),
      bookings = List<Booking>.from(kSeedBookings),
      reviews = List<Review>.from(kSeedReviews),
      reports = List<EventReport>.from(kSeedReports),
      managedEventIds = kOrganizerEventIds.toSet(),
      favourites = {
        for (final entry in kSeedFavourites.entries)
          entry.key: {...entry.value},
      };

  final List<AppEvent> events;
  final List<Booking> bookings;
  final List<Review> reviews;
  final List<EventReport> reports;
  final List<CartLine> cart = <CartLine>[];
  final List<Order> orders = <Order>[];
  final Set<String> managedEventIds;

  /// Favourite event ids by account email; the empty key is the guest.
  final Map<String, Set<String>> favourites;

  int bookingCounter = 1000;
  int orderCounter = 500;
  int reportCounter = 100;
  int reviewCounter = 0;

  final Map<String, double> ratingOverrides = <String, double>{};
  final Map<String, int> reviewCountOverrides = <String, int>{};

  AppEvent? eventById(String id) {
    for (final event in events) {
      if (event.id == id) return event;
    }
    return null;
  }

  void replaceEvent(AppEvent event) {
    final index = events.indexWhere((e) => e.id == event.id);
    if (index == -1) return;
    events[index] = event;
  }

  int reservedSeats(String eventId, {required bool held}) => bookings
      .where(
        (b) =>
            b.eventId == eventId &&
            (held
                ? b.status == BookingStatus.confirmed ||
                      b.status == BookingStatus.validated
                : b.status == BookingStatus.pending),
      )
      .fold(0, (sum, b) => sum + b.seats);
}

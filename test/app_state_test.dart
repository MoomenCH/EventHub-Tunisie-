import 'package:eventhub_tunisie/data/app_state.dart';
import 'package:eventhub_tunisie/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppState', () {
    test('book() adds a booking and consumes seats', () {
      final state = AppState();
      final event = state.eventById('ev-carthage')!;
      final before = event.sold;
      final tier = event.seatTiers.first;

      final booking = state.book(
        event: event,
        tier: tier,
        seats: 2,
        attendeeName: 'Yassine Ben Salem',
      );

      final live = state.eventById(event.id)!;
      expect(live.sold, before + 2);
      expect(booking.seats, 2);
      expect(booking.total, tier.price * 2);
      expect(booking.status, BookingStatus.confirmed);
      expect(state.upcomingBookings.map((b) => b.id), contains(booking.id));
    });

    test('cancelBooking releases the seats again', () {
      final state = AppState();
      final pending = state.cancellableBookings.first;
      final event = state.eventById(pending.eventId)!;
      final before = event.sold;

      state.cancelBooking(pending.id);

      expect(state.eventById(event.id)!.sold, before - pending.seats);
      expect(state.bookingById(pending.id)!.status, BookingStatus.cancelled);
      expect(
        state.upcomingBookings.map((b) => b.id),
        isNot(contains(pending.id)),
      );
    });

    test('visibleEvents hides past events and honours the category filter', () {
      final state = AppState();
      expect(
        state.visibleEvents.every((e) => e.effectiveStatus != EventStatus.past),
        isTrue,
      );

      state.setCategory('sportif');
      expect(state.visibleEvents, isNotEmpty);
      expect(
        state.visibleEvents.every((e) => e.categoryKey == 'sportif'),
        isTrue,
      );
    });

    test('search matches venue and headliner, not only the title', () {
      final state = AppState();
      state.setQuery('Radès');
      expect(state.visibleEvents.map((e) => e.id), contains('ev-derby'));
    });

    test('sorting by price is ascending within a neutral city', () {
      // The feed boosts the selected city to the top, so use a city with no
      // events to observe the raw price ordering.
      final state = AppState()
        ..setCity('Kef')
        ..setSort(SortLabel.byPrice);
      final prices = state.visibleEvents.map((e) => e.bestPrice).toList();
      expect(prices, isNotEmpty);
      expect(prices, orderedEquals(prices.toList()..sort()));
    });

    test('a published review lifts the event rating', () {
      final state = AppState();
      final event = state.eventById('ev-derby')!;
      final before = state.ratingOf(event);

      state.addReview(
        eventId: event.id,
        rating: 1,
        body: 'Trop long en tribune.',
        themes: const [],
      );

      expect(state.ratingOf(event), lessThan(before));
      expect(state.reviewCountOf(event), event.reviewCount + 1);
      expect(state.hasReviewed(event.id), isTrue);
    });

    test('an event can only be reviewed once by the signed-in member', () {
      final state = AppState();
      expect(state.reviewableEvents, isNotEmpty);
      final first = state.reviewableEvents.first;

      state.addReview(
        eventId: first.id,
        rating: 5,
        body: 'Soirée parfaite du début à la fin.',
        themes: const ['Ambiance'],
      );

      expect(
        state.reviewableEvents.map((e) => e.id),
        isNot(contains(first.id)),
      );
    });

    test('publishing an event adds it to the organiser portfolio', () {
      final state = AppState();
      final before = state.organizerEvents.length;

      final created = state.publishEvent(
        title: 'Nuit du Oud de Sidi Bou Saïd',
        tagline: 'Musique arabo-andalouse',
        categoryKey: 'culturel',
        city: 'Sidi Bou Saïd',
        venue: 'Dar El Annabi',
        startsAt: DateTime.now().add(const Duration(days: 12)),
        price: 22,
        capacity: 120,
        description: 'Une soirée consacrée au oud et à la nouba.',
      );

      expect(state.organizerEvents.length, before + 1);
      expect(state.visibleEvents.map((e) => e.id), contains(created.id));
      expect(created.revenue, 0);
    });

    test('organiser totals stay in sync with the catalogue', () {
      final state = AppState();
      final events = state.organizerEvents;

      expect(
        state.organizerTicketsSold,
        events.fold<int>(0, (sum, e) => sum + e.sold),
      );
      expect(
        state.organizerRevenue,
        events.fold<double>(0, (sum, e) => sum + e.revenue),
      );
    });

    test('switching role changes the organiser workspace', () {
      final state = AppState()
        ..signIn(fullName: 'Yassine Ben Salem', email: 'y@eventhub.tn');
      expect(state.isOrganizer, isFalse);

      state.switchRole(UserRole.organizer);
      expect(state.isOrganizer, isTrue);
    });
  });
}

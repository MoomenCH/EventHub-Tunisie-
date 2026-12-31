import 'package:eventhub_tunisie/models/models.dart';
import 'package:eventhub_tunisie/providers/app_providers.dart';
import 'package:eventhub_tunisie/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Providers with the demo member signed in, as booking needs an account.
AppProviders memberState() {
  final state = AppProviders();
  state.auth.signIn(
    email: AuthService.demoEmail,
    password: AuthService.demoPassword,
  );
  return state;
}

AppProviders organizerState() {
  final state = AppProviders();
  state.auth.signIn(
    email: 'organisateur@eventhub.tn',
    password: AuthService.demoPassword,
  );
  return state;
}

/// Creates a second member and opens their session.
void registerAmel(AppProviders state) => state.auth.register(
  fullName: 'Amel Trabelsi',
  email: 'amel@eventhub.tn',
  password: AuthService.demoPassword,
  role: UserRole.attendee,
);

void signInAsAdmin(AppProviders state) => state.auth.signIn(
  email: 'admin@eventhub.tn',
  password: AuthService.demoPassword,
);

void main() {
  group('BookingService', () {
    test('book() adds a booking and consumes seats', () {
      final state = memberState();
      final event = state.events.eventById('ev-carthage')!;
      final before = event.sold;
      final tier = event.seatTiers.first;

      final booking = state.reservations.book(
        event: event,
        tier: tier,
        seats: 2,
        attendeeName: 'Yassine Ben Salem',
      )!;

      final live = state.events.eventById(event.id)!;
      expect(live.sold, before + 2);
      expect(booking.seats, 2);
      expect(booking.total, tier.price * 2);
      expect(booking.status, BookingStatus.confirmed);
      expect(
        state.reservations.upcomingBookings.map((b) => b.id),
        contains(booking.id),
      );
    });

    test('cancelling a confirmed booking releases its seats', () {
      final state = memberState();
      final confirmed = state.reservations.allBookings.firstWhere(
        (b) => b.status == BookingStatus.confirmed,
      );
      final event = state.events.eventById(confirmed.eventId)!;
      final before = event.sold;

      state.reservations.cancelBooking(confirmed.id);

      expect(state.events.eventById(event.id)!.sold, before - confirmed.seats);
      expect(
        state.reservations.bookingById(confirmed.id)!.status,
        BookingStatus.cancelled,
      );
      expect(
        state.reservations.upcomingBookings.map((b) => b.id),
        isNot(contains(confirmed.id)),
      );
    });

    test('cancelling a pending hold leaves the sold count untouched', () {
      final state = memberState();
      final pending = state.reservations.cancellableBookings.first;
      final event = state.events.eventById(pending.eventId)!;
      final before = event.sold;

      state.reservations.cancelBooking(pending.id);

      expect(state.events.eventById(event.id)!.sold, before);
    });

    test('a pending booking is held, not sold, until payment', () {
      final state = memberState();
      final event = state.events.eventById('ev-carthage')!;
      final before = event.sold;

      final held = state.reservations.book(
        event: event,
        tier: event.seatTiers.first,
        seats: 2,
        attendeeName: 'Amel',
        status: BookingStatus.pending,
      )!;

      expect(state.events.eventById(event.id)!.sold, before);

      // The buyer cannot declare their own ticket paid.
      expect(state.reservations.confirmBooking(held.id), isFalse);
      state.auth.signIn(
        email: 'organisateur@eventhub.tn',
        password: AuthService.demoPassword,
      );
      expect(state.reservations.confirmBooking(held.id), isTrue);
      final live = state.events.eventById(event.id)!;
      expect(live.sold, before + 2);
      expect(live.held, 0);
      expect(state.reservations.confirmBooking(held.id), isFalse);
    });
  });

  group('Cart and orders', () {
    test('adding the same tier twice merges into one line', () {
      final state = memberState();
      final event = state.events.eventById('ev-carthage')!;
      final tier = event.seatTiers.first;

      state.reservations.addToCart(event, tier);
      state.reservations.addToCart(event, tier, seats: 2);

      expect(state.reservations.cart, hasLength(1));
      expect(state.reservations.cartSeats, 3);
      expect(state.reservations.cartTotal, tier.price * 3);
    });

    test('a stepper brought back to zero removes the line', () {
      final state = memberState();
      final event = state.events.eventById('ev-carthage')!;
      final tier = event.seatTiers.first;
      state.reservations.addToCart(event, tier);

      state.reservations.setCartSeats(event.id, tier.label, 0);

      expect(state.reservations.cart, isEmpty);
    });

    test('checking out books every line under one order reference', () {
      final state = memberState();
      final events = state.events.visibleEvents
          .where((e) => e.seatTiers.isNotEmpty && !e.isSoldOut)
          .take(2)
          .toList();
      expect(events, hasLength(2));
      for (final event in events) {
        state.reservations.addToCart(event, event.seatTiers.first);
      }
      final soldBefore = events
          .map((e) => state.events.eventById(e.id)!.sold)
          .toList();

      final order = state.reservations.checkoutCart(
        attendeeName: 'Yassine Ben Salem',
        paymentMethod: 'Carte bancaire',
      );

      expect(order, isNotNull);
      expect(order!.bookingIds, hasLength(2));
      expect(state.reservations.cart, isEmpty);
      expect(state.reservations.orders.map((o) => o.id), contains(order.id));
      for (var i = 0; i < events.length; i++) {
        expect(state.events.eventById(events[i].id)!.sold, soldBefore[i] + 1);
        final booking = state.reservations.bookingById(order.bookingIds[i])!;
        expect(booking.orderId, order.id);
        expect(booking.attendeeName, 'Yassine Ben Salem');
      }
      expect(
        order.total,
        state.reservations.bookingById(order.bookingIds[0])!.total +
            state.reservations.bookingById(order.bookingIds[1])!.total,
      );
    });

    test('an empty cart cannot be turned into an order', () {
      final state = memberState();
      expect(
        state.reservations.checkoutCart(
          attendeeName: 'Yassine Ben Salem',
          paymentMethod: 'Carte bancaire',
        ),
        isNull,
      );
      expect(state.reservations.orders, isEmpty);
    });

    test('a pay-on-site order holds the seats without selling them', () {
      final state = memberState();
      final event = state.events.visibleEvents.firstWhere(
        (e) => e.seatTiers.isNotEmpty && !e.isSoldOut,
      );
      state.reservations.addToCart(event, event.seatTiers.first);
      final soldBefore = event.sold;

      final order = state.reservations.checkoutCart(
        attendeeName: 'Yassine Ben Salem',
        paymentMethod: 'Paiement à l\'entrée',
        status: BookingStatus.pending,
      );

      expect(order, isNotNull);
      expect(
        state.reservations.bookingById(order!.bookingIds.first)!.status,
        BookingStatus.pending,
      );
      expect(state.events.eventById(event.id)!.sold, soldBefore);
    });
  });

  group('Seat stock', () {
    // ev-caligula: Orchestre 22, Balcon 7.
    const id = 'ev-caligula';
    AppEvent live(AppProviders state) => state.events.eventById(id)!;
    SeatTier tier(AppProviders state, String label) =>
        live(state).seatTiers.firstWhere((t) => t.label == label);
    Booking? take(
      AppProviders state,
      String label,
      int seats, {
      BookingStatus status = BookingStatus.confirmed,
    }) => state.reservations.book(
      event: live(state),
      tier: tier(state, label),
      seats: seats,
      attendeeName: 'Test',
      status: status,
    );

    test('a category goes down with sales and refuses more than its stock', () {
      final state = memberState();
      expect(take(state, 'Balcon', 8), isNull);
      final booking = take(state, 'Balcon', 5)!;
      expect(tier(state, 'Balcon').remaining, 2);
      expect(tier(state, 'Orchestre').remaining, 22);

      final sold = live(state).sold;
      expect(take(state, 'Balcon', 3), isNull);
      expect(live(state).sold, sold);

      expect(state.reservations.cancelBooking(booking.id), isTrue);
      expect(tier(state, 'Balcon').remaining, 7);
      // Cancelling twice must not create seats.
      expect(state.reservations.cancelBooking(booking.id), isFalse);
      expect(tier(state, 'Balcon').remaining, 7);
    });

    test('seats held for payment at the gate cannot be sold again', () {
      final state = memberState();
      final remaining = live(state).remaining;
      final sold = live(state).sold;
      take(state, 'Balcon', 7, status: BookingStatus.pending);

      expect(live(state).sold, sold);
      expect(live(state).remaining, remaining - 7);
      expect(take(state, 'Balcon', 1), isNull);
    });

    test('unpaid gate seats go back on sale 30 minutes before the start', () {
      final state = memberState();
      final remaining = live(state).remaining;
      final held = take(state, 'Balcon', 7, status: BookingStatus.pending)!;
      final service = state.reservations.service;
      final start = live(state).startsAt;

      service.releaseExpiredHolds(
        now: start.subtract(const Duration(minutes: 31)),
      );
      expect(live(state).held, 7);

      service.releaseExpiredHolds(
        now: start.subtract(const Duration(minutes: 30)),
      );
      expect(
        state.reservations.bookingById(held.id)!.status,
        BookingStatus.cancelled,
      );
      expect(live(state).held, 0);
      expect(live(state).remaining, remaining);
      expect(tier(state, 'Balcon').remaining, 7);
      expect(state.reservations.confirmBooking(held.id), isFalse);
    });

    test('an event about to start no longer takes gate payments', () {
      final state = organizerState();
      final draft = state.events.publishEvent(
        title: 'Match amical',
        tagline: '',
        categoryKey: 'sportif',
        city: 'Tunis',
        venue: 'Stade municipal',
        startsAt: DateTime.now().add(const Duration(minutes: 20)),
        price: 5,
        capacity: 10,
        description: 'Match amical.',
      );
      signInAsAdmin(state);
      state.events.validateEvent(draft.id);
      Booking? take(BookingStatus status) => state.reservations.book(
        event: draft,
        tier: draft.seatTiers.first,
        seats: 1,
        attendeeName: 'Test',
        status: status,
      );
      expect(take(BookingStatus.pending), isNull);
      expect(take(BookingStatus.confirmed), isNotNull);
    });

    test('past and unvalidated events cannot be booked', () {
      final state = memberState();
      for (final eventId in ['ev-nuit-du-sahel', 'ev-spectacle-souk']) {
        final event = state.events.eventById(eventId)!;
        final booking = state.reservations.book(
          event: event,
          tier: event.seatTiers.first,
          seats: 1,
          attendeeName: 'Test',
        );
        expect(booking, isNull, reason: eventId);
      }
    });

    test('the cart is refused as a whole when one line is short', () {
      final state = memberState();
      final other = state.events.eventById('ev-derby')!;
      expect(
        state.reservations.addToCart(other, other.seatTiers.first),
        isNull,
      );
      expect(
        state.reservations.addToCart(
          live(state),
          tier(state, 'Balcon'),
          seats: 5,
        ),
        isNull,
      );
      expect(
        state.reservations.addToCart(
          live(state),
          tier(state, 'Balcon'),
          seats: 3,
        ),
        contains('plus que 7 places'),
      );
      expect(take(state, 'Balcon', 4), isNotNull);

      final count = state.reservations.allBookings.length;
      expect(state.reservations.cartProblem(), contains('plus que 3 places'));
      expect(
        state.reservations.checkoutCart(
          attendeeName: 'Test',
          paymentMethod: 'Carte bancaire',
        ),
        isNull,
      );
      expect(state.reservations.allBookings, hasLength(count));
      expect(state.reservations.cart, hasLength(2));
    });

    test('editing a flat-rate event updates its ticket, not its sales', () {
      final state = memberState();
      state.auth.switchRole(UserRole.organizer);
      final draft = state.events.publishEvent(
        title: 'Concert au port',
        tagline: '',
        categoryKey: 'culturel',
        city: 'Bizerte',
        venue: 'Vieux port',
        startsAt: DateTime.now().add(const Duration(days: 6)),
        price: 10,
        capacity: 20,
        description: 'Concert en plein air.',
      );
      signInAsAdmin(state);
      state.events.validateEvent(draft.id);
      final stale = state.events.eventById(draft.id)!;
      state.reservations.book(
        event: stale,
        tier: stale.seatTiers.first,
        seats: 4,
        attendeeName: 'Test',
      );

      state.auth.signIn(
        email: AuthService.demoEmail,
        password: AuthService.demoPassword,
      );
      state.events.updateEvent(stale.copyWith(price: 15, capacity: 30));

      final event = state.events.eventById(draft.id)!;
      expect(event.sold, 4);
      expect(event.status, EventStatus.open);
      expect(event.seatTiers.single.price, 15);
      expect(event.seatTiers.single.remaining, 26);
    });
  });

  group('Ticket ownership', () {
    const password = AuthService.demoPassword;

    Booking? bookDerby(AppProviders state) {
      final event = state.events.eventById('ev-derby')!;
      return state.reservations.book(
        event: event,
        tier: event.seatTiers.first,
        seats: 1,
        attendeeName: 'Test',
      );
    }

    test('a guest sees no ticket and cannot book', () {
      final state = AppProviders()..auth.signInAsGuest();
      final event = state.events.eventById('ev-derby')!;

      expect(state.reservations.upcomingBookings, isEmpty);
      expect(state.reservations.pastBookings, isEmpty);
      expect(state.reviews.myReviews, isEmpty);
      expect(state.reviews.reviewableEvents, isEmpty);

      expect(bookDerby(state), isNull);
      state.reservations.addToCart(event, event.seatTiers.first);
      expect(
        state.reservations.checkoutCart(
          attendeeName: 'Invité',
          paymentMethod: 'Carte bancaire',
        ),
        isNull,
      );
      expect(state.reservations.cart, hasLength(1));
      expect(state.events.eventById(event.id)!.sold, event.sold);
    });

    test('each account only sees its own tickets and orders', () {
      final state = memberState();
      final memberTickets = state.reservations.activeBookingCount;
      expect(memberTickets, greaterThan(0));

      registerAmel(state);
      expect(state.reservations.activeBookingCount, 0);
      final event = state.events.eventById('ev-derby')!;
      state.reservations.addToCart(event, event.seatTiers.first);
      state.reservations.checkoutCart(
        attendeeName: 'Amel',
        paymentMethod: 'Carte bancaire',
      );
      expect(state.reservations.activeBookingCount, 1);
      expect(state.reservations.orders, hasLength(1));

      state.auth.signIn(email: AuthService.demoEmail, password: password);
      expect(state.reservations.activeBookingCount, memberTickets);
      expect(state.reservations.orders, isEmpty);

      state.auth.signIn(email: ' Amel@EventHub.tn ', password: password);
      expect(state.reservations.activeBookingCount, 1);
    });

    test('nobody cancels the ticket of someone else', () {
      final state = memberState();
      final ticket = bookDerby(state)!;

      registerAmel(state);
      expect(state.reservations.cancelBooking(ticket.id), isFalse);
      expect(
        state.reservations.bookingById(ticket.id)!.status,
        BookingStatus.confirmed,
      );
    });

    test('a review only counts for the account that wrote it', () {
      final state = memberState();
      expect(state.reviews.hasReviewed('ev-beach'), isTrue);

      registerAmel(state);
      expect(state.reviews.hasReviewed('ev-beach'), isFalse);
      expect(state.reviews.myReviews, isEmpty);
    });

    test('favourites belong to the account that picked them', () {
      final state = memberState();
      expect(state.events.favourites, {'ev-malouf'});
      state.events.toggleFavourite('ev-derby');

      registerAmel(state);
      expect(state.events.favourites, isEmpty);
      expect(state.events.isFavourite('ev-derby'), isFalse);
      state.events.toggleFavourite('ev-gala');

      state.auth.signOut();
      state.auth.signIn(email: AuthService.demoEmail, password: password);
      expect(state.events.favourites, {'ev-malouf', 'ev-derby'});
      state.auth.signIn(email: 'amel@eventhub.tn', password: password);
      expect(state.events.favourites, {'ev-gala'});
    });

    test('guest favourites join the account they sign in to', () {
      final state = AppProviders()..auth.signInAsGuest();
      expect(state.events.favourites, isEmpty);
      state.events.toggleFavourite('ev-derby');
      expect(state.events.isFavourite('ev-derby'), isTrue);

      state.auth.signIn(email: AuthService.demoEmail, password: password);
      expect(state.events.favourites, {'ev-malouf', 'ev-derby'});
    });

    test('a guest who leaves takes their favourites and cart away', () {
      final state = AppProviders()..auth.signInAsGuest();
      final event = state.events.eventById('ev-derby')!;
      state.events.toggleFavourite(event.id);
      state.reservations.addToCart(event, event.seatTiers.first);

      state.auth.signOut();
      registerAmel(state);
      expect(state.events.favourites, isEmpty);
      expect(state.reservations.cart, isEmpty);
    });

    test('the cart follows a guest who signs in, not the next member', () {
      final state = AppProviders()..auth.signInAsGuest();
      final event = state.events.eventById('ev-derby')!;
      state.reservations.addToCart(event, event.seatTiers.first);

      state.auth.signIn(email: AuthService.demoEmail, password: password);
      expect(state.reservations.cart, hasLength(1));
      state.auth.switchRole(UserRole.organizer);
      expect(state.reservations.cart, hasLength(1));

      state.auth.signOut();
      expect(state.reservations.cart, isEmpty);
    });
  });

  group('EventService', () {
    test('visibleEvents hides past events and honours the category filter', () {
      final state = AppProviders();
      expect(
        state.events.visibleEvents.every(
          (e) => e.effectiveStatus != EventStatus.past,
        ),
        isTrue,
      );

      state.events.setCategory('sportif');
      expect(state.events.visibleEvents, isNotEmpty);
      expect(
        state.events.visibleEvents.every((e) => e.categoryKey == 'sportif'),
        isTrue,
      );
    });

    test('search matches venue and headliner, not only the title', () {
      final state = AppProviders();
      state.events.setQuery('Radès');
      expect(state.events.visibleEvents.map((e) => e.id), contains('ev-derby'));
    });

    test('sorting by price is ascending within a neutral city', () {
      // The feed boosts the selected city to the top, so use a city with no
      // events to observe the raw price ordering.
      final state = AppProviders()
        ..events.setCity('Kef')
        ..events.setSort(SortLabel.byPrice);
      final prices = state.events.visibleEvents
          .map((e) => e.bestPrice)
          .toList();
      expect(prices, isNotEmpty);
      expect(prices, orderedEquals(prices.toList()..sort()));
    });

    test('publishing an event adds it to the organiser portfolio', () {
      final state = organizerState();
      final before = state.events.organizerEvents.length;

      final created = state.events.publishEvent(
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

      expect(state.events.organizerEvents.length, before + 1);
      expect(state.events.eventsAwaitingValidation, contains(created));
      expect(created.revenue, 0);
    });

    test('organiser totals stay in sync with the catalogue', () {
      final state = organizerState();
      final events = state.events.organizerEvents;

      expect(
        state.events.organizerTicketsSold,
        events.fold<int>(0, (sum, e) => sum + e.sold),
      );
      expect(
        state.events.organizerRevenue,
        events.fold<double>(0, (sum, e) => sum + e.revenue),
      );
    });
  });

  group('Availability statuses', () {
    AppEvent build({
      required int sold,
      required int capacity,
      EventStatus status = EventStatus.open,
    }) {
      return AppEvent(
        id: 'ev-x-$sold',
        title: 'Test',
        tagline: 'Test',
        categoryKey: 'culturel',
        city: 'Sfax',
        venue: 'Théâtre public',
        address: 'Sfax',
        startsAt: DateTime.now().add(const Duration(days: 5)),
        timeLabel: '20:00',
        price: 20,
        capacity: capacity,
        sold: sold,
        rating: 0,
        reviewCount: 0,
        description: 'Description',
        status: status,
      );
    }

    test('the three brief statuses map to seats and validation', () {
      expect(build(sold: 10, capacity: 100).availabilityLabel, 'Disponible');
      expect(build(sold: 100, capacity: 100).availabilityLabel, 'Complet');
      expect(
        build(
          sold: 0,
          capacity: 100,
          status: EventStatus.draft,
        ).availabilityLabel,
        'En attente',
      );
    });

    test('a published-but-pending event stays out of the attendee feed', () {
      final state = organizerState();

      final pending = state.events.publishEvent(
        title: 'Salon du Livre de Sfax',
        tagline: 'Rencontres d\'auteurs',
        categoryKey: 'culturel',
        city: 'Sfax',
        venue: 'Palais de la Culture',
        startsAt: DateTime.now().add(const Duration(days: 20)),
        price: 5,
        capacity: 200,
        description: 'Trois jours de rencontres et de dédicaces.',
      );

      expect(pending.status, EventStatus.draft);
      expect(
        state.events.organizerEvents.map((e) => e.id),
        contains(pending.id),
      );
      expect(
        state.events.visibleEvents.map((e) => e.id),
        isNot(contains(pending.id)),
      );
      expect(
        state.events.featuredEvents.map((e) => e.id),
        isNot(contains(pending.id)),
      );
    });

    test('an admin, not the organiser, puts an event on sale', () {
      final state = AppProviders();
      state.auth
        ..signIn(email: 'moomen@eventhub.tn', password: 'eventhub2026')
        ..switchRole(UserRole.organizer);
      final pending = state.events.publishEvent(
        title: 'Festival de la Kasbah',
        tagline: 'Théâtre de rue',
        categoryKey: 'culturel',
        city: 'Tunis',
        venue: 'Kasbah',
        startsAt: DateTime.now().add(const Duration(days: 9)),
        price: 10,
        capacity: 90,
        description: 'Une journée de spectacles dans la vieille ville.',
      );

      // Neither directly nor through an edit.
      expect(state.events.validateEvent(pending.id), isFalse);
      state.events.updateEvent(pending.copyWith(status: EventStatus.open));
      expect(state.events.eventById(pending.id)!.status, EventStatus.draft);

      signInAsAdmin(state);
      expect(state.events.validateEvent(pending.id), isTrue);

      final live = state.events.eventById(pending.id)!;
      expect(live.effectiveStatus, EventStatus.open);
      expect(live.availabilityLabel, 'Disponible');
      expect(state.events.visibleEvents.map((e) => e.id), contains(pending.id));
    });
  });

  group('ReviewService', () {
    test('a published review lifts the event rating', () {
      final state = memberState();
      final event = state.events.eventById('ev-derby')!;
      final before = state.events.ratingOf(event);

      state.reviews.addReview(
        eventId: event.id,
        rating: 1,
        body: 'Trop long en tribune.',
        themes: const [],
      );

      expect(state.events.ratingOf(event), lessThan(before));
      expect(state.events.reviewCountOf(event), event.reviewCount + 1);
      expect(state.reviews.hasReviewed(event.id), isTrue);
    });

    test('reviews add up in the average and carry their real author', () {
      final state = memberState();
      final event = state.events.eventById('ev-derby')!;
      void review(int rating) => state.reviews.addReview(
        eventId: event.id,
        rating: rating,
        body: 'Avis de test.',
        themes: const [],
      );
      review(1);
      registerAmel(state);
      review(5);

      final count = event.reviewCount;
      expect(state.events.reviewCountOf(event), count + 2);
      expect(
        state.events.ratingOf(event),
        closeTo((event.rating * count + 6) / (count + 2), 0.0001),
      );
      expect(
        state.reviews.reviewsFor(event.id).map((r) => r.author),
        containsAll(['Yassine S.', 'Amel T.']),
      );
    });

    test('each published review gets its own id', () {
      final state = memberState();
      for (final eventId in ['ev-derby', 'ev-carthage']) {
        state.reviews.addReview(
          eventId: eventId,
          rating: 4,
          body: 'Très bonne organisation.',
          themes: const [],
        );
      }
      final carthage = state.reviews
          .reviewsFor('ev-carthage')
          .firstWhere(state.reviews.isMine);
      final derby = state.reviews
          .reviewsFor('ev-derby')
          .firstWhere(state.reviews.isMine);
      expect(carthage.id, isNot(derby.id));

      state.reviews.markHelpful(carthage.id);
      bool marked(String eventId) => state.reviews
          .reviewsFor(eventId)
          .firstWhere(state.reviews.isMine)
          .markedHelpful;
      expect(marked('ev-carthage'), isTrue);
      expect(marked('ev-derby'), isFalse);
    });

    test('an event can only be reviewed once by the signed-in member', () {
      final state = memberState();
      expect(state.reviews.reviewableEvents, isNotEmpty);
      final first = state.reviews.reviewableEvents.first;

      state.reviews.addReview(
        eventId: first.id,
        rating: 5,
        body: 'Soirée parfaite du début à la fin.',
        themes: const ['Ambiance'],
      );

      expect(
        state.reviews.reviewableEvents.map((e) => e.id),
        isNot(contains(first.id)),
      );
    });
  });

  group('AuthService', () {
    test('switching role changes the organiser workspace', () {
      final state = AppProviders();
      state.auth.signIn(email: AuthService.demoEmail, password: 'eventhub2026');
      expect(state.auth.isOrganizer, isFalse);

      state.auth.switchRole(UserRole.organizer);
      expect(state.auth.isOrganizer, isTrue);
    });

    test('sign-in rejects a malformed email and a short password', () {
      final auth = AuthService();
      expect(
        auth.signIn(email: 'pas-un-email', password: 'eventhub2026').error,
        'Adresse email invalide',
      );
      expect(
        auth.signIn(email: 'amel@eventhub.tn', password: '123').error,
        'Mot de passe : 6 caractères minimum',
      );
    });

    test('the demo account keeps its known identity', () {
      final auth = AuthService();
      final result = auth.signIn(
        email: AuthService.demoEmail,
        password: 'eventhub2026',
      );
      expect(result.user?.fullName, 'Yassine Ben Salem');
    });

    test('only the right password opens an account', () {
      final auth = AuthService();
      const wrong = 'Email ou mot de passe incorrect';
      expect(
        auth.signIn(email: 'admin@eventhub.tn', password: 'azerty12').error,
        wrong,
      );
      expect(
        auth.signIn(email: 'inconnu@eventhub.tn', password: 'azerty12').error,
        wrong,
      );
      expect(auth.isSignedIn, isFalse);

      auth
        ..register(
          fullName: 'Amel Trabelsi',
          email: 'amel@eventhub.tn',
          password: 'motdepasse1',
          role: UserRole.attendee,
        )
        ..signOut();
      expect(
        auth.signIn(email: 'amel@eventhub.tn', password: 'motdepasse2').error,
        wrong,
      );
      expect(
        auth.signIn(email: 'amel@eventhub.tn', password: 'motdepasse1').error,
        isNull,
      );
    });

    test('nobody promotes themselves to administrator', () {
      final state = memberState();
      state.auth.switchRole(UserRole.admin);
      expect(state.auth.isAdmin, isFalse);
    });

    test('registering twice with the same email is refused', () {
      final auth = AuthService();
      auth.register(
        fullName: 'Amel Trabelsi',
        email: 'amel@eventhub.tn',
        password: 'eventhub2026',
        role: UserRole.organizer,
      );
      final second = auth.register(
        fullName: 'Amel Trabelsi',
        email: 'amel@eventhub.tn',
        password: 'eventhub2026',
        role: UserRole.organizer,
      );
      expect(second.error, 'Ce compte existe déjà');
    });
  });

  group('Rights', () {
    test('an attendee cannot modify an event', () {
      final state = AppProviders();
      state.auth.signIn(email: AuthService.demoEmail, password: 'eventhub2026');
      final event = state.events.eventById('ev-carthage')!;

      expect(state.events.canManage(event.id), isFalse);
      expect(state.events.updateEvent(event.copyWith(title: 'X')), isFalse);
    });

    test('an organiser only modifies events they own', () {
      final state = AppProviders();
      state.auth.signIn(
        email: 'organisateur@eventhub.tn',
        password: 'eventhub2026',
      );

      expect(state.events.canManage('ev-carthage'), isTrue);
      expect(state.events.canManage('ev-derby'), isFalse);
      expect(state.events.organizerEvents, hasLength(4));

      // Another organiser starts from scratch and cannot touch them.
      state.auth.signIn(email: AuthService.demoEmail, password: 'eventhub2026');
      state.auth.switchRole(UserRole.organizer);
      expect(state.events.organizerEvents, isEmpty);
      expect(state.events.organizerTicketsSold, 0);
      expect(state.events.canManage('ev-carthage'), isFalse);
      expect(state.events.archiveEvent('ev-carthage'), isFalse);
      expect(state.events.eventById('ev-carthage'), isNotNull);
    });
  });

  group('MapService', () {
    test('projects Tunis inside the frame and keeps the aspect ratio', () {
      const map = MapService();
      final tunis = map.normalize(const GeoPoint(36.8065, 10.1815));
      expect(tunis.x, inInclusiveRange(0.5, 0.9));
      expect(tunis.y, inInclusiveRange(0.0, 0.2));
      expect(map.aspectRatio, inInclusiveRange(0.4, 0.6));
    });

    test('zones group venues by region', () {
      const map = MapService();
      final events = [
        AppEvent(
          id: 'a',
          title: 'A',
          tagline: '',
          categoryKey: 'culturel',
          city: 'La Marsa',
          venue: 'Plage',
          address: '',
          startsAt: DateTime.now(),
          timeLabel: '20:00',
          price: 10,
          capacity: 10,
          sold: 0,
          rating: 0,
          reviewCount: 0,
          description: '',
        ),
        AppEvent(
          id: 'b',
          title: 'B',
          tagline: '',
          categoryKey: 'sportif',
          city: 'Sfax',
          venue: 'Stade',
          address: '',
          startsAt: DateTime.now(),
          timeLabel: '20:00',
          price: 10,
          capacity: 10,
          sold: 0,
          rating: 0,
          reviewCount: 0,
          description: '',
        ),
      ];

      expect(map.inZone(events, 'grand-tunis').map((e) => e.id), ['a']);
      expect(map.inZone(events, 'sud').map((e) => e.id), ['b']);
      expect(map.inZone(events, 'toutes').length, 2);
    });

    test('a tap on the map snaps to the nearest venue city', () {
      const map = MapService();
      final snapped = map.nearestCity(const GeoPoint(36.85, 10.30));
      expect(snapped?.name, anyOf('Carthage', 'Sidi Bou Saïd', 'La Marsa'));
    });
  });

  group('Feed filters', () {
    test('the date window keeps only events inside the availability range', () {
      final now = DateTime(2026, 11, 3, 9);
      final inTwoHours = DateTime(2026, 11, 3, 11);
      final inFiveDays = DateTime(2026, 11, 8);
      final inThreeWeeks = DateTime(2026, 11, 23);

      expect(DateWindow.today.contains(inTwoHours, now: now), isTrue);
      expect(DateWindow.today.contains(inFiveDays, now: now), isFalse);
      expect(DateWindow.week.contains(inFiveDays, now: now), isTrue);
      expect(DateWindow.week.contains(inThreeWeeks, now: now), isFalse);
      expect(DateWindow.month.contains(inThreeWeeks, now: now), isTrue);
      expect(DateWindow.all.contains(inThreeWeeks, now: now), isTrue);
      expect(
        DateWindow.month.contains(DateTime(2026, 12, 2), now: now),
        isFalse,
      );
    });

    test('the feed narrows to the chosen zone', () {
      final state = AppProviders();
      final countryWide = state.events.visibleEvents.length;

      state.events.setZone('grand-tunis');
      final narrowed = state.events.visibleEvents;

      expect(narrowed.length, lessThan(countryWide));
      expect(narrowed, isNotEmpty);
      final zone = zoneByKey('grand-tunis');
      for (final event in narrowed) {
        expect(zone.contains(event.location), isTrue);
      }
    });

    test('resetting the filters clears zone and date window', () {
      final state = AppProviders();
      state.events.setZone('sahel');
      state.events.setWindow(DateWindow.today);

      state.events.resetFilters();

      expect(state.events.zone, 'toutes');
      expect(state.events.window, DateWindow.all);
    });

    test('narrowing the date window removes events held for later', () {
      final state = AppProviders();
      final allDates = state.events.visibleEvents.length;

      state.events.setWindow(DateWindow.today);
      final todayOnly = state.events.visibleEvents;

      expect(todayOnly.length, lessThanOrEqualTo(allDates));
      for (final event in todayOnly) {
        expect(DateWindow.today.contains(event.startsAt), isTrue);
      }
    });
  });

  group('PaymentService', () {
    const payment = PaymentService();

    test('a valid card is approved with a reference', () async {
      final result = await payment.pay(
        method: 'Carte bancaire',
        amount: 70,
        cardNumber: '4242 4242 4242 4242',
        cardHolder: 'Yassine Ben Salem',
      );
      expect(result.isApproved, isTrue);
      expect(result.reference, startsWith('CB-'));
    });

    test('the sandbox refusal card is declined', () async {
      final result = await payment.pay(
        method: 'Carte bancaire',
        amount: 70,
        cardNumber: '4000 0000 0000 0002',
        cardHolder: 'Yassine Ben Salem',
      );
      expect(result.status, PaymentStatus.declined);
    });

    test(
      'paying at the gate leaves the order awaiting on-site settlement',
      () async {
        final result = await payment.pay(
          method: "Paiement à l'entrée",
          amount: 35,
        );
        expect(result.isAwaitingOnSite, isTrue);
      },
    );

    test('a mobile payment needs eight digits', () async {
      final result = await payment.pay(
        method: 'Konnect',
        amount: 20,
        phone: '12345',
        carrier: 'Ooredoo',
      );
      expect(result.status, PaymentStatus.declined);
    });
  });

  group('Reports and admin moderation', () {
    AppProviders signedInAs(String email) {
      final state = AppProviders();
      state.auth.signIn(email: email, password: 'eventhub2026');
      return state;
    }

    test('a member report enters the moderation queue', () {
      final state = signedInAs(AuthService.demoEmail);
      final before = state.reports.pendingReports.length;

      final report = state.reports.submit(
        eventId: 'ev-derby',
        reason: 'Adresse du lieu inexacte',
        message: 'La porte 4 est fermée, l\'accès réel est côté avenue 7.',
      );

      expect(report, isNotNull);
      expect(report!.status, ReportStatus.pending);
      expect(report.author, 'Yassine Ben Salem');
      expect(state.reports.pendingReports.length, before + 1);
      expect(state.reports.reportsFor('ev-derby'), contains(report));
    });

    test('a guest cannot report an event', () {
      final state = AppProviders();
      state.auth.signInAsGuest();
      final before = state.reports.pendingReports.length;

      final report = state.reports.submit(
        eventId: 'ev-derby',
        reason: 'Autre problème',
        message: 'Un message suffisamment long pour être traité.',
      );

      expect(report, isNull);
      expect(state.reports.pendingReports.length, before);
    });

    test('an unactionable message is refused', () {
      final state = signedInAs(AuthService.demoEmail);

      expect(
        state.reports.submit(
          eventId: 'ev-derby',
          reason: 'Autre problème',
          message: 'Trop court',
        ),
        isNull,
      );
      expect(
        state.reports.submit(
          eventId: 'ev-inexistant',
          reason: 'Autre problème',
          message: 'Un message suffisamment long pour être traité.',
        ),
        isNull,
      );
    });

    test('only an admin closes a report', () {
      final member = signedInAs(AuthService.demoEmail);
      final report = member.reports.submit(
        eventId: 'ev-carthage',
        reason: 'Horaires incorrects',
        message: 'Le concert démarre à 20h30 et non à 21h comme indiqué.',
      )!;

      expect(member.auth.isAdmin, isFalse);
      expect(member.reports.resolve(report.id), isFalse);
      expect(member.reports.reject(report.id), isFalse);

      final admin = signedInAs('admin@eventhub.tn');
      expect(admin.auth.isAdmin, isTrue);
      expect(admin.reports.resolve(report.id), isTrue);

      final closed = admin.reports.allReports.firstWhere(
        (r) => r.id == report.id,
      );
      expect(closed.status, ReportStatus.resolved);
      expect(
        admin.reports.pendingReports.map((r) => r.id),
        isNot(contains(report.id)),
      );
      expect(admin.reports.closedReports.map((r) => r.id), contains(report.id));
    });

    test('an admin validates an event waiting for moderation', () {
      final state = signedInAs('admin@eventhub.tn');
      final waiting = state.events.eventsAwaitingValidation;
      expect(waiting.map((e) => e.id), contains('ev-spectacle-souk'));
      expect(
        state.events.visibleEvents.map((e) => e.id),
        isNot(contains('ev-spectacle-souk')),
      );

      expect(state.events.validateEvent('ev-spectacle-souk'), isTrue);

      final live = state.events.eventById('ev-spectacle-souk')!;
      expect(live.status, EventStatus.open);
      expect(live.availabilityLabel, 'Disponible');
      expect(state.events.visibleEvents.map((e) => e.id), contains(live.id));
    });

    test('validation and rejection are reserved to admins', () {
      final state = signedInAs(AuthService.demoEmail);

      expect(state.events.validateEvent('ev-spectacle-souk'), isFalse);
      expect(state.events.rejectEvent('ev-spectacle-souk'), isFalse);
      expect(state.events.eventById('ev-spectacle-souk'), isNotNull);
      expect(
        state.events.eventById('ev-spectacle-souk')!.status,
        EventStatus.draft,
      );
    });

    test('an admin refuses an event and it leaves the catalogue', () {
      final state = signedInAs('admin@eventhub.tn');

      expect(state.events.rejectEvent('ev-spectacle-souk'), isTrue);
      expect(state.events.eventById('ev-spectacle-souk'), isNull);
      expect(
        state.events.eventsAwaitingValidation.map((e) => e.id),
        isNot(contains('ev-spectacle-souk')),
      );
    });

    test('a validated event can no longer be validated twice', () {
      final state = signedInAs('admin@eventhub.tn');
      state.events.validateEvent('ev-spectacle-souk');

      expect(state.events.validateEvent('ev-spectacle-souk'), isFalse);
    });
  });
}

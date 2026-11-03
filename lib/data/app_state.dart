import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../models/models.dart';
import '../services/seed_data.dart';

enum SortLabel {
  byDate,
  byPrice,
  byPopularity;

  String get label => switch (this) {
    SortLabel.byDate => 'Date',
    SortLabel.byPrice => 'Prix',
    SortLabel.byPopularity => 'Popularité',
  };
}

/// In-memory store for the whole demo: session, catalogue, bookings, reviews.
class AppState extends ChangeNotifier {
  AppState()
    : _events = List<AppEvent>.from(kSeedEvents),
      _bookings = List<Booking>.from(kSeedBookings),
      _reviews = List<Review>.from(kSeedReviews),
      _managedEventIds = kOrganizerEventIds.toSet();

  final List<AppEvent> _events;
  final List<Booking> _bookings;
  final List<Review> _reviews;
  final Set<String> _managedEventIds;
  final Set<String> _favourites = <String>{'ev-malouf'};

  UserAccount? _user;
  bool _guestMode = false;
  String _city = 'Tunis';
  String _category = 'tous';
  String _query = '';
  SortLabel _sort = SortLabel.byDate;
  int _bookingCounter = 1000;

  // ---------------------------------------------------------------- session

  UserAccount? get user => _user;
  bool get isSignedIn => _user != null;
  bool get isGuest => _guestMode && _user == null;
  bool get isOrganizer => _user?.role == UserRole.organizer;
  String get displayName =>
      _user?.fullName ?? (_guestMode ? 'Invité' : 'Nouveau membre');
  String get firstName => _user?.firstName ?? 'Vous';
  String get city => _city;
  String get category => _category;
  String get query => _query;
  SortLabel get sort => _sort;

  void signIn({
    required String fullName,
    required String email,
    UserRole role = UserRole.attendee,
    bool guest = false,
  }) {
    _user = UserAccount(fullName: fullName, email: email, role: role);
    _guestMode = false;
    if (guest) _guestMode = true;
    notifyListeners();
  }

  void signOut() {
    _user = null;
    _guestMode = false;
    notifyListeners();
  }

  void switchRole(UserRole role) {
    final current = _user;
    if (current == null) return;
    _user = current.copyWith(role: role);
    notifyListeners();
  }

  void setCity(String value) {
    if (_city == value) return;
    _city = value;
    notifyListeners();
  }

  void setCategory(String value) {
    if (_category == value) return;
    _category = value;
    notifyListeners();
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  void setSort(SortLabel value) {
    if (_sort == value) return;
    _sort = value;
    notifyListeners();
  }

  void resetFilters() {
    _category = 'tous';
    _query = '';
    _sort = SortLabel.byDate;
    notifyListeners();
  }

  // ---------------------------------------------------------------- catalogue

  List<AppEvent> get allEvents => List.unmodifiable(_events);

  List<AppEvent> get upcomingEvents {
    final now = DateTime.now();
    return _events.where((e) => !e.startsAt.isBefore(now)).toList();
  }

  AppEvent? eventById(String id) {
    for (final event in _events) {
      if (event.id == id) return event;
    }
    return null;
  }

  List<AppEvent> get featuredEvents {
    final pool = upcomingEvents;
    final flagged = pool.where((e) => e.isFeatured).toList();
    if (flagged.length >= 3) return flagged;
    return [...flagged, ...pool.where((e) => !e.isFeatured)].take(3).toList();
  }

  /// Feed content: city + category + search, then sorted.
  ///
  /// The city filter is deliberately soft — a Tunisian user travelling to
  /// Radès or Sidi Bou Saïd still expects to see the Carthage and Marsa
  /// headlines — so the selected city is boosted to the top instead of
  /// hiding everything else.
  List<AppEvent> get visibleEvents {
    final q = _query.trim().toLowerCase();
    final matches = _events.where((e) {
      if (e.effectiveStatus == EventStatus.past) return false;
      if (_category != 'tous' && e.categoryKey != _category) return false;
      if (q.isEmpty) return true;
      return e.title.toLowerCase().contains(q) ||
          e.tagline.toLowerCase().contains(q) ||
          e.venue.toLowerCase().contains(q) ||
          e.city.toLowerCase().contains(q) ||
          e.headliner.toLowerCase().contains(q);
    }).toList();

    matches.sort((a, b) {
      final near = (b.city == _city ? 1 : 0) - (a.city == _city ? 1 : 0);
      if (near != 0) return near;
      return switch (_sort) {
        SortLabel.byDate => a.startsAt.compareTo(b.startsAt),
        SortLabel.byPrice => a.bestPrice.compareTo(b.bestPrice),
        SortLabel.byPopularity => b.rating.compareTo(a.rating),
      };
    });
    return matches;
  }

  List<AppEvent> get pastEvents {
    final now = DateTime.now();
    return _events.where((e) => e.startsAt.isBefore(now)).toList()
      ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
  }

  Set<String> get favourites => Set.unmodifiable(_favourites);

  bool isFavourite(String eventId) => _favourites.contains(eventId);

  void toggleFavourite(String eventId) {
    if (!_favourites.remove(eventId)) _favourites.add(eventId);
    notifyListeners();
  }

  // ---------------------------------------------------------------- bookings

  List<Booking> get allBookings => List.unmodifiable(_bookings);

  List<Booking> _activeBookings({required bool upcoming}) {
    final now = DateTime.now();
    final list = _bookings.where((b) {
      if (b.status == BookingStatus.cancelled) return false;
      final event = eventById(b.eventId);
      if (event == null) return false;
      return upcoming ? !event.startsAt.isBefore(now) : event.startsAt.isBefore(now);
    }).toList()
      ..sort((a, b) {
        final da = eventById(a.eventId)!.startsAt;
        final db = eventById(b.eventId)!.startsAt;
        return upcoming ? da.compareTo(db) : db.compareTo(da);
      });
    return list;
  }

  /// Soonest first — the trip the user is about to take.
  List<Booking> get upcomingBookings => _activeBookings(upcoming: true);

  /// Most recently finished first.
  List<Booking> get pastBookings => _activeBookings(upcoming: false);

  /// Bookings the member still holds — cancelled ones are excluded everywhere.
  int get activeBookingCount => upcomingBookings.length + pastBookings.length;

  List<Booking> get cancellableBookings =>
      _bookings.where((b) => b.isCancellable).toList();

  Booking? bookingById(String id) {
    for (final booking in _bookings) {
      if (booking.id == id) return booking;
    }
    return null;
  }

  Booking book({
    required AppEvent event,
    required SeatTier tier,
    required int seats,
    required String attendeeName,
  }) {
    _bookingCounter += 1;
    final code = event.title
        .replaceAll(RegExp(r'[^A-Za-z]'), '')
        .toUpperCase();
    final booking = Booking(
      id: 'bk-$_bookingCounter',
      ref: 'EVN-${DateTime.now().year}-${code.substring(0, math.min(4, code.length))}$_bookingCounter',
      eventId: event.id,
      tierLabel: '$seats place${seats > 1 ? 's' : ''} (${tier.label})',
      seats: seats,
      total: tier.price * seats,
      status: BookingStatus.confirmed,
      purchasedAt: DateTime.now(),
      seatLabel: event.gateLabel,
      attendeeName: attendeeName,
    );
    _bookings.add(booking);
    _events[_events.indexOf(event)] = event.copyWith(
      sold: event.sold + seats,
    );
    notifyListeners();
    return booking;
  }

  bool cancelBooking(String bookingId) {
    final index = _bookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) return false;
    final booking = _bookings[index];
    final event = eventById(booking.eventId);
    _bookings[index] = booking.copyWith(status: BookingStatus.cancelled);
    if (event != null) {
      _events[_events.indexOf(event)] = event.copyWith(
        sold: math.max(0, event.sold - booking.seats),
      );
    }
    notifyListeners();
    return true;
  }

  int get ticketsAttended =>
      _bookings.where((b) => b.status == BookingStatus.validated).length;

  // ---------------------------------------------------------------- reviews

  List<Review> get allReviews => List.unmodifiable(_reviews);

  List<Review> reviewsFor(String eventId) =>
      _reviews.where((r) => r.eventId == eventId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Review> get myReviews =>
      _reviews.where((r) => r.isMine).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  bool hasReviewed(String eventId) =>
      _reviews.any((r) => r.isMine && r.eventId == eventId);

  /// Events the user attended and can still rate.
  List<AppEvent> get reviewableEvents {
    final attended =
        _bookings
            .where(
              (b) =>
                  b.status == BookingStatus.validated ||
                  b.status == BookingStatus.confirmed,
            )
            .map((b) => b.eventId)
            .toSet();
    return _events
        .where((e) => attended.contains(e.id) && !hasReviewed(e.id))
        .toList();
  }

  void addReview({
    required String eventId,
    required int rating,
    required String body,
    required List<String> themes,
  }) {
    _reviews.add(
      Review(
        id: 'rv-mine-${DateTime.now().microsecondsSinceEpoch}',
        eventId: eventId,
        author: '$firstName B.',
        rating: rating,
        body: body,
        createdAt: DateTime.now(),
        themes: themes,
        isMine: true,
      ),
    );
    final event = eventById(eventId);
    if (event != null) {
      final total = event.rating * event.reviewCount + rating;
      _ratingOverrides[eventId] = total / (event.reviewCount + 1);
      _reviewCountOverrides[eventId] = event.reviewCount + 1;
    }
    notifyListeners();
  }

  final Map<String, double> _ratingOverrides = {};
  final Map<String, int> _reviewCountOverrides = {};

  double ratingOf(AppEvent event) =>
      _ratingOverrides[event.id] ?? event.rating;

  int reviewCountOf(AppEvent event) =>
      _reviewCountOverrides[event.id] ?? event.reviewCount;

  void markHelpful(String reviewId) {
    final index = _reviews.indexWhere((r) => r.id == reviewId);
    if (index == -1 || _reviews[index].markedHelpful) return;
    _reviews[index] = _reviews[index].copyWith(
      helpful: _reviews[index].helpful + 1,
      markedHelpful: true,
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------- organizer

  List<AppEvent> get organizerEvents {
    return _events.where((e) => _managedEventIds.contains(e.id)).toList()
      ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
  }

  int get organizerTicketsSold =>
      organizerEvents.fold(0, (sum, e) => sum + e.sold);

  double get organizerRevenue =>
      organizerEvents.fold(0, (sum, e) => sum + e.revenue);

  AppEvent publishEvent({
    required String title,
    required String tagline,
    required String categoryKey,
    required String city,
    required String venue,
    required DateTime startsAt,
    required double price,
    required int capacity,
    required String description,
  }) {
    final event = AppEvent(
      id: 'ev-user-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      tagline: tagline.isEmpty ? 'Nouvel événement' : tagline,
      categoryKey: categoryKey,
      city: city,
      venue: venue,
      address: '$venue, $city',
      startsAt: startsAt,
      timeLabel: timeLabel(startsAt),
      price: price,
      capacity: capacity,
      sold: 0,
      rating: 0,
      reviewCount: 0,
      description: description,
      highlights: const ['Événement publié via EventHub'],
      seatTiers: [SeatTier(label: 'Plein tarif', price: price, remaining: capacity)],
      gateLabel: 'Contrôle billetterie EventHub',
    );
    _events.insert(0, event);
    _managedEventIds.add(event.id);
    notifyListeners();
    return event;
  }

  void updateEvent(AppEvent updated) {
    final index = _events.indexWhere((e) => e.id == updated.id);
    if (index == -1) return;
    _events[index] = updated;
    notifyListeners();
  }

  void archiveEvent(String eventId) {
    _events.removeWhere((e) => e.id == eventId);
    _managedEventIds.remove(eventId);
    notifyListeners();
  }
}

/// Dependency-free `AppState` lookup: `AppStateScope.of(context)`.
class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'No AppStateScope found in the widget tree.');
    return scope!.notifier!;
  }
}

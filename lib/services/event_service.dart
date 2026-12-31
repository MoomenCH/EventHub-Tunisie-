import 'dart:math' as math;

import '../models/models.dart';
import './demo_database.dart';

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

/// Availability windows offered as quick filters above the feed.
enum DateWindow {
  today('Aujourd’hui'),
  week('Cette semaine'),
  month('Ce mois-ci'),
  all('Toutes les dates');

  const DateWindow(this.label);

  final String label;

  bool contains(DateTime date, {DateTime? now}) {
    if (this == DateWindow.all) return true;
    final reference = now ?? DateTime.now();
    final startOfDay = DateTime(reference.year, reference.month, reference.day);
    final end = switch (this) {
      DateWindow.today => startOfDay.add(const Duration(days: 1)),
      DateWindow.week => startOfDay.add(const Duration(days: 7)),
      DateWindow.month => DateTime(
        reference.month == 12 ? reference.year + 1 : reference.year,
        reference.month == 12 ? 1 : reference.month + 1,
        1,
      ),
      DateWindow.all => DateTime(9999),
    };
    return !date.isBefore(startOfDay) && date.isBefore(end);
  }
}

/// Catalogue rules: queries, sorting, favourites and the organiser's rights
/// over their own events.
class EventService {
  EventService(this._db);

  final DemoDatabase _db;

  List<AppEvent> get all => List.unmodifiable(_db.events);

  List<AppEvent> get upcoming {
    final now = DateTime.now();
    return _db.events
        .where((e) => e.isOnSale && !e.startsAt.isBefore(now))
        .toList();
  }

  List<AppEvent> get past {
    final now = DateTime.now();
    return _db.events
        .where((e) => e.isOnSale && e.startsAt.isBefore(now))
        .toList()
      ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
  }

  AppEvent? byId(String id) => _db.eventById(id);

  List<AppEvent> featured({int limit = 3}) {
    final pool = upcoming;
    final flagged = pool.where((e) => e.isFeatured).toList();
    if (flagged.length >= limit) return flagged;
    return [
      ...flagged,
      ...pool.where((e) => !e.isFeatured),
    ].take(limit).toList();
  }

  /// Feed content: category + zone + date window + search + sort, with the
  /// selected city boosted to the top instead of hiding the rest of the
  /// country.
  List<AppEvent> feed({
    required String city,
    required String category,
    required String query,
    required SortLabel sort,
    String zone = 'toutes',
    DateWindow window = DateWindow.all,
  }) {
    final q = query.trim().toLowerCase();
    final region = zoneByKey(zone);
    final matches = _db.events.where((e) {
      if (!e.isOnSale) return false;
      if (e.effectiveStatus == EventStatus.past) return false;
      if (category != 'tous' && e.categoryKey != category) return false;
      if (zone != 'toutes' && !region.contains(e.location)) return false;
      if (!window.contains(e.startsAt)) return false;
      if (q.isEmpty) return true;
      return e.title.toLowerCase().contains(q) ||
          e.tagline.toLowerCase().contains(q) ||
          e.venue.toLowerCase().contains(q) ||
          e.city.toLowerCase().contains(q) ||
          e.headliner.toLowerCase().contains(q);
    }).toList();

    matches.sort((a, b) {
      final near = (b.city == city ? 1 : 0) - (a.city == city ? 1 : 0);
      if (near != 0) return near;
      return switch (sort) {
        SortLabel.byDate => a.startsAt.compareTo(b.startsAt),
        SortLabel.byPrice => a.bestPrice.compareTo(b.bestPrice),
        SortLabel.byPopularity => b.rating.compareTo(a.rating),
      };
    });
    return matches;
  }

  /// Favourites belong to an account; a guest (empty owner) has a temporary
  /// list for the time of their visit.
  Set<String> favouritesOf(String owner) =>
      Set.unmodifiable(_db.favourites[owner] ?? const <String>{});

  bool isFavourite(String eventId, {required String owner}) =>
      _db.favourites[owner]?.contains(eventId) ?? false;

  void toggleFavourite(String eventId, {required String owner}) {
    final list = _db.favourites.putIfAbsent(owner, () => <String>{});
    if (!list.remove(eventId)) list.add(eventId);
  }

  /// Ends the guest's visit: their favourites join [owner] when they signed
  /// in, and are forgotten when they left.
  void closeGuestFavourites({required String owner}) {
    final guest = _db.favourites.remove('');
    if (guest == null || owner.isEmpty) return;
    _db.favourites.putIfAbsent(owner, () => <String>{}).addAll(guest);
  }

  // ------------------------------------------------------------- organiser

  List<AppEvent> managedBy(String owner) => owner.isEmpty
      ? const []
      : (_db.events.where((e) => e.organizerId == owner).toList()
          ..sort((a, b) => b.startsAt.compareTo(a.startsAt)));

  /// Security rule from the brief: only the owning organiser may edit or
  /// archive an event, and an attendee may not touch one at all.
  bool canModify(String eventId, UserAccount? user) =>
      user != null &&
      user.role == UserRole.organizer &&
      user.email.isNotEmpty &&
      _db.eventById(eventId)?.organizerId == user.email;

  int ticketsSoldBy(String owner) =>
      managedBy(owner).fold(0, (sum, e) => sum + e.sold);

  double revenueOf(String owner) =>
      managedBy(owner).fold(0, (sum, e) => sum + e.revenue);

  /// Submits an event: it stays "En attente" until an admin validates it.
  AppEvent publish({
    required String owner,
    required String title,
    required String tagline,
    required String categoryKey,
    required String city,
    required String venue,
    required DateTime startsAt,
    required double price,
    required int capacity,
    required String description,
    GeoPoint? point,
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
      seatTiers: [
        SeatTier(label: 'Plein tarif', price: price, remaining: capacity),
      ],
      gateLabel: 'Controle billetterie EventHub',
      point: point,
      organizerId: owner,
      status: EventStatus.draft,
    );
    _db.events.insert(0, event);
    return event;
  }

  /// Saves the organiser's edits. Sales figures and moderation status always
  /// come from the live event, never from the form.
  bool update(AppEvent event, UserAccount? user) {
    if (!canModify(event.id, user)) return false;
    final live = _db.eventById(event.id);
    if (live == null) return false;
    final edited = event.copyWith(
      sold: live.sold,
      held: live.held,
      status: live.status,
    );
    final tiers = live.seatTiers;
    _db.replaceEvent(
      edited.copyWith(
        // A flat-rate event follows the price and capacity of the form.
        seatTiers: tiers.length == 1
            ? [
                tiers.single.copyWith(
                  price: edited.price,
                  remaining: edited.remaining,
                ),
              ]
            : tiers,
      ),
    );
    return true;
  }

  bool archive(String eventId, UserAccount? user) {
    if (!canModify(eventId, user)) return false;
    _db.events.removeWhere((e) => e.id == eventId);
    return true;
  }

  // --------------------------------------------------------------- admin

  /// Events waiting for the platform moderation: invisible to attendees
  /// until an admin validates them.
  List<AppEvent> get awaitingValidation =>
      _db.events.where((e) => e.status == EventStatus.draft).toList()
        ..sort((a, b) => a.startsAt.compareTo(b.startsAt));

  /// The second half of the role model: an organiser submits, an admin
  /// approves. Nobody validates their own event.
  bool validate(String eventId, UserAccount? user) {
    if (user == null || user.role != UserRole.admin) return false;
    final event = _db.eventById(eventId);
    if (event == null || event.status != EventStatus.draft) return false;
    _db.replaceEvent(event.copyWith(status: EventStatus.open));
    return true;
  }

  bool rejectEvent(String eventId, UserAccount? user) {
    if (user == null || user.role != UserRole.admin) return false;
    final event = _db.eventById(eventId);
    if (event == null || event.status != EventStatus.draft) return false;
    _db.events.remove(event);
    return true;
  }

  // ------------------------------------------------------------- seats

  /// Moves seats of an event: positive amounts leave the stock, negative ones
  /// come back to it. The category [tier] follows the same movement.
  void moveSeats(
    String eventId, {
    String tier = '',
    int sold = 0,
    int held = 0,
  }) {
    final event = _db.eventById(eventId);
    if (event == null) return;
    final taken = sold + held;
    _db.replaceEvent(
      event.copyWith(
        sold: math.max(0, event.sold + sold),
        held: math.max(0, event.held + held),
        seatTiers: [
          for (final option in event.seatTiers)
            option.label == tier
                ? option.copyWith(
                    remaining: math.max(0, option.remaining - taken),
                  )
                : option,
        ],
      ),
    );
  }

  double ratingOf(AppEvent event) =>
      _db.ratingOverrides[event.id] ?? event.rating;

  int reviewCountOf(AppEvent event) =>
      _db.reviewCountOverrides[event.id] ?? event.reviewCount;

  /// Adds one rating to the running average, previous new reviews included.
  void applyRatingDelta(AppEvent event, int newRating) {
    final count = reviewCountOf(event);
    final total = ratingOf(event) * count + newRating;
    _db.ratingOverrides[event.id] = total / (count + 1);
    _db.reviewCountOverrides[event.id] = count + 1;
  }
}

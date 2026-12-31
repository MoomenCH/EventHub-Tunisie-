import 'dart:math' as math;

import 'package:flutter/material.dart';

import './geo.dart';

/// Most seats one member may take in a single category.
const kMaxSeatsPerLine = 8;

/// Seats to be paid at the gate are given back this long before the start.
const kGateHoldMargin = Duration(minutes: 30);

enum EventStatus { draft, open, almostFull, soldOut, past }

class EventCategory {
  const EventCategory(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;
}

const kCategories = <EventCategory>[
  EventCategory('tous', 'Tous', Icons.apps_rounded),
  EventCategory('culturel', 'Culturel', Icons.theaters_rounded),
  EventCategory('sportif', 'Sportif', Icons.stadium_rounded),
  EventCategory('divertissement', 'Divertissement', Icons.celebration_rounded),
  EventCategory('traditionnel', 'Traditionnel', Icons.umbrella_rounded),
  EventCategory('plein-air', 'Plein air', Icons.park_rounded),
];

EventCategory categoryByKey(String key) => kCategories.firstWhere(
  (c) => c.key == key,
  orElse: () => kCategories.first,
);

class SeatTier {
  const SeatTier({
    required this.label,
    required this.price,
    required this.remaining,
  });

  final String label;
  final double price;
  final int remaining;

  SeatTier copyWith({double? price, int? remaining}) => SeatTier(
    label: label,
    price: price ?? this.price,
    remaining: remaining ?? this.remaining,
  );
}

class AppEvent {
  const AppEvent({
    required this.id,
    required this.title,
    required this.tagline,
    required this.categoryKey,
    required this.city,
    required this.venue,
    required this.address,
    required this.startsAt,
    required this.timeLabel,
    required this.price,
    required this.capacity,
    required this.sold,
    required this.rating,
    required this.reviewCount,
    required this.description,
    this.headliner = '',
    this.highlights = const [],
    this.seatTiers = const [],
    this.status = EventStatus.open,
    this.organizerId = 'org-eventhub',
    this.isFeatured = false,
    this.gateLabel = '',
    this.held = 0,
    this.point,
  });

  final String id;
  final String title;
  final String tagline;
  final String categoryKey;
  final String city;
  final String venue;
  final String address;
  final DateTime startsAt;
  final String timeLabel;
  final double price;
  final int capacity;
  final int sold;

  /// Seats kept for "paiement à l'entrée" bookings: not sold yet, but no
  /// longer available either.
  final int held;
  final double rating;
  final int reviewCount;
  final String description;
  final String headliner;
  final List<String> highlights;
  final List<SeatTier> seatTiers;
  final EventStatus status;

  /// Email of the organiser account that owns the event.
  final String organizerId;
  final bool isFeatured;
  final String gateLabel;

  /// Where the venue sits on the map; falls back to the city anchor.
  final GeoPoint? point;

  int get remaining => math.max(0, capacity - sold - held);
  double get occupancy => capacity == 0 ? 0 : sold / capacity;
  double get revenue => sold * price;
  bool get isFree => price <= 0;
  bool get isSoldOut => remaining == 0;

  GeoPoint get location => point ?? pointForCity(city) ?? const GeoPoint(0, 0);
  bool get isGeolocated => pointForCity(city) != null || point != null;
  String get zoneKey => zoneKeyForCity(city);

  /// The brief's three-way availability: Disponible / Complet / En attente.
  /// "En attente" is an event the organiser created but whose ticket window
  /// is not open yet, so attendees must not see or buy it.
  bool get isOnSale => status != EventStatus.draft;

  EventStatus get effectiveStatus {
    if (startsAt.isBefore(DateTime.now())) return EventStatus.past;
    if (status == EventStatus.draft) return EventStatus.draft;
    if (isSoldOut) return EventStatus.soldOut;
    if (occupancy >= 0.85) return EventStatus.almostFull;
    return status;
  }

  String get availabilityLabel => switch (effectiveStatus) {
    EventStatus.draft => 'En attente',
    EventStatus.soldOut => 'Complet',
    EventStatus.almostFull => 'Presque complet',
    EventStatus.past => 'Terminé',
    EventStatus.open => 'Disponible',
  };

  /// Last moment to pay at the gate before the seats go back on sale.
  DateTime get gateDeadline => startsAt.subtract(kGateHoldMargin);

  bool get isBookable => switch (effectiveStatus) {
    EventStatus.open || EventStatus.almostFull => true,
    _ => false,
  };

  /// Categories on sale; an event without any sells a single flat rate.
  List<SeatTier> get offers => seatTiers.isNotEmpty
      ? seatTiers
      : [SeatTier(label: 'Plein tarif', price: price, remaining: remaining)];

  /// First category that still has seats, preselected when booking.
  SeatTier get defaultOffer => offers.firstWhere(
    (t) => availableIn(t.label) > 0,
    orElse: () => offers.first,
  );

  /// Seats left in a category, never more than what the venue has left.
  int availableIn(String tierLabel) {
    for (final tier in offers) {
      if (tier.label == tierLabel) return math.min(tier.remaining, remaining);
    }
    return 0;
  }

  double get bestPrice => seatTiers.isEmpty
      ? price
      : seatTiers.map((t) => t.price).reduce((a, b) => a < b ? a : b);

  AppEvent copyWith({
    String? title,
    String? tagline,
    String? categoryKey,
    String? city,
    String? venue,
    String? address,
    DateTime? startsAt,
    String? timeLabel,
    double? price,
    int? capacity,
    int? sold,
    int? held,
    String? description,
    String? headliner,
    EventStatus? status,
    bool? isFeatured,
    List<SeatTier>? seatTiers,
    GeoPoint? point,
  }) {
    return AppEvent(
      id: id,
      title: title ?? this.title,
      tagline: tagline ?? this.tagline,
      categoryKey: categoryKey ?? this.categoryKey,
      city: city ?? this.city,
      venue: venue ?? this.venue,
      address: address ?? this.address,
      startsAt: startsAt ?? this.startsAt,
      timeLabel: timeLabel ?? this.timeLabel,
      price: price ?? this.price,
      capacity: capacity ?? this.capacity,
      sold: sold ?? this.sold,
      held: held ?? this.held,
      rating: rating,
      reviewCount: reviewCount,
      description: description ?? this.description,
      headliner: headliner ?? this.headliner,
      highlights: highlights,
      seatTiers: seatTiers ?? this.seatTiers,
      status: status ?? this.status,
      organizerId: organizerId,
      isFeatured: isFeatured ?? this.isFeatured,
      gateLabel: gateLabel,
      point: point ?? this.point,
    );
  }
}

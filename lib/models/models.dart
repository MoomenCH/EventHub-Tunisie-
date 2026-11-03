import 'package:flutter/material.dart';

enum UserRole { attendee, organizer }

enum EventStatus { draft, open, almostFull, soldOut, past }

enum BookingStatus { pending, confirmed, validated, cancelled }

class TunisianCity {
  const TunisianCity(this.name, this.region);

  final String name;
  final String region;
}

const kCities = <TunisianCity>[
  TunisianCity('Tunis', 'Grand Tunis'),
  TunisianCity('Carthage', 'Tunis Nord'),
  TunisianCity('Radès', 'Banlieue sud'),
  TunisianCity('La Marsa', 'Tunis Nord'),
  TunisianCity('Sousse', 'Sahel'),
  TunisianCity('Sfax', 'Sud'),
  TunisianCity('Djerba', 'Archipel'),
  TunisianCity('Bizerte', 'Nord'),
  TunisianCity('Tozeur', 'Sud-Ouest'),
  TunisianCity('Nabeul', 'Cap Bon'),
];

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
  final double rating;
  final int reviewCount;
  final String description;
  final String headliner;
  final List<String> highlights;
  final List<SeatTier> seatTiers;
  final EventStatus status;
  final String organizerId;
  final bool isFeatured;
  final String gateLabel;

  int get remaining => (capacity - sold).clamp(0, capacity);
  double get occupancy => capacity == 0 ? 0 : sold / capacity;
  double get revenue => sold * price;
  bool get isFree => price <= 0;
  bool get isSoldOut => remaining == 0;

  EventStatus get effectiveStatus {
    if (startsAt.isBefore(DateTime.now())) return EventStatus.past;
    if (isSoldOut) return EventStatus.soldOut;
    if (occupancy >= 0.85) return EventStatus.almostFull;
    return status;
  }

  double get bestPrice =>
      seatTiers.isEmpty ? price : seatTiers.map((t) => t.price).reduce(
        (a, b) => a < b ? a : b,
      );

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
    String? description,
    String? headliner,
    EventStatus? status,
    bool? isFeatured,
    List<SeatTier>? seatTiers,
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
    );
  }
}

class Booking {
  const Booking({
    required this.id,
    required this.ref,
    required this.eventId,
    required this.tierLabel,
    required this.seats,
    required this.total,
    required this.status,
    required this.purchasedAt,
    required this.seatLabel,
    this.attendeeName = '',
  });

  final String id;
  final String ref;
  final String eventId;
  final String tierLabel;
  final int seats;
  final double total;
  final BookingStatus status;
  final DateTime purchasedAt;
  final String seatLabel;
  final String attendeeName;

  bool get isActive =>
      status == BookingStatus.confirmed || status == BookingStatus.validated;
  bool get isCancellable => status == BookingStatus.pending;

  Booking copyWith({BookingStatus? status}) => Booking(
    id: id,
    ref: ref,
    eventId: eventId,
    tierLabel: tierLabel,
    seats: seats,
    total: total,
    status: status ?? this.status,
    purchasedAt: purchasedAt,
    seatLabel: seatLabel,
    attendeeName: attendeeName,
  );
}

class Review {
  const Review({
    required this.id,
    required this.eventId,
    required this.author,
    required this.rating,
    required this.body,
    required this.createdAt,
    this.themes = const [],
    this.helpful = 0,
    this.isMine = false,
    this.markedHelpful = false,
  });

  final String id;
  final String eventId;
  final String author;
  final int rating;
  final String body;
  final DateTime createdAt;
  final List<String> themes;
  final int helpful;
  final bool isMine;
  final bool markedHelpful;

  String get ratingLabel => switch (rating) {
    5 => 'Excellent',
    4 => 'Très bien',
    3 => 'Correct',
    2 => 'Décevant',
    _ => 'À éviter',
  };

  Review copyWith({int? helpful, bool? markedHelpful, String? body}) => Review(
    id: id,
    eventId: eventId,
    author: author,
    rating: rating,
    body: body ?? this.body,
    createdAt: createdAt,
    themes: themes,
    helpful: helpful ?? this.helpful,
    isMine: isMine,
    markedHelpful: markedHelpful ?? this.markedHelpful,
  );
}

class UserAccount {
  const UserAccount({
    required this.fullName,
    required this.email,
    required this.role,
    this.phone = '',
  });

  final String fullName;
  final String email;
  final UserRole role;
  final String phone;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'E';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  UserAccount copyWith({UserRole? role}) => UserAccount(
    fullName: fullName,
    email: email,
    role: role ?? this.role,
    phone: phone,
  );
}

/// Formatting helpers shared across screens.
String dt(double amount) =>
    amount == amount.roundToDouble()
    ? '${amount.toStringAsFixed(0)} DT'
    : '${amount.toStringAsFixed(2).replaceAll('.', ',')} DT';

String eventDateLabel(DateTime d) {
  const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
  const months = [
    'Jan',
    'Fév',
    'Mar',
    'Avr',
    'Mai',
    'Juin',
    'Juil',
    'Août',
    'Sep',
    'Oct',
    'Nov',
    'Déc',
  ];
  return '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]} ${d.year}';
}

String timeLabel(DateTime d) {
  final hour = d.hour.toString().padLeft(2, '0');
  final minute = d.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String relativeDays(DateTime d) {
  final diff = d.difference(DateTime.now()).inDays;
  if (diff < 0) return 'Terminé';
  if (diff == 0) return "Aujourd'hui";
  if (diff == 1) return 'Demain';
  return 'Dans $diff jours';
}

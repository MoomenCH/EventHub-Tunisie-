enum BookingStatus { pending, confirmed, validated, cancelled }

class Booking {
  const Booking({
    required this.id,
    required this.ref,
    required this.ownerEmail,
    required this.eventId,
    required this.tierLabel,
    required this.seats,
    required this.total,
    required this.status,
    required this.purchasedAt,
    required this.seatLabel,
    this.tier = '',
    this.attendeeName = '',
    this.orderId = '',
  });

  final String id;
  final String ref;

  /// Account that bought the ticket: only its holder sees or cancels it.
  final String ownerEmail;
  final String eventId;
  final String tierLabel;

  /// Bare category name, to give the seats back to it on cancellation.
  final String tier;
  final int seats;
  final double total;
  final BookingStatus status;
  final DateTime purchasedAt;
  final String seatLabel;
  final String attendeeName;

  /// Set when the booking comes out of a multi-event checkout (panier).
  final String orderId;

  bool get isActive =>
      status == BookingStatus.confirmed || status == BookingStatus.validated;
  bool get isCancellable => status == BookingStatus.pending;

  Booking copyWith({BookingStatus? status, String? orderId}) => Booking(
    id: id,
    ref: ref,
    ownerEmail: ownerEmail,
    eventId: eventId,
    tierLabel: tierLabel,
    tier: tier,
    seats: seats,
    total: total,
    status: status ?? this.status,
    purchasedAt: purchasedAt,
    seatLabel: seatLabel,
    attendeeName: attendeeName,
    orderId: orderId ?? this.orderId,
  );
}

/// One line of the cart: an event, the chosen tier and the seat count.
class CartLine {
  const CartLine({
    required this.eventId,
    required this.tierLabel,
    required this.unitPrice,
    required this.seats,
  });

  final String eventId;
  final String tierLabel;
  final double unitPrice;
  final int seats;

  double get total => unitPrice * seats;

  CartLine copyWith({int? seats}) => CartLine(
    eventId: eventId,
    tierLabel: tierLabel,
    unitPrice: unitPrice,
    seats: seats ?? this.seats,
  );
}

/// A checkout groups its bookings under one order reference.
class Order {
  const Order({
    required this.id,
    required this.ref,
    required this.ownerEmail,
    required this.bookingIds,
    required this.total,
    required this.placedAt,
    required this.paymentMethod,
  });

  final String id;
  final String ref;
  final String ownerEmail;
  final List<String> bookingIds;
  final double total;
  final DateTime placedAt;
  final String paymentMethod;
}

import '../models/models.dart';
import './demo_database.dart';
import './event_service.dart';

/// Ratings and comments: who may review, what it does to the average.
class ReviewService {
  ReviewService(this._db, this._events);

  final DemoDatabase _db;
  final EventService _events;

  List<Review> get all => List.unmodifiable(_db.reviews);

  List<Review> forEvent(String eventId) =>
      _db.reviews.where((r) => r.eventId == eventId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Review> get mine => _db.reviews.where((r) => r.isMine).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  bool hasReviewed(String eventId) =>
      _db.reviews.any((r) => r.isMine && r.eventId == eventId);

  /// Past events the attendee actually came to, and has not rated yet.
  List<AppEvent> get reviewable {
    final attended =
        _db.bookings
            .where(
              (b) =>
                  b.status == BookingStatus.validated ||
                  b.status == BookingStatus.confirmed,
            )
            .map((b) => b.eventId)
            .toSet();
    return _db.events
        .where((e) => attended.contains(e.id) && !hasReviewed(e.id))
        .toList();
  }

  Review add({
    required String eventId,
    required int rating,
    required String body,
    required List<String> themes,
    required String authorName,
  }) {
    final event = _db.eventById(eventId);
    if (event != null) _events.applyRatingDelta(event, rating);
    _db.reviewCounter += 1;
    final review = Review(
      id: 'rv-mine-$_db.reviewCounter',
      eventId: eventId,
      author: authorName,
      rating: rating,
      body: body,
      createdAt: DateTime.now(),
      themes: themes,
      isMine: true,
    );
    _db.reviews.add(review);
    return review;
  }

  bool markHelpful(String reviewId) {
    final index = _db.reviews.indexWhere((r) => r.id == reviewId);
    if (index == -1 || _db.reviews[index].markedHelpful) return false;
    final review = _db.reviews[index];
    _db.reviews[index] = review.copyWith(
      helpful: review.helpful + 1,
      markedHelpful: true,
    );
    return true;
  }
}

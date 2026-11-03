import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/review_service.dart';
import './auth_provider.dart';

/// Ratings and comments written by the member and by the community.
class ReviewProvider extends ChangeNotifier {
  ReviewProvider(this._service, {required this.auth});

  final ReviewService _service;
  final AuthProvider auth;

  List<Review> get allReviews => _service.all;
  List<Review> get myReviews => _service.mine;
  List<AppEvent> get reviewableEvents => _service.reviewable;

  List<Review> reviewsFor(String eventId) => _service.forEvent(eventId);

  bool hasReviewed(String eventId) => _service.hasReviewed(eventId);

  void addReview({
    required String eventId,
    required int rating,
    required String body,
    required List<String> themes,
  }) {
    _service.add(
      eventId: eventId,
      rating: rating,
      body: body,
      themes: themes,
      authorName: '${auth.firstName} B.',
    );
    notifyListeners();
  }

  void markHelpful(String reviewId) {
    if (_service.markHelpful(reviewId)) notifyListeners();
  }
}

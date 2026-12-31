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
  List<Review> get myReviews => _service.writtenBy(auth.accountEmail);
  List<AppEvent> get reviewableEvents =>
      _service.reviewableFor(auth.accountEmail);

  List<Review> reviewsFor(String eventId) => _service.forEvent(eventId);

  bool isMine(Review review) => ReviewService.isBy(review, auth.accountEmail);

  bool hasReviewed(String eventId) =>
      _service.hasReviewed(eventId, owner: auth.accountEmail);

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
      authorName: auth.user?.publicName ?? auth.displayName,
      owner: auth.accountEmail,
    );
    notifyListeners();
  }

  void markHelpful(String reviewId) {
    if (_service.markHelpful(reviewId)) notifyListeners();
  }
}

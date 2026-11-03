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

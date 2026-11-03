/// A message sent by a member about an event: bad venue address, wrong
/// schedule, misleading description. Moderation happens in the admin space.
enum ReportStatus { pending, resolved, rejected }

class EventReport {
  const EventReport({
    required this.id,
    required this.eventId,
    required this.author,
    required this.reason,
    required this.message,
    required this.status,
    required this.sentAt,
  });

  final String id;
  final String eventId;
  final String author;
  final String reason;
  final String message;
  final ReportStatus status;
  final DateTime sentAt;

  EventReport copyWith({ReportStatus? status}) => EventReport(
    id: id,
    eventId: eventId,
    author: author,
    reason: reason,
    message: message,
    status: status ?? this.status,
    sentAt: sentAt,
  );
}

const kReportReasons = <String>[
  'Adresse du lieu inexacte',
  'Horaires incorrects',
  'Description trompeuse',
  'Événement annulé',
  'Autre problème',
];

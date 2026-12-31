import '../models/models.dart';
import './demo_database.dart';

/// Member reports and the moderation rules that go with them. Only an account
/// with the admin role may close a report.
class ReportService {
  ReportService(this._db);

  final DemoDatabase _db;

  List<EventReport> get all => List.unmodifiable(_db.reports);

  List<EventReport> get pending =>
      _sorted(_db.reports.where((r) => r.status == ReportStatus.pending));

  List<EventReport> get closed =>
      _sorted(_db.reports.where((r) => r.status != ReportStatus.pending));

  List<EventReport> forEvent(String eventId) =>
      _db.reports.where((r) => r.eventId == eventId).toList();

  static List<EventReport> _sorted(Iterable<EventReport> reports) =>
      reports.toList()..sort((a, b) => b.sentAt.compareTo(a.sentAt));

  /// Minimum message length: a report the moderation cannot act on is
  /// rejected at the form level. A guest cannot report: the moderation must
  /// know who wrote.
  EventReport? submit({
    required String eventId,
    required UserAccount? user,
    required String reason,
    required String message,
  }) {
    if (user == null || user.email.isEmpty) return null;
    if (_db.eventById(eventId) == null) return null;
    if (message.trim().length < 12) return null;
    _db.reportCounter += 1;
    final report = EventReport(
      id: 'rp-${_db.reportCounter}',
      eventId: eventId,
      author: user.fullName,
      reason: reason,
      message: message.trim(),
      status: ReportStatus.pending,
      sentAt: DateTime.now(),
    );
    _db.reports.add(report);
    return report;
  }

  bool resolve(String reportId, UserAccount? user) =>
      _close(reportId, user, ReportStatus.resolved);

  bool reject(String reportId, UserAccount? user) =>
      _close(reportId, user, ReportStatus.rejected);

  bool _close(String reportId, UserAccount? user, ReportStatus status) {
    if (user == null || user.role != UserRole.admin) return false;
    final index = _db.reports.indexWhere((r) => r.id == reportId);
    if (index == -1) return false;
    _db.reports[index] = _db.reports[index].copyWith(status: status);
    return true;
  }
}

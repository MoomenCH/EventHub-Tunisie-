import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/report_service.dart';
import './auth_provider.dart';

/// Reports filed by members and the moderation queue for the admin space.
class ReportProvider extends ChangeNotifier {
  ReportProvider(this._service, {required this.auth});

  final ReportService _service;
  final AuthProvider auth;

  List<EventReport> get allReports => _service.all;
  List<EventReport> get pendingReports => _service.pending;
  List<EventReport> get closedReports => _service.closed;

  List<EventReport> reportsFor(String eventId) => _service.forEvent(eventId);

  /// Returns null when the event is unknown or the message is too short to
  /// be actionable.
  EventReport? submit({
    required String eventId,
    required String reason,
    required String message,
  }) {
    final report = _service.submit(
      eventId: eventId,
      author: auth.displayName,
      reason: reason,
      message: message,
    );
    if (report != null) notifyListeners();
    return report;
  }

  bool resolve(String reportId) {
    final changed = _service.resolve(reportId, auth.user);
    if (changed) notifyListeners();
    return changed;
  }

  bool reject(String reportId) {
    final changed = _service.reject(reportId, auth.user);
    if (changed) notifyListeners();
    return changed;
  }
}

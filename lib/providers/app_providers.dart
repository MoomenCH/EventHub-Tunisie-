import 'package:flutter/widgets.dart';

import '../services/services.dart';
import './auth_provider.dart';
import './event_provider.dart';
import './report_provider.dart';
import './reservation_provider.dart';
import './review_provider.dart';

/// Composition root: builds the services, wires the providers and relays
/// their notifications so any listener rebuilds on a real change.
class AppProviders extends ChangeNotifier {
  AppProviders({DemoDatabase? database, AuthService? authService}) {
    final db = database ?? DemoDatabase();
    auth = AuthProvider(authService ?? AuthService());
    events = EventProvider(EventService(db), auth: auth);
    reservations = ReservationProvider(
      BookingService(db, events.service),
      auth: auth,
    );
    reviews = ReviewProvider(ReviewService(db, events.service), auth: auth);
    reports = ReportProvider(ReportService(db), auth: auth);

    for (final provider in <ChangeNotifier>[
      auth,
      events,
      reservations,
      reviews,
      reports,
    ]) {
      provider.addListener(notifyListeners);
    }
  }

  late final AuthProvider auth;
  late final EventProvider events;
  late final ReservationProvider reservations;
  late final ReviewProvider reviews;
  late final ReportProvider reports;

  /// Stateless helpers, exposed here so screens reach them the same way.
  final PaymentService payment = const PaymentService();
  final MapService map = const MapService();

  @override
  void dispose() {
    auth.dispose();
    events.dispose();
    reservations.dispose();
    reviews.dispose();
    reports.dispose();
    super.dispose();
  }
}

/// `AppScope.of(context)` — the single lookup used by every view.
class AppScope extends InheritedNotifier<AppProviders> {
  const AppScope({
    super.key,
    required AppProviders providers,
    required super.child,
  }) : super(notifier: providers);

  static AppProviders of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found in the widget tree.');
    return scope!.notifier!;
  }
}

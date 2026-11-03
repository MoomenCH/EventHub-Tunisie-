import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'providers/app_providers.dart';
import 'models/models.dart';
import 'screens/auth_screens.dart';
import 'screens/main_shell.dart';
import 'screens/organizer_screens.dart';
import 'screens/payment_screen.dart';
import 'screens/event_detail_screen.dart';
import 'screens/reviews_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(EventHubApp(providers: AppProviders()));
}

class EventHubApp extends StatelessWidget {
  const EventHubApp({super.key, required this.providers});

  final AppProviders providers;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      providers: providers,
      child: MaterialApp(
        title: 'EventHub Tunisie',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const OnboardingScreen(),
      ),
    );
  }
}

/// Central navigation so screens never import each other just to push.
class Nav {
  const Nav._();

  static Future<void> toShell(BuildContext context, {int tab = 0}) {
    return Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => MainShell(initialTab: tab)),
      (route) => false,
    );
  }

  static Future<void> toOnboarding(BuildContext context) {
    return Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      (route) => false,
    );
  }

  static Future<T?> push<T>(BuildContext context, Widget screen) {
    return Navigator.of(context).push<T>(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  static Future<AppEvent?> toEvent(BuildContext context, AppEvent event) {
    return push<AppEvent>(context, EventDetailScreen(event: event));
  }

  static Future<Booking?> toPayment(
    BuildContext context,
    AppEvent event,
  ) {
    return push<Booking>(context, PaymentScreen(event: event));
  }

  static Future<void> toTicket(BuildContext context, Booking booking) {
    return push<void>(context, TicketScreen(booking: booking));
  }

  static Future<void> toReviews(BuildContext context) {
    return push<void>(context, const MyReviewsScreen());
  }

  static Future<void> toCreateEvent(BuildContext context) {
    return push<void>(context, const CreateEventScreen());
  }

  static Future<void> toManageEvent(
    BuildContext context,
    AppEvent event,
  ) {
    return push<void>(context, ManageEventScreen(event: event));
  }
}

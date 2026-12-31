import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import './providers/app_providers.dart';
import './models/models.dart';
import './views/auth/auth_pages.dart';
import './views/shell/main_shell.dart';
import './views/organizer/organizer_pages.dart';
import './views/reservation/booking_page.dart';
import './views/home/event_detail_page.dart';
import './views/user/my_reviews_page.dart';
import './views/user/admin_page.dart';
import './theme/app_theme.dart';
import './widgets/account_prompt.dart';
import './widgets/report_sheet.dart';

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
        home: const OnboardingPage(),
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
      MaterialPageRoute(builder: (_) => const OnboardingPage()),
      (route) => false,
    );
  }

  static Future<T?> push<T>(BuildContext context, Widget screen) {
    return Navigator.of(context)
        .push<T>(MaterialPageRoute(builder: (_) => screen));
  }

  static Future<AppEvent?> toEvent(BuildContext context, AppEvent event) {
    return push<AppEvent>(context, EventDetailPage(event: event));
  }

  /// Tickets and reports belong to an account: a guest is invited to sign in
  /// first.
  static Future<bool> requireAccount(
    BuildContext context, {
    AccountPrompt prompt = const AccountPrompt(),
  }) async {
    if (!AppScope.of(context).auth.isGuest) return true;
    final signIn = await showDialog<bool>(
      context: context,
      builder: (_) => prompt,
    );
    if (signIn != true || !context.mounted) return false;
    final done = await push<bool>(context, const LoginPage(popOnSuccess: true));
    return done ?? false;
  }

  static Future<Booking?> toPayment(
    BuildContext context,
    AppEvent event,
  ) async {
    if (!await requireAccount(context) || !context.mounted) return null;
    return push<Booking>(context, BookingPage(event: event));
  }

  static Future<void> toReport(BuildContext context, AppEvent event) async {
    const prompt = AccountPrompt(
      title: 'Connectez-vous pour signaler',
      message: 'Votre signalement est transmis à notre équipe avec votre nom.',
    );
    if (!await requireAccount(context, prompt: prompt)) return;
    if (!context.mounted) return;
    return ReportSheet.show(context, event);
  }

  static Future<void> toTicket(BuildContext context, Booking booking) {
    return push<void>(context, TicketPage(booking: booking));
  }

  static Future<void> toReviews(BuildContext context) {
    return push<void>(context, const MyReviewsPage());
  }

  static Future<void> toCreateEvent(BuildContext context) {
    return push<void>(context, const CreateEventPage());
  }

  static Future<void> toManageEvent(BuildContext context, AppEvent event) {
    return push<void>(context, ManageEventPage(event: event));
  }

  static Future<void> toAdmin(BuildContext context) {
    return push<void>(context, const AdminPage());
  }
}
